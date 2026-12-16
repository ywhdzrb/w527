/*
 * QEMU virt 用 legacy gralloc HAL（gralloc.qemu.so，ro.hardware.gralloc=qemu）
 *
 * 背景：SwiftShader 的 libEGL_swiftshader.so（Android 10 模拟器版）通过
 * hw_get_module("gralloc") 加载 gralloc 模块，对其 window surface 的
 * ANativeWindowBuffer handle 调用 lock() 取像素地址来软件渲染。默认的
 * gralloc.default.so（fb gralloc）不认识 allocator-qemu 生成的 handle，
 * lock 拿不到地址导致 SwiftShader glClear 写空指针 SIGSEGV。
 *
 * 本模块与 allocator-qemu / mapper-qemu 使用同一 handle 布局：
 *   numFds = 1, data[0] = memfd
 *   numInts = 8: data[1..8] = [magic 0x51454d55, width, height, format,
 *                               stride(px), usage_lo, usage_hi, layerCount]
 * lock() 把 handle 的 memfd mmap 进本进程并返回地址（按 fd 缓存映射）。
 */
#include <hardware/gralloc.h>
#include <hardware/hardware.h>
#include <cutils/native_handle.h>

#include <errno.h>
#include <fcntl.h>
#include <linux/memfd.h>
#include <pthread.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/syscall.h>
#include <unistd.h>

#define QEMU_GRALLOC_MAGIC 0x51454d55
#define QEMU_HANDLE_INTS 8
#define MAP_CACHE_SIZE 256

typedef struct {
    int fd;
    void* ptr;
    size_t size;
} map_entry_t;

static map_entry_t g_maps[MAP_CACHE_SIZE];
static pthread_mutex_t g_map_lock = PTHREAD_MUTEX_INITIALIZER;

