/*
 * W527 (UWS6152) Android 12 primary audio HAL（legacy hw_module，64 位）
 *
 * 播放路径：AudioFlinger -> out_write() -> /dev/audio_pipe_effect（AGDSP
 * audio_pipe，内核侧每 1024B 同步发 SIPC 命令等 DSP 回执）-> DSP -> SC2730
 * DAC/扬声器。首次写入前用 tinymix 加载 VBC profile、选择 DSP 场景并打开
 * 扬声器通路（DAPM 会自动给 DAC 上电，无需 ASoC PCM 播放）。
 *
 * 依赖：liblog；设备上的 /system/bin/tinymix、/dev/audio_pipe_effect；
 * AGDSP 由 w527-agdsp-boot 开机服务启动。
 */
#define LOG_TAG "w527_audio_hal"
#include <android/log.h>
#define ALOGD(...) __android_log_print(ANDROID_LOG_DEBUG, LOG_TAG, __VA_ARGS__)
#define ALOGI(...) __android_log_print(ANDROID_LOG_INFO, LOG_TAG, __VA_ARGS__)
#define ALOGW(...) __android_log_print(ANDROID_LOG_WARN, LOG_TAG, __VA_ARGS__)
#define ALOGE(...) __android_log_print(ANDROID_LOG_ERROR, LOG_TAG, __VA_ARGS__)

#include <errno.h>
#include <fcntl.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#include <hardware/audio.h>
#include <hardware/hardware.h>
#include <system/audio.h>

#define PIPE_DEV "/dev/audio_pipe_effect"
#define TINYMIX_BIN "/system/bin/tinymix"
#define HAL_RATE 48000
#define HAL_CHANNELS 2
/* 48kHz/2ch/S16 下 1024B 约 5.33ms */
#define HAL_CHUNK 1024
#define HAL_CHUNK_US 5333
#define CFG_RETRY_MS 1000
#define AGDSP_STATUS "/sys/bus/platform/devices/audiocp_boot/status"

struct w527_adev {
	struct audio_hw_device device;
	pthread_mutex_t lock;
	int configured;
	int64_t last_try_ms;
};

struct w527_stream_out {
	struct audio_stream_out stream;
	struct w527_adev *adev;
	pthread_mutex_t lock;
	audio_devices_t device;
	audio_format_t format;
	audio_channel_mask_t channel_mask;
	uint32_t sample_rate;
	float left_volume;
	float right_volume;
	int fd;
	int standby;
	uint64_t frames;
};

/* 顺序与 audio_test.sh 验证过的路径一致：先加载 4 个 profile 固件，再选择
 * DSP VBC / smartamp 场景，最后打开 AP->CODEC、扬声器和增益。 */
static const char *const k_mixer_seq[][2] = {
	{"89", "1"}, {"90", "1"}, {"91", "1"}, {"92", "1"},
	{"94", "1006632960"}, {"96", "134217728"},
	{"198", "1"}, {"149", "1"}, {"179", "1"},
	{"160", "0"}, {"178", "15"}, {"177", "15"},
};

static int64_t now_ms(void)
{
	struct timespec ts;

	clock_gettime(CLOCK_MONOTONIC, &ts);
	return (int64_t)ts.tv_sec * 1000 + ts.tv_nsec / 1000000;
}

/* AGDSP 未启动时 profile SIPC 命令会失败；core/sys 都归 0 才算就绪 */
static int agdsp_ready(void)
{
	uint32_t st[3] = {0, 0, 0};
	int fd = open(AGDSP_STATUS, O_RDONLY);
	ssize_t n;

	if (fd < 0)
		return 0;
	n = read(fd, st, sizeof(st));
	close(fd);
	return n >= (ssize_t)sizeof(uint32_t) * 2 && st[0] == 0 && st[1] == 0;
}

