/*
 * 最小 HWC2 HAL 模块（hwcomposer.qemu.so）
 *
 * 背景：emulator 的 hwcomposer.ranchu 依赖 /dev/goldfish_pipe 连接 host 侧
 * OpenGLES 渲染进程，普通 QEMU virt 上不可用。本模块给 composer@2.3-service
 *（passthrough 加载器）提供一套最小的 hwc2_device_t 函数表：所有图层都交给
 * SurfaceFlinger 做 client composition（GPU 软件渲染到 memfd client target），
 * presentDisplay 把 client target 转换成 XRGB8888 写到 /dev/graphics/fb0。
 *
 * 没有 /dev/graphics/fb0 时（QEMU virt）退回固定 1024x768 的空转 dummy 模式，
 * 仅让 SurfaceFlinger 完成初始化并注册 HIDL 服务，走到 sys.boot_completed。
 * 真机上是 412x502/32bpp 的 EFI VGA framebuffer，画面直接写到物理屏幕。
 *
 * 依赖：AOSP android-12.1.0_r1 的 hardware/hwcomposer2.h、hwcomposer_defs.h、
 * hardware.h、gralloc.h 及 cutils/system 头（都在 include/ 下）。
 */
#include <hardware/hwcomposer2.h>

#include <android/log.h>
#include <cutils/native_handle.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/fb.h>
#include <poll.h>
#include <pthread.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>

#define QLOG(...) do { fprintf(stderr, __VA_ARGS__); fputc('\n', stderr); } while (0)
#define ALOG(...) __android_log_print(ANDROID_LOG_INFO, "hwc-qemu", __VA_ARGS__)

#define PRIMARY_DISPLAY  1u
#define PRIMARY_CONFIG   1u
#define FALLBACK_WIDTH   1024
#define FALLBACK_HEIGHT  768
#define FALLBACK_DPI     160000 /* dots per thousand inch, 160 dpi */
#define FB_DEVICE        "/dev/graphics/fb0"
#define HANDLE_MAGIC     0x51454d55
#define FB_VSYNC_PERIOD_NS 33333333LL /* 真机 30fps */
#define DUMMY_VSYNC_PERIOD_NS 200000000LL /* QEMU TCG 软件渲染慢，5fps 足够 */

static int g_display_width = FALLBACK_WIDTH;
static int g_display_height = FALLBACK_HEIGHT;
static int g_display_dpi = FALLBACK_DPI;
static int64_t g_vsync_period_ns = DUMMY_VSYNC_PERIOD_NS;

static uint8_t* g_fb_mem = NULL;
static size_t g_fb_size = 0;
static uint32_t g_fb_stride = 0; /* 字节 */
static uint32_t g_fb_bpp = 32;

/* SurfaceFlinger 最近一次通过 setClientTarget 交来的 client target */
static pthread_mutex_t g_target_lock = PTHREAD_MUTEX_INITIALIZER;
static uint8_t* g_target_map = NULL;
static size_t g_target_size = 0;
static uint32_t g_target_width = 0;
static uint32_t g_target_height = 0;
static uint32_t g_target_stride = 0; /* 像素 */
static int32_t g_target_format = 1; /* HAL_PIXEL_FORMAT_RGBA_8888 */

#define CHECK_DISPLAY(d) \
    do { \
        if ((d) != PRIMARY_DISPLAY) return HWC2_ERROR_BAD_DISPLAY; \
    } while (0)

static hwc2_callback_data_t g_hotplug_data;
static HWC2_PFN_HOTPLUG g_hotplug_cb;
static hwc2_callback_data_t g_vsync_data;
static HWC2_PFN_VSYNC g_vsync_cb;
static volatile int g_vsync_enabled;
static pthread_t g_vsync_thread;
static int g_vsync_thread_started;
static uint64_t g_next_layer_id = 2;

/*
 * 所有图层都只能由 SurfaceFlinger 做 client composition（HWC 不做硬件合成）。
 * validateDisplay 必须把每个 layer 的类型从 DEVICE 改成 CLIENT，否则 SF 直接
 * 走 device composition、不生成 client target，presentDisplay 就没有画面可写。
 */
#define MAX_LAYERS 512
static pthread_mutex_t g_layer_lock = PTHREAD_MUTEX_INITIALIZER;
static hwc2_layer_t g_layers[MAX_LAYERS];
static int g_layer_count = 0;

/* 以 60Hz 节奏向 composer service 回传 VSYNC 时间戳（单调时钟纳秒） */
static void* vsync_loop(void* arg)
{
    (void)arg;
    struct timespec next;
    clock_gettime(CLOCK_MONOTONIC, &next);
    for (;;) {
        next.tv_nsec += g_vsync_period_ns;
        while (next.tv_nsec >= 1000000000L) {
            next.tv_nsec -= 1000000000L;
            next.tv_sec += 1;
        }
        clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &next, NULL);
        if (g_vsync_enabled && g_vsync_cb != NULL) {
            int64_t ts = (int64_t)next.tv_sec * 1000000000LL + next.tv_nsec;
            g_vsync_cb(g_vsync_data, PRIMARY_DISPLAY, ts);
        }
    }
    return NULL;
}

