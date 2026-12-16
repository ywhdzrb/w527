/*
 * QEMU virt 用最小 HWC2 HAL 模块（hwcomposer.qemu.so）
 *
 * 背景：emulator 的 hwcomposer.ranchu 依赖 /dev/goldfish_pipe 连接 host 侧
 * OpenGLES 渲染进程，普通 QEMU virt 上不可用。本模块给 composer@2.3-service
 *（passthrough 加载器）提供一套最小的 hwc2_device_t 函数表：一块固定
 * 1024x768@60Hz 的主显示，所有图层都由 HAL 认领并空转丢弃帧（presentDisplay
 * 不真正合成），目的是让 SurfaceFlinger 完成初始化并注册 HIDL 服务，使
 * QEMU 中的 Android 12 GSI 走到 sys.boot_completed。
 *
 * 依赖：AOSP android-12.1.0_r1 的 hardware/hwcomposer2.h、hwcomposer_defs.h、
 * hardware.h、gralloc.h 及 cutils/system 头（都在 include/ 下）。
 */
#include <hardware/hwcomposer2.h>

#include <errno.h>
#include <pthread.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

#define QLOG(...) do { fprintf(stderr, __VA_ARGS__); fputc('\n', stderr); } while (0)

#define PRIMARY_DISPLAY  1u
#define PRIMARY_CONFIG   1u
#define DISPLAY_WIDTH    1024
#define DISPLAY_HEIGHT   768
#define DISPLAY_DPI      160000 /* dots per thousand inch, 160 dpi */
#define VSYNC_PERIOD_NS  200000000LL /* 5fps：QEMU TCG + SwiftShader 软件渲染慢，60Hz 会把 SF 淹没 */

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

/* 以 60Hz 节奏向 composer service 回传 VSYNC 时间戳（单调时钟纳秒） */
static void* vsync_loop(void* arg)
{
    (void)arg;
    struct timespec next;
    clock_gettime(CLOCK_MONOTONIC, &next);
    for (;;) {
        next.tv_nsec += VSYNC_PERIOD_NS;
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
        case HWC2_ATTRIBUTE_WIDTH:       *outValue = DISPLAY_WIDTH; break;
        case HWC2_ATTRIBUTE_HEIGHT:      *outValue = DISPLAY_HEIGHT; break;
        case HWC2_ATTRIBUTE_VSYNC_PERIOD: *outValue = (int32_t)VSYNC_PERIOD_NS; break;
        case HWC2_ATTRIBUTE_DPI_X:       *outValue = DISPLAY_DPI; break;
        case HWC2_ATTRIBUTE_DPI_Y:       *outValue = DISPLAY_DPI; break;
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
    QLOG("hwc create_layer display=%llu", (unsigned long long)display);
    (void)device;
    CHECK_DISPLAY(display);
    *outLayer = g_next_layer_id++;
    return HWC2_ERROR_NONE;
}

static int32_t hwc_destroy_layer(hwc2_device_t* device, hwc2_display_t display,
                                 hwc2_layer_t layer)
{
    QLOG("hwc destroy_layer display=%llu layer=%llu", (unsigned long long)display, (unsigned long long)layer);
    (void)device; (void)layer;
    CHECK_DISPLAY(display);
    return HWC2_ERROR_NONE;
}

static int32_t hwc_validate_display(hwc2_device_t* device, hwc2_display_t display,
                                    uint32_t* outNumTypes, uint32_t* outNumRequests)
{
    static int n_=0; if (n_++ < 8) QLOG("hwc validate_display display=%llu", (unsigned long long)display);
    (void)device;
    CHECK_DISPLAY(display);
    *outNumTypes = 0;
    *outNumRequests = 0;
    return HWC2_ERROR_NONE;
}

static int32_t hwc_accept_display_changes(hwc2_device_t* device, hwc2_display_t display)
{
    static int n_=0; if (n_++ < 8) QLOG("hwc accept_display_changes display=%llu", (unsigned long long)display);
    (void)device;
    CHECK_DISPLAY(display);
    return HWC2_ERROR_NONE;
}

static int32_t hwc_present_display(hwc2_device_t* device, hwc2_display_t display,
                                   int32_t* outPresentFence)
{
    static int n_=0; if (n_++ < 8) QLOG("hwc present_display display=%llu", (unsigned long long)display);
    (void)device;
    CHECK_DISPLAY(display);
    if (outPresentFence != NULL) *outPresentFence = -1;
    return HWC2_ERROR_NONE;
}

static int32_t hwc_get_changed_composition_types(hwc2_device_t* device,
                                                 hwc2_display_t display,
                                                 uint32_t* outNumElements,
                                                 hwc2_layer_t* outLayers, int32_t* outTypes)
{
    static int n_=0; if (n_++ < 8) QLOG("hwc get_changed_composition_types display=%llu", (unsigned long long)display);
    (void)device; (void)outLayers; (void)outTypes;
    CHECK_DISPLAY(display);
    *outNumElements = 0;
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
    (void)device; (void)layer; (void)buffer; (void)acquireFence;
    CHECK_DISPLAY(display);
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
    QLOG("hwc set_client_target display=%llu fence=%d", (unsigned long long)display, acquireFence);
    (void)device; (void)target; (void)acquireFence; (void)dataspace; (void)damage;
    CHECK_DISPLAY(display);
    return HWC2_ERROR_NONE;
}

static int32_t hwc_set_output_buffer(hwc2_device_t* device, hwc2_display_t display,
                                     buffer_handle_t buffer, int32_t releaseFence)
{
    QLOG("hwc set_output_buffer display=%llu", (unsigned long long)display);
    (void)device; (void)buffer; (void)releaseFence;
    CHECK_DISPLAY(display);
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