static int run_tinymix(const char *ctl, const char *val)
{
	pid_t pid = fork();
	int status = 0;

	if (pid < 0)
		return -1;
	if (pid == 0) {
		int devnull = open("/dev/null", O_RDWR);

		if (devnull >= 0) {
			dup2(devnull, STDOUT_FILENO);
			dup2(devnull, STDERR_FILENO);
		}
		execl(TINYMIX_BIN, "tinymix", ctl, val, (char *)NULL);
		_exit(127);
	}
	if (waitpid(pid, &status, 0) < 0)
		return -1;
	return (WIFEXITED(status) && WEXITSTATUS(status) == 0) ? 0 : -1;
}

static int ensure_configured(struct w527_adev *adev)
{
	size_t i;
	int ret = 0;

	pthread_mutex_lock(&adev->lock);
	if (adev->configured) {
		pthread_mutex_unlock(&adev->lock);
		return 0;
	}
	/* AGDSP 开机约 30s 才就绪，失败后限频重试，避免每个 write 都跑一遍 */
	if (adev->last_try_ms && now_ms() - adev->last_try_ms < CFG_RETRY_MS) {
		pthread_mutex_unlock(&adev->lock);
		return -1;
	}
	if (!agdsp_ready()) {
		pthread_mutex_unlock(&adev->lock);
		return -1;
	}
	adev->last_try_ms = now_ms();
	for (i = 0; i < sizeof(k_mixer_seq) / sizeof(k_mixer_seq[0]); i++) {
		if (run_tinymix(k_mixer_seq[i][0], k_mixer_seq[i][1]) != 0) {
			ALOGE("tinymix %s %s failed", k_mixer_seq[i][0],
			      k_mixer_seq[i][1]);
			ret = -1;
			break;
		}
	}
	if (ret == 0) {
		adev->configured = 1;
		ALOGI("audio route configured");
	}
	pthread_mutex_unlock(&adev->lock);
	return ret;
}

static uint32_t out_get_sample_rate(const struct audio_stream *stream)
{
	return HAL_RATE;
}

static int out_set_sample_rate(struct audio_stream *stream, uint32_t rate)
{
	return rate == HAL_RATE ? 0 : -EINVAL;
}

static size_t out_get_buffer_size(const struct audio_stream *stream)
{
	/* 1024 帧（~21ms）的 16bit 立体声 */
	return 4096;
}

static audio_channel_mask_t out_get_channels(const struct audio_stream *stream)
{
	return AUDIO_CHANNEL_OUT_STEREO;
}

static audio_format_t out_get_format(const struct audio_stream *stream)
{
	return AUDIO_FORMAT_PCM_16_BIT;
}

static int out_set_format(struct audio_stream *stream, audio_format_t format)
{
	return format == AUDIO_FORMAT_PCM_16_BIT ? 0 : -EINVAL;
}

static int out_standby(struct audio_stream *stream)
{
	struct w527_stream_out *out = (struct w527_stream_out *)stream;

	pthread_mutex_lock(&out->lock);
	if (out->fd >= 0) {
		close(out->fd);
		out->fd = -1;
	}
	out->standby = 1;
	pthread_mutex_unlock(&out->lock);
	return 0;
}

static int out_dump(const struct audio_stream *stream, int fd)
{
	return 0;
}

static audio_devices_t out_get_device(const struct audio_stream *stream)
{
	const struct w527_stream_out *out =
		(const struct w527_stream_out *)stream;

	return out->device;
}

static int out_set_device(struct audio_stream *stream, audio_devices_t device)
{
	struct w527_stream_out *out = (struct w527_stream_out *)stream;

	pthread_mutex_lock(&out->lock);
	out->device = device;
	pthread_mutex_unlock(&out->lock);
	return 0;
}

static int out_set_parameters(struct audio_stream *stream, const char *kv_pairs)
{
	return 0;
}

static char *out_get_parameters(const struct audio_stream *stream,
				const char *keys)
{
	return strdup("");
}

static int out_add_audio_effect(const struct audio_stream *stream,
				effect_handle_t effect)
{
	return 0;
}