/*
 * 探测 /dev/graphics/fb0：真机上是 UEFI 留下的 EFI VGA framebuffer，直接映射可写。
 * 打开失败（QEMU virt）时保持 1024x768 dummy 显示，只空转 present。
 */
static void fb_probe(void)
{
    int fd = open(FB_DEVICE, O_RDWR | O_CLOEXEC);
    if (fd < 0) {
        ALOG("open %s failed: %s, keep %dx%d dummy display", FB_DEVICE, strerror(errno),
             g_display_width, g_display_height);
        return;
    }
    struct fb_var_screeninfo vinfo;
    struct fb_fix_screeninfo finfo;
    memset(&vinfo, 0, sizeof(vinfo));
    memset(&finfo, 0, sizeof(finfo));
    if (ioctl(fd, FBIOGET_VSCREENINFO, &vinfo) != 0 ||
        ioctl(fd, FBIOGET_FSCREENINFO, &finfo) != 0) {
        ALOG("fb ioctl failed: %s", strerror(errno));
        close(fd);
        return;
    }
    if (vinfo.bits_per_pixel != 32 || finfo.smem_len == 0 || finfo.line_length == 0) {
        ALOG("unsupported fb: %ux%u bpp=%u line=%u smem=%u", vinfo.xres, vinfo.yres,
             vinfo.bits_per_pixel, finfo.line_length, finfo.smem_len);
        close(fd);
        return;
    }
    void* mem = mmap(NULL, finfo.smem_len, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    close(fd);
    if (mem == MAP_FAILED) {
        ALOG("fb mmap failed: %s", strerror(errno));
        return;
    }
    g_fb_mem = mem;
    g_fb_size = finfo.smem_len;
    g_fb_stride = finfo.line_length;
    g_fb_bpp = vinfo.bits_per_pixel;
    g_display_width = (int)vinfo.xres;
    g_display_height = (int)vinfo.yres;
    g_display_dpi = 240000; /* 412x502 手表屏用 240dpi */
    g_vsync_period_ns = FB_VSYNC_PERIOD_NS;
    ALOG("fb %s: %dx%d stride=%u bpp=%u smem=%zu dpi=%d", FB_DEVICE,
         g_display_width, g_display_height, g_fb_stride, g_fb_bpp, g_fb_size,
         g_display_dpi / 1000);
}

static void hwc_get_capabilities(hwc2_device_t* device, uint32_t* outCount,
                                 int32_t* outCapabilities)
{
    (void)device;
    (void)outCapabilities;
    if (outCount != NULL) *outCount = 0;
}

static int32_t hwc_register_callback(hwc2_device_t* device, int32_t descriptor,
                                     hwc2_callback_data_t callbackData,
                                     hwc2_function_pointer_t pointer)
{
    QLOG("hwc register_callback desc=%d", descriptor);
    (void)device;
    switch (descriptor) {
        case HWC2_CALLBACK_HOTPLUG:
            g_hotplug_data = callbackData;
            g_hotplug_cb = (HWC2_PFN_HOTPLUG)pointer;
            /* HWC2 约定：registerCallback 后立即上报已连接的主显示 */
            if (g_hotplug_cb != NULL) {
                g_hotplug_cb(g_hotplug_data, PRIMARY_DISPLAY, HWC2_CONNECTION_CONNECTED);
            }
            break;
        case HWC2_CALLBACK_REFRESH:
            /* 不需要主动请求刷新 */
            break;
        case HWC2_CALLBACK_VSYNC:
            g_vsync_data = callbackData;
            g_vsync_cb = (HWC2_PFN_VSYNC)pointer;
            break;
        default:
            return HWC2_ERROR_UNSUPPORTED;
    }
    return HWC2_ERROR_NONE;
}

static uint32_t hwc_get_max_virtual_display_count(hwc2_device_t* device)
{
    (void)device;
    return 0;
}

static int32_t hwc_create_virtual_display(hwc2_device_t* device, uint32_t width,
                                          uint32_t height, int32_t* format,
                                          hwc2_display_t* outDisplay)
{
    (void)device; (void)width; (void)height; (void)format; (void)outDisplay;
    return HWC2_ERROR_UNSUPPORTED;
}

static int32_t hwc_destroy_virtual_display(hwc2_device_t* device, hwc2_display_t display)
{
    (void)device; (void)display;
    return HWC2_ERROR_BAD_DISPLAY;
}

static int32_t hwc_get_display_type(hwc2_device_t* device, hwc2_display_t display,
                                    int32_t* outType)
{
    QLOG("hwc get_display_type display=%llu", (unsigned long long)display);
    (void)device;
    CHECK_DISPLAY(display);
    *outType = HWC2_DISPLAY_TYPE_PHYSICAL;
    return HWC2_ERROR_NONE;
}

static int32_t hwc_get_display_configs(hwc2_device_t* device, hwc2_display_t display,
                                       uint32_t* outNumConfigs, hwc2_config_t* outConfigs)
{
    QLOG("hwc get_display_configs display=%llu", (unsigned long long)display);
    (void)device;
    CHECK_DISPLAY(display);
    *outNumConfigs = 1;
    if (outConfigs != NULL) outConfigs[0] = PRIMARY_CONFIG;
    return HWC2_ERROR_NONE;
}

static int32_t hwc_get_display_attribute(hwc2_device_t* device, hwc2_display_t display,
                                         hwc2_config_t config, int32_t attribute,
                                         int32_t* outValue)
{
    QLOG("hwc get_display_attribute display=%llu cfg=%u attr=%d", (unsigned long long)display, config, attribute);
    (void)device;
    CHECK_DISPLAY(display);
    if (config != PRIMARY_CONFIG) return HWC2_ERROR_BAD_CONFIG;
    switch (attribute) {
        case HWC2_ATTRIBUTE_WIDTH:       *outValue = g_display_width; break;
        case HWC2_ATTRIBUTE_HEIGHT:      *outValue = g_display_height; break;
        case HWC2_ATTRIBUTE_VSYNC_PERIOD: *outValue = (int32_t)g_vsync_period_ns; break;
        case HWC2_ATTRIBUTE_DPI_X:       *outValue = g_display_dpi; break;
        case HWC2_ATTRIBUTE_DPI_Y:       *outValue = g_display_dpi; break;
        case HWC2_ATTRIBUTE_CONFIG_GROUP: *outValue = 0; break;
        default:                         *outValue = 0; break;
    }
    return HWC2_ERROR_NONE;
}

static int32_t hwc_get_active_config(hwc2_device_t* device, hwc2_display_t display,
                                     hwc2_config_t* outConfig)
{
    QLOG("hwc get_active_config display=%llu", (unsigned long long)display);
    (void)device;
    CHECK_DISPLAY(display);
    *outConfig = PRIMARY_CONFIG;
    return HWC2_ERROR_NONE;
}

static int32_t hwc_set_active_config(hwc2_device_t* device, hwc2_display_t display,
                                     hwc2_config_t config)
{
    QLOG("hwc set_active_config display=%llu cfg=%u", (unsigned long long)display, config);
    (void)device;
    CHECK_DISPLAY(display);
    if (config != PRIMARY_CONFIG) return HWC2_ERROR_BAD_CONFIG;
    return HWC2_ERROR_NONE;
}

static int32_t hwc_get_display_name(hwc2_device_t* device, hwc2_display_t display,
                                    uint32_t* outSize, char* outName)
{
    QLOG("hwc get_display_name display=%llu", (unsigned long long)display);
    static const char* name = "qemu-dummy";
    size_t len = strlen(name);
    (void)device;
    CHECK_DISPLAY(display);
    if (outName != NULL) memcpy(outName, name, len);
    *outSize = (uint32_t)len;
    return HWC2_ERROR_NONE;
}

static int32_t hwc_set_power_mode(hwc2_device_t* device, hwc2_display_t display, int32_t mode)
{
    QLOG("hwc set_power_mode display=%llu mode=%d", (unsigned long long)display, mode);
    (void)device; (void)mode;
    CHECK_DISPLAY(display);
    return HWC2_ERROR_NONE;
}

static int32_t hwc_set_vsync_enabled(hwc2_device_t* device, hwc2_display_t display,
                                     int32_t enabled)
{
    QLOG("hwc set_vsync_enabled display=%llu enabled=%d", (unsigned long long)display, enabled);
    (void)device;
    CHECK_DISPLAY(display);
    g_vsync_enabled = (enabled == HWC2_VSYNC_ENABLE) ? 1 : 0;
    if (g_vsync_enabled && !g_vsync_thread_started) {
        if (pthread_create(&g_vsync_thread, NULL, vsync_loop, NULL) == 0) {
            g_vsync_thread_started = 1;
        }
    }
    return HWC2_ERROR_NONE;
}

static int32_t hwc_get_client_target_support(hwc2_device_t* device, hwc2_display_t display,
                                             uint32_t width, uint32_t height, int32_t format,
                                             int32_t dataspace)
{
    QLOG("hwc get_client_target_support display=%llu %ux%u fmt=%d", (unsigned long long)display, width, height, format);
    (void)device; (void)width; (void)height; (void)format; (void)dataspace;
    CHECK_DISPLAY(display);
    return HWC2_ERROR_NONE;
}

static int32_t hwc_get_color_modes(hwc2_device_t* device, hwc2_display_t display,
                                   uint32_t* outNumModes, int32_t* outModes)
{
    QLOG("hwc get_color_modes display=%llu", (unsigned long long)display);
    (void)device;
    CHECK_DISPLAY(display);
    *outNumModes = 1;
    if (outModes != NULL) outModes[0] = 0; /* ColorMode::NATIVE */
    return HWC2_ERROR_NONE;
}

static int32_t hwc_set_color_mode(hwc2_device_t* device, hwc2_display_t display, int32_t mode)
{
    QLOG("hwc set_color_mode display=%llu mode=%d", (unsigned long long)display, mode);
    (void)device; (void)mode;
    CHECK_DISPLAY(display);
    return HWC2_ERROR_NONE;
}

static int32_t hwc_set_color_transform(hwc2_device_t* device, hwc2_display_t display,
                                       const float* matrix, int32_t hint)
{
    QLOG("hwc set_color_transform display=%llu", (unsigned long long)display);
    (void)device; (void)matrix; (void)hint;
    CHECK_DISPLAY(display);
    return HWC2_ERROR_NONE;
}

static int32_t hwc_get_doze_support(hwc2_device_t* device, hwc2_display_t display,
                                    int32_t* outSupport)
{
    QLOG("hwc get_doze_support display=%llu", (unsigned long long)display);
    (void)device;
    CHECK_DISPLAY(display);
    *outSupport = 0;
    return HWC2_ERROR_NONE;
}

static int32_t hwc_get_hdr_capabilities(hwc2_device_t* device, hwc2_display_t display,
                                        uint32_t* outNumTypes, int32_t* outTypes,
                                        float* outMaxLuminance, float* outMaxAverageLuminance,
                                        float* outMinLuminance)
{
    QLOG("hwc get_hdr_capabilities display=%llu", (unsigned long long)display);
    (void)device; (void)outTypes;
    CHECK_DISPLAY(display);
    *outNumTypes = 0;
    if (outMaxLuminance != NULL) *outMaxLuminance = 0.0f;
    if (outMaxAverageLuminance != NULL) *outMaxAverageLuminance = 0.0f;
    if (outMinLuminance != NULL) *outMinLuminance = 0.0f;
    return HWC2_ERROR_NONE;
}

static int32_t hwc_get_display_capabilities(hwc2_device_t* device, hwc2_display_t display,
                                            uint32_t* outNumCapabilities,
                                            uint32_t* outCapabilities)
{
    QLOG("hwc get_display_capabilities display=%llu", (unsigned long long)display);
    (void)device; (void)outCapabilities;
    CHECK_DISPLAY(display);
    *outNumCapabilities = 0;
    return HWC2_ERROR_NONE;
}

static int32_t hwc_set_display_brightness(hwc2_device_t* device, hwc2_display_t display,
                                          float brightness)
{
    QLOG("hwc set_display_brightness display=%llu", (unsigned long long)display);
    (void)device; (void)brightness;
    CHECK_DISPLAY(display);
    return HWC2_ERROR_NONE;
}

static int32_t hwc_create_layer(hwc2_device_t* device, hwc2_display_t display,
                                hwc2_layer_t* outLayer)
{
    (void)device;
    CHECK_DISPLAY(display);
    hwc2_layer_t id = g_next_layer_id++;
    pthread_mutex_lock(&g_layer_lock);
    if (g_layer_count < MAX_LAYERS)
        g_layers[g_layer_count++] = id;
    pthread_mutex_unlock(&g_layer_lock);
    *outLayer = id;
    return HWC2_ERROR_NONE;
}

static int32_t hwc_destroy_layer(hwc2_device_t* device, hwc2_display_t display,
                                 hwc2_layer_t layer)
{
    (void)device;
    CHECK_DISPLAY(display);
    pthread_mutex_lock(&g_layer_lock);
    for (int i = 0; i < g_layer_count; i++) {
        if (g_layers[i] == layer) {
            g_layers[i] = g_layers[--g_layer_count];
            break;
        }
    }
    pthread_mutex_unlock(&g_layer_lock);
    return HWC2_ERROR_NONE;
}

static int32_t hwc_validate_display(hwc2_device_t* device, hwc2_display_t display,
                                    uint32_t* outNumTypes, uint32_t* outNumRequests)
{
    (void)device;
    CHECK_DISPLAY(display);
    pthread_mutex_lock(&g_layer_lock);
    *outNumTypes = (uint32_t)g_layer_count;
    pthread_mutex_unlock(&g_layer_lock);
    *outNumRequests = 0;
    return HWC2_ERROR_NONE;
}

static int32_t hwc_accept_display_changes(hwc2_device_t* device, hwc2_display_t display)
{
    (void)device;
    CHECK_DISPLAY(display);
    return HWC2_ERROR_NONE;
}

/* 把 SurfaceFlinger 交来的 client target（qemu-allocator 的 memfd）写到物理屏幕 */
static void blit_target_to_fb(void)
{
    if (g_fb_mem == NULL || g_fb_bpp != 32) return;
    pthread_mutex_lock(&g_target_lock);
    const uint8_t* src = g_target_map;
    const uint32_t tw = g_target_width;
    const uint32_t th = g_target_height;
    const uint32_t ts = g_target_stride;
    if (src == NULL || tw == 0 || th == 0) {
        pthread_mutex_unlock(&g_target_lock);
        return;
    }
    const uint32_t dw = (uint32_t)g_display_width;
    const uint32_t dh = (uint32_t)g_display_height;
    /* HAL_PIXEL_FORMAT_BGRA_8888=5 字节序与 framebuffer 一致，其余按 RGBA 交换 R/B */
    const bool swap_rb = (g_target_format != 5);
    if (tw == dw && th == dh && ts == tw) {
        for (uint32_t y = 0; y < dh; y++) {
            const uint32_t* srow = (const uint32_t*)(src + (size_t)y * ts * 4);
            uint32_t* drow = (uint32_t*)(g_fb_mem + (size_t)y * g_fb_stride);
            for (uint32_t x = 0; x < dw; x++) {
                uint32_t p = srow[x];
                if (swap_rb)
                    p = (p & 0xff000000u) | ((p & 0x000000ffu) << 16) |
                        (p & 0x0000ff00u) | ((p & 0x00ff0000u) >> 16);
                drow[x] = p | 0xff000000u;
            }
        }
    } else {
        /* 尺寸不一致时最近邻缩放 */
        for (uint32_t y = 0; y < dh; y++) {
            uint32_t sy = (uint32_t)((uint64_t)y * th / dh);
            const uint32_t* srow = (const uint32_t*)(src + (size_t)sy * ts * 4);
            uint32_t* drow = (uint32_t*)(g_fb_mem + (size_t)y * g_fb_stride);
            for (uint32_t x = 0; x < dw; x++) {
                uint32_t sx = (uint32_t)((uint64_t)x * tw / dw);
                uint32_t p = srow[sx];
                if (swap_rb)
                    p = (p & 0xff000000u) | ((p & 0x000000ffu) << 16) |
                        (p & 0x0000ff00u) | ((p & 0x00ff0000u) >> 16);
                drow[x] = p | 0xff000000u;
            }
        }
    }
    pthread_mutex_unlock(&g_target_lock);
}

static int32_t hwc_present_display(hwc2_device_t* device, hwc2_display_t display,
                                   int32_t* outPresentFence)
{
    static int n_=0; if (n_++ < 8) QLOG("hwc present_display display=%llu", (unsigned long long)display);
    (void)device;
    CHECK_DISPLAY(display);
    /* 同步拷贝完成，且客户端立即看到画面，所以返回 -1（无 present fence）即可 */
    blit_target_to_fb();
    if (outPresentFence != NULL) *outPresentFence = -1;
    return HWC2_ERROR_NONE;
}

static int32_t hwc_get_changed_composition_types(hwc2_device_t* device,
                                                 hwc2_display_t display,
                                                 uint32_t* outNumElements,
                                                 hwc2_layer_t* outLayers, int32_t* outTypes)
{
    (void)device;
    CHECK_DISPLAY(display);
    pthread_mutex_lock(&g_layer_lock);
    *outNumElements = (uint32_t)g_layer_count;
    if (outLayers != NULL && outTypes != NULL) {
        for (int i = 0; i < g_layer_count; i++) {
            outLayers[i] = g_layers[i];
            outTypes[i] = HWC2_COMPOSITION_CLIENT;
        }
    }
    pthread_mutex_unlock(&g_layer_lock);
    return HWC2_ERROR_NONE;
}

static int32_t hwc_get_display_requests(hwc2_device_t* device, hwc2_display_t display,
                                        int32_t* outDisplayRequests, uint32_t* outNumElements,
                                        hwc2_layer_t* outLayers, int32_t* outLayerRequests)
{
    static int n_=0; if (n_++ < 8) QLOG("hwc get_display_requests display=%llu", (unsigned long long)display);
    (void)device; (void)outLayers; (void)outLayerRequests;
    CHECK_DISPLAY(display);
    *outDisplayRequests = 0;
    *outNumElements = 0;
    return HWC2_ERROR_NONE;
}

static int32_t hwc_get_release_fences(hwc2_device_t* device, hwc2_display_t display,
                                      uint32_t* outNumElements, hwc2_layer_t* outLayers,
                                      int32_t* outFences)
{
    static int n_=0; if (n_++ < 8) QLOG("hwc get_release_fences display=%llu", (unsigned long long)display);
    (void)device; (void)outLayers; (void)outFences;
    CHECK_DISPLAY(display);
    *outNumElements = 0;
    return HWC2_ERROR_NONE;
}

static void hwc_dump(hwc2_device_t* device, uint32_t* outSize, char* outBuffer)
{
    (void)device; (void)outBuffer;
    if (outSize != NULL) *outSize = 0;
}

/* 所有 setLayer* / setClientTarget / setOutputBuffer / setCursorPosition 均空实现 */
#define STUB_SET_INT(name, argtype) \
    static int32_t hwc_##name(hwc2_device_t* device, hwc2_display_t display, \
                              hwc2_layer_t layer, argtype arg) \
    { \
        (void)device; (void)arg; \
        QLOG("hwc " #name " display=%llu layer=%llu", (unsigned long long)display, (unsigned long long)layer); \
        CHECK_DISPLAY(display); \
        return HWC2_ERROR_NONE; \
    }

STUB_SET_INT(set_layer_blend_mode, int32_t)
STUB_SET_INT(set_layer_composition_type, int32_t)
STUB_SET_INT(set_layer_dataspace, int32_t)
STUB_SET_INT(set_layer_transform, int32_t)
STUB_SET_INT(set_layer_z_order, uint32_t)

#define STUB_SET_STRUCT(name, argtype) \
    static int32_t hwc_##name(hwc2_device_t* device, hwc2_display_t display, \
                              hwc2_layer_t layer, argtype arg) \
    { \
        (void)device; (void)arg; \
        QLOG("hwc " #name " display=%llu layer=%llu", (unsigned long long)display, (unsigned long long)layer); \
        CHECK_DISPLAY(display); \
        return HWC2_ERROR_NONE; \
    }

STUB_SET_STRUCT(set_layer_color, hwc_color_t)
STUB_SET_STRUCT(set_layer_display_frame, hwc_rect_t)
STUB_SET_STRUCT(set_layer_plane_alpha, float)
STUB_SET_STRUCT(set_layer_source_crop, hwc_frect_t)
STUB_SET_STRUCT(set_layer_surface_damage, hwc_region_t)
STUB_SET_STRUCT(set_layer_visible_region, hwc_region_t)

static int32_t hwc_set_layer_buffer(hwc2_device_t* device, hwc2_display_t display,
                                    hwc2_layer_t layer, buffer_handle_t buffer,
                                    int32_t acquireFence)
{
    QLOG("hwc set_layer_buffer display=%llu layer=%llu", (unsigned long long)display, (unsigned long long)layer);
    (void)device; (void)layer; (void)buffer;
    CHECK_DISPLAY(display);
    /* 所有图层都是 client composition，HWC 只需关闭 HWC2 交给它的 fence */
    if (acquireFence >= 0) close(acquireFence);
    return HWC2_ERROR_NONE;
}

static int32_t hwc_set_cursor_position(hwc2_device_t* device, hwc2_display_t display,
                                       hwc2_layer_t layer, int32_t x, int32_t y)
{
    QLOG("hwc set_cursor_position display=%llu layer=%llu", (unsigned long long)display, (unsigned long long)layer);
    (void)device; (void)layer; (void)x; (void)y;
    CHECK_DISPLAY(display);
    return HWC2_ERROR_NONE;
}

static int32_t hwc_set_client_target(hwc2_device_t* device, hwc2_display_t display,
                                     buffer_handle_t target, int32_t acquireFence,
                                     int32_t dataspace, hwc_region_t damage)
{
    static int n_ = 0;
    if (n_++ < 4) QLOG("hwc set_client_target display=%llu fence=%d", (unsigned long long)display, acquireFence);
    (void)device; (void)dataspace; (void)damage;
    CHECK_DISPLAY(display);

    /*
     * 等 SwiftShader 渲染的 acquire fence 就绪（sync_file 支持 poll），并消费掉该 fd。
     * 必须一直等到 signaled：100ms 超时就继续会读到只渲染了一半的 client target，
     * 屏幕出现固定花屏条纹（软件渲染一帧可能超过 100ms）。5 秒兜底避免卡死。
     */
    if (acquireFence >= 0) {
        struct pollfd pfd = { .fd = acquireFence, .events = POLLIN };
        int waited_ms = 0;
        while (waited_ms < 5000) {
            int pr = poll(&pfd, 1, 100);
            if (pr > 0) break;
            waited_ms += 100;
        }
        close(acquireFence);
    }
    if (target == NULL) return HWC2_ERROR_NONE;

    pthread_mutex_lock(&g_target_lock);
    if (g_target_map != NULL) {
        munmap(g_target_map, g_target_size);
        g_target_map = NULL;
        g_target_size = 0;
    }
    const native_handle_t* h = (const native_handle_t*)target;
    if (h->numFds >= 1 && h->numInts >= 8) {
        const int32_t* ints = &h->data[h->numFds];
        if (ints[0] == HANDLE_MAGIC) {
            uint32_t w = (uint32_t)ints[1];
            uint32_t hh = (uint32_t)ints[2];
            uint32_t stride = (uint32_t)ints[4];
            if (w != 0 && hh != 0 && stride != 0) {
                size_t size = (size_t)stride * hh * 4;
                void* map = mmap(NULL, size, PROT_READ, MAP_SHARED, h->data[0], 0);
                if (map == MAP_FAILED) {
                    if (n_ <= 4) QLOG("client target mmap failed: %s", strerror(errno));
                } else {
                    g_target_map = map;
                    g_target_size = size;
                    g_target_width = w;
                    g_target_height = hh;
                    g_target_stride = stride;
                    g_target_format = ints[3];
                }
            }
        } else if (n_ <= 4) {
            QLOG("client target unknown handle magic=0x%x", ints[0]);
        }
    }
    pthread_mutex_unlock(&g_target_lock);
    if (n_ <= 4)
        ALOG("client target %ux%u stride=%u fmt=%d map=%p", g_target_width, g_target_height,
             g_target_stride, g_target_format, (void*)g_target_map);
    return HWC2_ERROR_NONE;
}

static int32_t hwc_set_output_buffer(hwc2_device_t* device, hwc2_display_t display,
                                     buffer_handle_t buffer, int32_t releaseFence)
{
    QLOG("hwc set_output_buffer display=%llu", (unsigned long long)display);
    (void)device; (void)buffer;
    CHECK_DISPLAY(display);
    if (releaseFence >= 0) close(releaseFence);
    return HWC2_ERROR_NONE;
}

static hwc2_function_pointer_t hwc_get_function(hwc2_device_t* device, int32_t descriptor)
{
    (void)device;
    switch (descriptor) {
        case HWC2_FUNCTION_REGISTER_CALLBACK:
            return (hwc2_function_pointer_t)hwc_register_callback;
        case HWC2_FUNCTION_GET_MAX_VIRTUAL_DISPLAY_COUNT:
            return (hwc2_function_pointer_t)hwc_get_max_virtual_display_count;
        case HWC2_FUNCTION_CREATE_VIRTUAL_DISPLAY:
            return (hwc2_function_pointer_t)hwc_create_virtual_display;
        case HWC2_FUNCTION_DESTROY_VIRTUAL_DISPLAY:
            return (hwc2_function_pointer_t)hwc_destroy_virtual_display;
        case HWC2_FUNCTION_GET_DISPLAY_TYPE:
            return (hwc2_function_pointer_t)hwc_get_display_type;
        case HWC2_FUNCTION_GET_DISPLAY_CONFIGS:
            return (hwc2_function_pointer_t)hwc_get_display_configs;
        case HWC2_FUNCTION_GET_DISPLAY_ATTRIBUTE:
            return (hwc2_function_pointer_t)hwc_get_display_attribute;
        case HWC2_FUNCTION_GET_ACTIVE_CONFIG:
            return (hwc2_function_pointer_t)hwc_get_active_config;
        case HWC2_FUNCTION_SET_ACTIVE_CONFIG:
            return (hwc2_function_pointer_t)hwc_set_active_config;
        case HWC2_FUNCTION_GET_DISPLAY_NAME:
            return (hwc2_function_pointer_t)hwc_get_display_name;
        case HWC2_FUNCTION_SET_POWER_MODE:
            return (hwc2_function_pointer_t)hwc_set_power_mode;
        case HWC2_FUNCTION_SET_VSYNC_ENABLED:
            return (hwc2_function_pointer_t)hwc_set_vsync_enabled;
        case HWC2_FUNCTION_GET_CLIENT_TARGET_SUPPORT:
            return (hwc2_function_pointer_t)hwc_get_client_target_support;
        case HWC2_FUNCTION_GET_COLOR_MODES:
            return (hwc2_function_pointer_t)hwc_get_color_modes;
        case HWC2_FUNCTION_SET_COLOR_MODE:
            return (hwc2_function_pointer_t)hwc_set_color_mode;
        case HWC2_FUNCTION_SET_COLOR_TRANSFORM:
            return (hwc2_function_pointer_t)hwc_set_color_transform;
        case HWC2_FUNCTION_GET_DOZE_SUPPORT:
            return (hwc2_function_pointer_t)hwc_get_doze_support;
        case HWC2_FUNCTION_GET_HDR_CAPABILITIES:
            return (hwc2_function_pointer_t)hwc_get_hdr_capabilities;
        case HWC2_FUNCTION_GET_DISPLAY_CAPABILITIES:
            return (hwc2_function_pointer_t)hwc_get_display_capabilities;
        case HWC2_FUNCTION_SET_DISPLAY_BRIGHTNESS:
            return (hwc2_function_pointer_t)hwc_set_display_brightness;
        case HWC2_FUNCTION_CREATE_LAYER:
            return (hwc2_function_pointer_t)hwc_create_layer;
        case HWC2_FUNCTION_DESTROY_LAYER:
            return (hwc2_function_pointer_t)hwc_destroy_layer;
        case HWC2_FUNCTION_VALIDATE_DISPLAY:
            return (hwc2_function_pointer_t)hwc_validate_display;
        case HWC2_FUNCTION_ACCEPT_DISPLAY_CHANGES:
            return (hwc2_function_pointer_t)hwc_accept_display_changes;
        case HWC2_FUNCTION_PRESENT_DISPLAY:
            return (hwc2_function_pointer_t)hwc_present_display;
        case HWC2_FUNCTION_GET_CHANGED_COMPOSITION_TYPES:
            return (hwc2_function_pointer_t)hwc_get_changed_composition_types;
        case HWC2_FUNCTION_GET_DISPLAY_REQUESTS:
            return (hwc2_function_pointer_t)hwc_get_display_requests;
        case HWC2_FUNCTION_GET_RELEASE_FENCES:
            return (hwc2_function_pointer_t)hwc_get_release_fences;
        case HWC2_FUNCTION_DUMP:
            return (hwc2_function_pointer_t)hwc_dump;
        case HWC2_FUNCTION_SET_LAYER_BUFFER:
            return (hwc2_function_pointer_t)hwc_set_layer_buffer;
        case HWC2_FUNCTION_SET_LAYER_BLEND_MODE:
            return (hwc2_function_pointer_t)hwc_set_layer_blend_mode;
        case HWC2_FUNCTION_SET_LAYER_COMPOSITION_TYPE:
            return (hwc2_function_pointer_t)hwc_set_layer_composition_type;
        case HWC2_FUNCTION_SET_LAYER_DATASPACE:
            return (hwc2_function_pointer_t)hwc_set_layer_dataspace;
        case HWC2_FUNCTION_SET_LAYER_TRANSFORM:
            return (hwc2_function_pointer_t)hwc_set_layer_transform;
        case HWC2_FUNCTION_SET_LAYER_Z_ORDER:
            return (hwc2_function_pointer_t)hwc_set_layer_z_order;
        case HWC2_FUNCTION_SET_LAYER_COLOR:
            return (hwc2_function_pointer_t)hwc_set_layer_color;
        case HWC2_FUNCTION_SET_LAYER_DISPLAY_FRAME:
            return (hwc2_function_pointer_t)hwc_set_layer_display_frame;
        case HWC2_FUNCTION_SET_LAYER_PLANE_ALPHA:
            return (hwc2_function_pointer_t)hwc_set_layer_plane_alpha;
        case HWC2_FUNCTION_SET_LAYER_SOURCE_CROP:
            return (hwc2_function_pointer_t)hwc_set_layer_source_crop;
        case HWC2_FUNCTION_SET_LAYER_SURFACE_DAMAGE:
            return (hwc2_function_pointer_t)hwc_set_layer_surface_damage;
        case HWC2_FUNCTION_SET_LAYER_VISIBLE_REGION:
            return (hwc2_function_pointer_t)hwc_set_layer_visible_region;
        case HWC2_FUNCTION_SET_CURSOR_POSITION:
            return (hwc2_function_pointer_t)hwc_set_cursor_position;
        case HWC2_FUNCTION_SET_CLIENT_TARGET:
            return (hwc2_function_pointer_t)hwc_set_client_target;
        case HWC2_FUNCTION_SET_OUTPUT_BUFFER:
            return (hwc2_function_pointer_t)hwc_set_output_buffer;
        default:
            QLOG("hwc getFunction UNIMPLEMENTED desc=%d", descriptor);
            return NULL;
    }
}

static int hwc_close(struct hw_device_t* device)
{
    (void)device;
    return 0;
}

static hwc2_device_t g_device = {
    .common = {
        .tag = HARDWARE_DEVICE_TAG,
        .version = HWC_DEVICE_API_VERSION_2_0,
        .module = NULL,
        .close = hwc_close,
    },
    .getCapabilities = hwc_get_capabilities,
    .getFunction = hwc_get_function,
};

static int hwc_open(const struct hw_module_t* module, const char* id,
                    struct hw_device_t** device)
{
    if (id == NULL || strcmp(id, HWC_HARDWARE_COMPOSER) != 0) {
        return -EINVAL;
    }
    fb_probe();
    g_device.common.module = (struct hw_module_t*)module;
    *device = &g_device.common;
    return 0;
}

static struct hw_module_methods_t g_methods = {
    .open = hwc_open,
};

hw_module_t HAL_MODULE_INFO_SYM = {
    .tag = HARDWARE_MODULE_TAG,
    .module_api_version = HWC_MODULE_API_VERSION_0_1,
    .hal_api_version = HARDWARE_HAL_API_VERSION,
    .id = HWC_HARDWARE_MODULE_ID,
    .name = "QEMU dummy hwcomposer2",
    .author = "ywhdzrb",
    .methods = &g_methods,
};