static void* map_buffer_fd(int fd, size_t size)
{
    pthread_mutex_lock(&g_map_lock);
    for (int i = 0; i < MAP_CACHE_SIZE; i++) {
        if (g_maps[i].ptr != NULL && g_maps[i].fd == fd && g_maps[i].size >= size) {
            void* p = g_maps[i].ptr;
            pthread_mutex_unlock(&g_map_lock);
            return p;
        }
    }
    void* p = mmap(NULL, size, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (p == MAP_FAILED) {
        pthread_mutex_unlock(&g_map_lock);
        return NULL;
    }
    for (int i = 0; i < MAP_CACHE_SIZE; i++) {
        if (g_maps[i].ptr == NULL) {
            g_maps[i].fd = fd;
            g_maps[i].ptr = p;
            g_maps[i].size = size;
            break;
        }
    }
    pthread_mutex_unlock(&g_map_lock);
    return p;
}

static native_handle_t* make_buffer_handle(uint32_t width, uint32_t height, uint32_t format,
                                           uint32_t layer_count, uint64_t usage,
                                           uint32_t* out_stride)
{
    if (width == 0) width = 64;
    if (height == 0) height = 64;
    if (layer_count == 0) layer_count = 1;
    const uint32_t stride = width;
    const size_t size = (size_t)stride * height * layer_count * 4;

    int fd = (int)syscall(__NR_memfd_create, "qemu_gralloc", MFD_CLOEXEC);
    if (fd < 0) return NULL;
    if (ftruncate(fd, (off_t)size) != 0) {
        close(fd);
        return NULL;
    }
    native_handle_t* handle = native_handle_create(1, QEMU_HANDLE_INTS);
    if (handle == NULL) {
        close(fd);
        return NULL;
    }
    handle->data[0] = fd;
    int32_t* ints = &handle->data[1];
    ints[0] = QEMU_GRALLOC_MAGIC;
    ints[1] = (int32_t)width;
    ints[2] = (int32_t)height;
    ints[3] = (int32_t)format;
    ints[4] = (int32_t)stride;
    ints[5] = (int32_t)(uint32_t)(usage & 0xffffffffu);
    ints[6] = (int32_t)(uint32_t)(usage >> 32);
    ints[7] = (int32_t)layer_count;
    if (out_stride != NULL) *out_stride = stride;
    return handle;
}

static int qemu_gralloc_register_buffer(struct gralloc_module_t const* module,
                                        buffer_handle_t handle)
{
    (void)module;
    (void)handle;
    return 0;
}

static int qemu_gralloc_unregister_buffer(struct gralloc_module_t const* module,
                                          buffer_handle_t handle)
{
    (void)module;
    (void)handle;
    return 0;
}

static int qemu_gralloc_lock(struct gralloc_module_t const* module, buffer_handle_t handle,
                             int usage, int l, int t, int w, int h, void** vaddr)
{
    (void)module;
    (void)usage;
    (void)w;
    (void)h;
    if (handle == NULL || handle->numFds < 1 || handle->numInts < QEMU_HANDLE_INTS) {
        return -EINVAL;
    }
    const int32_t* ints = &handle->data[1];
    if (ints[0] != QEMU_GRALLOC_MAGIC) return -EINVAL;
    const uint32_t width = (uint32_t)ints[1];
    const uint32_t height = (uint32_t)ints[2];
    const uint32_t stride = (uint32_t)ints[4];
    const uint32_t layers = ints[7] > 0 ? (uint32_t)ints[7] : 1;
    if (width == 0 || height == 0 || stride == 0) return -EINVAL;
    const size_t size = (size_t)stride * height * layers * 4;
    void* base = map_buffer_fd(handle->data[0], size);
    if (base == NULL) return -errno;
    const size_t offset = (size_t)t * stride * 4 + (size_t)l * 4;
    *vaddr = (char*)base + offset;
    return 0;
}

static int qemu_gralloc_unlock(struct gralloc_module_t const* module, buffer_handle_t handle)
{
    (void)module;
    (void)handle;
    return 0;
}

static int qemu_alloc_close(struct hw_device_t* device)
{
    (void)device;
    return 0;
}

static int qemu_alloc_alloc(alloc_device_t* dev, int w, int h, int format, int usage,
                            buffer_handle_t* handle, int* stride)
{
    (void)dev;
    if (handle == NULL || w <= 0 || h <= 0) return -EINVAL;
    uint32_t st = 0;
    native_handle_t* hd = make_buffer_handle((uint32_t)w, (uint32_t)h, (uint32_t)format, 1,
                                             (uint64_t)(uint32_t)usage, &st);
    if (hd == NULL) return -ENOMEM;
    *handle = hd;
    if (stride != NULL) *stride = (int)st;
    return 0;
}

static int qemu_alloc_free(alloc_device_t* dev, buffer_handle_t handle)
{
    (void)dev;
    if (handle != NULL) {
        native_handle_close((native_handle_t*)handle);
        native_handle_delete((native_handle_t*)handle);
    }
    return 0;
}

static int qemu_gralloc_open(const struct hw_module_t* module, const char* id,
                             struct hw_device_t** device);

static struct hw_module_methods_t g_methods = {
    .open = qemu_gralloc_open,
};

gralloc_module_t HAL_MODULE_INFO_SYM = {
    .common = {
        .tag = HARDWARE_MODULE_TAG,
        .module_api_version = GRALLOC_MODULE_API_VERSION_0_2,
        .hal_api_version = HARDWARE_HAL_API_VERSION,
        .id = GRALLOC_HARDWARE_MODULE_ID,
        .name = "QEMU legacy gralloc",
        .author = "ywhdzrb",
        .methods = &g_methods,
    },
    .registerBuffer = qemu_gralloc_register_buffer,
    .unregisterBuffer = qemu_gralloc_unregister_buffer,
    .lock = qemu_gralloc_lock,
    .unlock = qemu_gralloc_unlock,
    .perform = NULL,
    .lock_ycbcr = NULL,
    .lockAsync = NULL,
    .unlockAsync = NULL,
};

static alloc_device_t g_alloc_device = {
    .common = {
        .tag = HARDWARE_DEVICE_TAG,
        .version = 0,
        .module = &HAL_MODULE_INFO_SYM.common,
        .close = qemu_alloc_close,
    },
    .alloc = qemu_alloc_alloc,
    .free = qemu_alloc_free,
};

static int qemu_gralloc_open(const struct hw_module_t* module, const char* id,
                             struct hw_device_t** device)
{
    if (id == NULL || strcmp(id, GRALLOC_HARDWARE_GPU0) != 0) return -EINVAL;
    g_alloc_device.common.module = (struct hw_module_t*)module;
    *device = &g_alloc_device.common;
    return 0;
}