static int out_remove_audio_effect(const struct audio_stream *stream,
				   effect_handle_t effect)
{
	return 0;
}

static uint32_t out_get_latency(const struct audio_stream_out *stream)
{
	/* 1024 帧 chunk 约 21ms，留一点余量 */
	return 25;
}

static int out_set_volume(struct audio_stream_out *stream, float left,
			  float right)
{
	struct w527_stream_out *out = (struct w527_stream_out *)stream;

	if (left < 0.0f)
		left = 0.0f;
	if (right < 0.0f)
		right = 0.0f;
	if (left > 1.0f)
		left = 1.0f;
	if (right > 1.0f)
		right = 1.0f;
	pthread_mutex_lock(&out->lock);
	out->left_volume = left;
	out->right_volume = right;
	pthread_mutex_unlock(&out->lock);
	return 0;
}

static ssize_t out_write(struct audio_stream_out *stream, const void *buffer,
			 size_t bytes)
{
	struct w527_stream_out *out = (struct w527_stream_out *)stream;
	const uint8_t *p = buffer;
	size_t done = 0;

	if (!out->adev->configured && ensure_configured(out->adev) != 0) {
		/* AGDSP 尚未就绪：按实时速率消耗数据，本次静音 */
		unsigned int us = (unsigned int)((uint64_t)bytes * 1000000ULL /
			(HAL_RATE * HAL_CHANNELS * sizeof(int16_t)));

		if (us > 1000000)
			us = 1000000;
		usleep(us);
		return (ssize_t)bytes;
	}

	pthread_mutex_lock(&out->lock);
	if (out->fd < 0) {
		out->fd = open(PIPE_DEV, O_RDWR);
		if (out->fd < 0) {
			ALOGE("open %s failed: %s", PIPE_DEV, strerror(errno));
			pthread_mutex_unlock(&out->lock);
			return -1;
		}
		out->standby = 0;
	}
	while (done < bytes) {
		size_t n = bytes - done;
		int16_t scaled[HAL_CHUNK / sizeof(int16_t)];
		const void *src = p + done;
		ssize_t w;

		if (n > HAL_CHUNK)
			n = HAL_CHUNK;
		if (out->left_volume != 1.0f || out->right_volume != 1.0f) {
			const int16_t *in = (const int16_t *)src;
			size_t samples = n / sizeof(int16_t);
			size_t i;

			for (i = 0; i < samples; i++)
				scaled[i] = (int16_t)(in[i] *
					((i & 1) ? out->right_volume :
						   out->left_volume));
			src = scaled;
		}
		w = write(out->fd, src, n);
		if (w <= 0) {
			ALOGE("write %s failed: %s", PIPE_DEV, strerror(errno));
			break;
		}
		done += (size_t)w;
		out->frames += (uint64_t)w / (HAL_CHANNELS * sizeof(int16_t));
		/* 驱动每次写同步等 DSP 回执，这里按实时速率节流 */
		usleep(HAL_CHUNK_US);
	}
	pthread_mutex_unlock(&out->lock);
	return done ? (ssize_t)done : -1;
}

static int out_get_render_position(const struct audio_stream_out *stream,
				   uint32_t *dsp_frames)
{
	const struct w527_stream_out *out =
		(const struct w527_stream_out *)stream;

	*dsp_frames = (uint32_t)out->frames;
	return 0;
}

static int out_get_presentation_position(const struct audio_stream_out *stream,
					 uint64_t *frames,
					 struct timespec *timestamp)
{
	const struct w527_stream_out *out =
		(const struct w527_stream_out *)stream;

	*frames = out->frames;
	clock_gettime(CLOCK_MONOTONIC, timestamp);
	return 0;
}

static int out_start(const struct audio_stream_out *stream)
{
	return 0;
}

static int out_stop(const struct audio_stream_out *stream)
{
	return 0;
}

static void out_update_source_metadata(struct audio_stream_out *stream,
				       const struct source_metadata *source_metadata)
{
}

