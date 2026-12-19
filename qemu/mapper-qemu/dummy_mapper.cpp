/*
 * QEMU virt 用最小 mapper@3.0 passthrough 实现
 *
 * 背景：emulator 的 android.hardware.graphics.mapper@3.0-impl-ranchu.so 在
 * HIDL_FETCH_IMapper 里强依赖 /dev/goldfish_address_space（QEMU virt 没有），
 * 初始化即 LOG(FATAL)。composer@2.3-service 的 ComposerHandleImporter::init()
 * 会先 getService(mapper 4.0) -> 3.0 -> 2.0，3.0 走 passthrough 加载该库就崩。
 *
 * 本库以同名替换它：importBuffer 只做 native_handle 克隆并原样返回，freeBuffer
 * 释放克隆，getTransportSize 回报 fd/int 数，其余方法返回 UNSUPPORTED。配合
 * hwc-qemu 的 dummy HWC2（不做真实合成），足以让 composer 服务完成 createClient
 * 并注册 IComposer/default。
 *
 * 头文件由 hidl-gen（Debian hidl-gen 10.0.0+r36）+ AOSP android-12.1.0_r1 的
 * .hal 生成，放在 include/ 下。
 */
#include <android/hardware/graphics/mapper/3.0/IMapper.h>

#include <cutils/native_handle.h>
#include <hidl/HidlSupport.h>
#include <hidl/Status.h>

#include <pthread.h>
#include <sys/mman.h>

#include <cstdint>

using android::hardware::hidl_handle;
using android::hardware::hidl_vec;
using android::hardware::Return;
using android::hardware::Void;
using android::hardware::graphics::mapper::V3_0::Error;
using android::hardware::graphics::mapper::V3_0::IMapper;
using android::hardware::graphics::mapper::V3_0::YCbCrLayout;
using BufferDescriptorInfo = IMapper::BufferDescriptorInfo;

