/*
 * QEMU virt 用最小 allocator@3.0 服务（注册 android.hardware.graphics.allocator@3.0::IAllocator/default）
 *
 * 背景：emulator 的 goldfish allocator 依赖 /dev/goldfish_address_space，allocate 返回错误，
 * SurfaceFlinger 的 GraphicBufferAllocator（Gralloc3Allocator）拿不到 buffer，RenderEngine
 * 在 validateOutputBufferUsage 里因 usage 不含 USAGE_HW_RENDER 而 LOG_ALWAYS_FATAL。
 *
 * 本服务实现 IAllocator@3.0：allocate 解析 dummy mapper 生成的 descriptor（[width, height,
 * format, layerCount, usage_lo, usage_hi]），用 memfd 分配像素内存，构造带元数据的
 * native_handle 返回。handle 约定：
 *   numFds = 1, data[0] = memfd
 *   numInts = 8: [magic 0x51454d55, width, height, format, stride(px), usage_lo, usage_hi, layerCount]
 * mapper-qemu 的 lock/unlock 与 legacy gralloc 模块（SwiftShader 用）按同样布局解析。
 */
#include <android/hardware/graphics/allocator/3.0/IAllocator.h>

#include <hidl/HidlTransportSupport.h>

#include <cutils/native_handle.h>
#include <fcntl.h>
#include <linux/memfd.h>
#include <sys/syscall.h>
#include <unistd.h>

#include <cstdint>
#include <vector>

using android::hardware::hidl_handle;
using android::hardware::hidl_string;
using android::hardware::hidl_vec;
using android::hardware::Return;
using android::hardware::Void;
using android::hardware::graphics::allocator::V3_0::IAllocator;
using android::hardware::graphics::mapper::V3_0::Error;

namespace {

constexpr int32_t kHandleMagic = 0x51454d55;  // 'QEMU'
constexpr int32_t kHandleInts = 8;

class QemuAllocator : public IAllocator {
  public:
    Return<void> dumpDebugInfo(dumpDebugInfo_cb _hidl_cb) override
    {
        _hidl_cb(hidl_string("qemu dummy allocator"));
        return Void();
    }

    Return<void> allocate(const hidl_vec<uint32_t>& descriptor, uint32_t count,
                          allocate_cb _hidl_cb) override
    {
        if (descriptor.size() < 6 || count == 0) {
            _hidl_cb(Error::BAD_DESCRIPTOR, 0, hidl_vec<hidl_handle>());
            return Void();
        }
        const uint32_t width = descriptor[0];
        const uint32_t height = descriptor[1];
        const uint32_t format = descriptor[2];
        const uint32_t layer_count = descriptor[3];
        const uint64_t usage = (uint64_t)descriptor[4] | ((uint64_t)descriptor[5] << 32);
        const uint32_t stride = width ? width : 64;
        size_t size = (size_t)stride * (height ? height : 64) * (layer_count ? layer_count : 1) * 4;
        if (size == 0) size = 4096;

        std::vector<hidl_handle> handles(count);
        for (uint32_t i = 0; i < count; i++) {
            int fd = (int)syscall(__NR_memfd_create, "qemu_gralloc", MFD_CLOEXEC);
            if (fd < 0) {
                _hidl_cb(Error::NO_RESOURCES, 0, hidl_vec<hidl_handle>());
                return Void();
            }
            if (ftruncate(fd, (off_t)size) != 0) {
                close(fd);
                _hidl_cb(Error::NO_RESOURCES, 0, hidl_vec<hidl_handle>());
                return Void();
            }
            native_handle_t* handle = native_handle_create(1, kHandleInts);
            if (handle == nullptr) {
                close(fd);
                _hidl_cb(Error::NO_RESOURCES, 0, hidl_vec<hidl_handle>());
                return Void();
            }
            handle->data[0] = fd;
            int32_t* ints = &handle->data[1];
            ints[0] = kHandleMagic;
            ints[1] = (int32_t)width;
            ints[2] = (int32_t)height;
            ints[3] = (int32_t)format;
            ints[4] = (int32_t)stride;
            ints[5] = (int32_t)(uint32_t)(usage & 0xffffffffu);
            ints[6] = (int32_t)(uint32_t)(usage >> 32);
            ints[7] = (int32_t)layer_count;
            handles[i] = hidl_handle(handle);
        }
        _hidl_cb(Error::NONE, stride, hidl_vec<hidl_handle>(handles));
        return Void();
    }
};

}  // namespace

int main()
{
    android::hardware::configureRpcThreadpool(1, true);
    android::sp<IAllocator> allocator = new QemuAllocator();
    if (allocator->registerAsService("default") != android::OK) {
        return 1;
    }
    android::hardware::joinRpcThreadpool();
    return 0;
}