static int adev_set_voice_volume(struct audio_hw_device *dev, float volume)
{
	return 0;
}

static int adev_set_master_volume(struct audio_hw_device *dev, float volume)
{
	return 0;
}

static int adev_get_master_volume(struct audio_hw_device *dev, float *volume)
{
	*volume = 1.0f;
	return 0;
}

static int adev_set_master_mute(struct audio_hw_device *dev, bool mute)
{
	return 0;
}

static int adev_get_master_mute(struct audio_hw_device *dev, bool *mute)
{
	*mute = false;
	return 0;
}

static int adev_set_mode(struct audio_hw_device *dev, audio_mode_t mode)
{
	return 0;
}

static int adev_set_mic_mute(struct audio_hw_device *dev, bool state)
{
	return 0;
}

static int adev_get_mic_mute(const struct audio_hw_device *dev, bool *state)
{
	*state = false;
	return 0;
}

static size_t adev_get_input_buffer_size(const struct audio_hw_device *dev,
					 const struct audio_config *config)
{
	return 1024;
}

static int adev_open_output_stream(struct audio_hw_device *dev,
				   audio_io_handle_t handle,
				   audio_devices_t devices,
				   audio_output_flags_t flags,
				   struct audio_config *config,
				   struct audio_stream_out **stream_out,
				   const char *address)
{
	struct w527_adev *adev = (struct w527_adev *)dev;
	struct w527_stream_out *out;

	ALOGI("open_output_stream devices=0x%x flags=0x%x", devices, flags);
	if (config) {
		/* 只支持 48k/16bit/立体声，其它请求在 HAL 边界归一化 */
		config->format = AUDIO_FORMAT_PCM_16_BIT;
		config->sample_rate = HAL_RATE;
		config->channel_mask = AUDIO_CHANNEL_OUT_STEREO;
	}
	out = calloc(1, sizeof(*out));
	if (!out)
		return -ENOMEM;
	out->stream.common.get_sample_rate = out_get_sample_rate;
	out->stream.common.set_sample_rate = out_set_sample_rate;
	out->stream.common.get_buffer_size = out_get_buffer_size;
	out->stream.common.get_channels = out_get_channels;
	out->stream.common.get_format = out_get_format;
	out->stream.common.set_format = out_set_format;
	out->stream.common.standby = out_standby;
	out->stream.common.dump = out_dump;
	out->stream.common.get_device = out_get_device;
	out->stream.common.set_device = out_set_device;
	out->stream.common.set_parameters = out_set_parameters;
	out->stream.common.get_parameters = out_get_parameters;
	out->stream.common.add_audio_effect = out_add_audio_effect;
	out->stream.common.remove_audio_effect = out_remove_audio_effect;
	out->stream.get_latency = out_get_latency;
	out->stream.set_volume = out_set_volume;
	out->stream.write = out_write;
	out->stream.get_render_position = out_get_render_position;
	out->stream.get_presentation_position = out_get_presentation_position;
	out->stream.start = out_start;
	out->stream.stop = out_stop;
	out->stream.update_source_metadata = out_update_source_metadata;
	out->adev = adev;
	out->device = devices;
	out->format = AUDIO_FORMAT_PCM_16_BIT;
	out->channel_mask = AUDIO_CHANNEL_OUT_STEREO;
	out->sample_rate = HAL_RATE;
	out->left_volume = 1.0f;
	out->right_volume = 1.0f;
	out->fd = -1;
	out->standby = 1;
	pthread_mutex_init(&out->lock, NULL);
	*stream_out = &out->stream;
	return 0;
}

static void adev_close_output_stream(struct audio_hw_device *dev,
				     struct audio_stream_out *stream_out)
{
	struct w527_stream_out *out = (struct w527_stream_out *)stream_out;

	if (!out)
		return;
	out_standby(&out->stream.common);
	pthread_mutex_destroy(&out->lock);
	free(out);
}