namespace {

constexpr int32_t kHandleMagic = 0x51454d55;  // 'QEMU'，与 allocator-qemu/gralloc-qemu 约定
constexpr int kMapCacheSize = 256;

struct MapEntry {
    int fd;
    void* ptr;
    size_t size;
};
MapEntry g_maps[kMapCacheSize];
pthread_mutex_t g_map_lock = PTHREAD_MUTEX_INITIALIZER;

void* mapBufferFd(int fd, size_t size)
{
    pthread_mutex_lock(&g_map_lock);
    for (int i = 0; i < kMapCacheSize; i++) {
        if (g_maps[i].ptr != nullptr && g_maps[i].fd == fd && g_maps[i].size >= size) {
            void* p = g_maps[i].ptr;
            pthread_mutex_unlock(&g_map_lock);
            return p;
        }
    }
    void* p = mmap(nullptr, size, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (p == MAP_FAILED) {
        pthread_mutex_unlock(&g_map_lock);
        return nullptr;
    }
    for (int i = 0; i < kMapCacheSize; i++) {
        if (g_maps[i].ptr == nullptr) {
            g_maps[i].fd = fd;
            g_maps[i].ptr = p;
            g_maps[i].size = size;
            break;
        }
    }
    pthread_mutex_unlock(&g_map_lock);
    return p;
}

class QemuMapper : public IMapper {
  public:
    Return<void> createDescriptor(const BufferDescriptorInfo& description,
                                  createDescriptor_cb _hidl_cb) override
    {
        // 与 allocator-qemu 约定的 descriptor 布局：[width, height, format, layerCount, usage_lo, usage_hi]
        hidl_vec<uint32_t> desc(6);
        desc[0] = description.width;
        desc[1] = description.height;
        desc[2] = static_cast<uint32_t>(description.format);
        desc[3] = description.layerCount;
        desc[4] = static_cast<uint32_t>(description.usage & 0xffffffffu);
        desc[5] = static_cast<uint32_t>(description.usage >> 32);
        _hidl_cb(Error::NONE, desc);
        return Void();
    }

    Return<void> importBuffer(const hidl_handle& rawHandle,
                              importBuffer_cb _hidl_cb) override
    {
        const native_handle_t* raw = rawHandle.getNativeHandle();
        if (raw == nullptr) {
            _hidl_cb(Error::BAD_BUFFER, nullptr);
            return Void();
        }
        native_handle_t* clone = native_handle_clone(raw);
        if (clone == nullptr) {
            _hidl_cb(Error::NO_RESOURCES, nullptr);
            return Void();
        }
        _hidl_cb(Error::NONE, static_cast<void*>(clone));
        return Void();
    }

    Return<Error> freeBuffer(void* buffer) override
    {
        if (buffer != nullptr) {
            native_handle_t* handle = static_cast<native_handle_t*>(buffer);
            native_handle_close(handle);
            native_handle_delete(handle);
        }
        return Error::NONE;
    }

    Return<Error> validateBufferSize(void* buffer, const BufferDescriptorInfo& description,
                                     uint32_t stride) override
    {
        (void)buffer;
        (void)description;
        (void)stride;
        return Error::NONE;
    }

    Return<void> getTransportSize(void* buffer, getTransportSize_cb _hidl_cb) override
    {
        const native_handle_t* handle = static_cast<const native_handle_t*>(buffer);
        if (handle == nullptr) {
            _hidl_cb(Error::BAD_BUFFER, 0, 0);
            return Void();
        }
        _hidl_cb(Error::NONE, static_cast<uint32_t>(handle->numFds),
                 static_cast<uint32_t>(handle->numInts));
        return Void();
    }

    Return<void> lock(void* buffer, uint64_t cpuUsage, const IMapper::Rect& accessRegion,
                      const hidl_handle& acquireFence, lock_cb _hidl_cb) override
    {
        (void)cpuUsage;
        (void)acquireFence;
        const native_handle_t* handle = static_cast<const native_handle_t*>(buffer);
        if (handle == nullptr || handle->numFds < 1 || handle->numInts < 8 ||
            handle->data[1] != kHandleMagic) {
            _hidl_cb(Error::BAD_BUFFER, nullptr, 0, 0);
            return Void();
        }
        const int32_t* ints = &handle->data[1];
        const uint32_t height = (uint32_t)ints[2];
        const uint32_t stride = (uint32_t)ints[4];
        const uint32_t layers = ints[7] > 0 ? (uint32_t)ints[7] : 1;
        if (height == 0 || stride == 0) {
            _hidl_cb(Error::BAD_BUFFER, nullptr, 0, 0);
            return Void();
        }
        void* base = mapBufferFd(handle->data[0], (size_t)stride * height * layers * 4);
        if (base == nullptr) {
            _hidl_cb(Error::NO_RESOURCES, nullptr, 0, 0);
            return Void();
        }
        /*
         * IMapper@3.0 lock(): data 必须是整块 buffer 的左上角基址，即使
         * accessRegion 不从 (0,0) 开始；调用方自己按 stride/accessRegion 偏移。
         * 之前在这里加了 accessRegion 偏移，导致 Skia 再按自身坐标绘制时整体
         * 右/下移，写到 memfd 映射末尾之外（system_server android.ui SIGSEGV）。
         */
        _hidl_cb(Error::NONE, base, 4, (int32_t)(stride * 4));
        return Void();
    }

    Return<void> lockYCbCr(void* buffer, uint64_t cpuUsage, const IMapper::Rect& accessRegion,
                           const hidl_handle& acquireFence, lockYCbCr_cb _hidl_cb) override
    {
        (void)buffer;
        (void)cpuUsage;
        (void)accessRegion;
        (void)acquireFence;
        YCbCrLayout layout{};
        _hidl_cb(Error::UNSUPPORTED, layout);
        return Void();
    }

    Return<void> unlock(void* buffer, unlock_cb _hidl_cb) override
    {
        (void)buffer;
        hidl_handle fence;
        _hidl_cb(Error::NONE, fence);
        return Void();
    }

    Return<void> isSupported(const BufferDescriptorInfo& description,
                             isSupported_cb _hidl_cb) override
    {
        (void)description;
        _hidl_cb(Error::NONE, true);
        return Void();
    }
};

}  // namespace

extern "C" __attribute__((visibility("default"))) IMapper* HIDL_FETCH_IMapper(
    const char* name, const native_handle_t* handle)
{
    (void)name;
    (void)handle;
    return new QemuMapper();
}