static int adev_open_input_stream(struct audio_hw_device *dev,
				  audio_io_handle_t handle,
				  audio_devices_t devices,
				  struct audio_config *config,
				  struct audio_stream_in **stream_in,
				  audio_input_flags_t flags,
				  const char *address,
				  audio_source_t source)
{
	*stream_in = NULL;
	return -ENOSYS;
}

static void adev_close_input_stream(struct audio_hw_device *dev,
				    struct audio_stream_in *stream_in)
{
}

static int adev_get_microphones(const struct audio_hw_device *dev,
				struct audio_microphone_characteristic_t *mic_array,
				size_t *mic_count)
{
	*mic_count = 0;
	return 0;
}

static int adev_dump(const struct audio_hw_device *dev, int fd)
{
	return 0;
}

static int adev_set_parameters(struct audio_hw_device *dev, const char *kv_pairs)
{
	ALOGD("set_parameters: %s", kv_pairs ? kv_pairs : "");
	return 0;
}

static char *adev_get_parameters(const struct audio_hw_device *dev,
				 const char *keys)
{
	return strdup("");
}

static uint32_t adev_get_supported_devices(const struct audio_hw_device *dev)
{
	return AUDIO_DEVICE_OUT_SPEAKER | AUDIO_DEVICE_OUT_EARPIECE;
}

static int adev_init_check(const struct audio_hw_device *dev)
{
	return 0;
}

static int adev_close(struct hw_device_t *device)
{
	struct w527_adev *adev = (struct w527_adev *)device;

	if (!adev)
		return 0;
	pthread_mutex_destroy(&adev->lock);
	free(adev);
	return 0;
}

static int adev_open(const struct hw_module_t *module, const char *name,
		     struct hw_device_t **device)
{
	struct w527_adev *adev;
	struct audio_hw_device *dev;

	ALOGI("adev_open name=%s", name ? name : "(null)");
	if (name && strcmp(name, AUDIO_HARDWARE_INTERFACE) != 0)
		return -EINVAL;
	adev = calloc(1, sizeof(*adev));
	if (!adev)
		return -ENOMEM;
	dev = &adev->device;
	dev->common.tag = HARDWARE_DEVICE_TAG;
	dev->common.version = AUDIO_DEVICE_API_VERSION_2_0;
	dev->common.module = (struct hw_module_t *)module;
	dev->common.close = adev_close;
	dev->get_supported_devices = adev_get_supported_devices;
	dev->init_check = adev_init_check;
	dev->set_voice_volume = adev_set_voice_volume;
	dev->set_master_volume = adev_set_master_volume;
	dev->get_master_volume = adev_get_master_volume;
	dev->set_mode = adev_set_mode;
	dev->set_mic_mute = adev_set_mic_mute;
	dev->get_mic_mute = adev_get_mic_mute;
	dev->set_parameters = adev_set_parameters;
	dev->get_parameters = adev_get_parameters;
	dev->get_input_buffer_size = adev_get_input_buffer_size;
	dev->open_output_stream = adev_open_output_stream;
	dev->close_output_stream = adev_close_output_stream;
	dev->open_input_stream = adev_open_input_stream;
	dev->close_input_stream = adev_close_input_stream;
	dev->get_microphones = adev_get_microphones;
	dev->dump = adev_dump;
	dev->set_master_mute = adev_set_master_mute;
	dev->get_master_mute = adev_get_master_mute;
	pthread_mutex_init(&adev->lock, NULL);
	*device = &dev->common;
	return 0;
}

static struct hw_module_methods_t hal_module_methods = {
	.open = adev_open,
};

struct audio_module HAL_MODULE_INFO_SYM = {
	.common = {
		.tag = HARDWARE_MODULE_TAG,
		.module_api_version = AUDIO_MODULE_API_VERSION_0_1,
		.hal_api_version = HARDWARE_HAL_API_VERSION,
		.id = AUDIO_HARDWARE_MODULE_ID,
		.name = "W527 UWS6152 primary audio HAL",
		.author = "ywhdzrb",
		.methods = &hal_module_methods,
	},
};
