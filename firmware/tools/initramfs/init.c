#define _GNU_SOURCE
#include <sys/mount.h>
#include <sys/stat.h>
#include <sys/sysmacros.h>
#include <sys/syscall.h>
#include <fcntl.h>
#include <unistd.h>
#include <string.h>
#include <errno.h>
#include <stdio.h>

/* W527 最小 initramfs init（原厂内核 + ramdisk 方案）：
 * 关键点：4.14 的 pivot_root 拒绝从“无父的 rootfs” pivot（EINVAL）。
 * 先 chroot 到一个 tmpfs（有父挂载），在 tmpfs 里挂 system 分区，再 pivot 到 system。
 * misc(p4=179:4) 0x80000 写阶段码；pivot 失败回退 chroot，保证 ADB 仍可用。
 */

#define STAGE_OFF 0x80000

static void kmsg(const char *s) {
    int fd = open("/dev/kmsg", O_WRONLY);
    if (fd >= 0) { write(fd, s, strlen(s)); close(fd); }
}

static int do_pivot_root(const char *n, const char *o) {
    return (int)syscall(__NR_pivot_root, n, o);
}

static void mknode(const char *p, mode_t mode, unsigned maj, unsigned min) {
    mknod(p, mode, makedev(maj, min));
}

static void stage(const char *s) {
    int fd = open("/dev/block/mmcblk0p4", O_WRONLY);
    if (fd < 0) return;
    char buf[32];
    memset(buf, 0, sizeof(buf));
    snprintf(buf, sizeof(buf), "%s", s);
    lseek(fd, STAGE_OFF, SEEK_SET);
    write(fd, buf, sizeof(buf));
    close(fd);
}

int main(void) {
    /* 1. rootfs 里建基础节点 + 阶段码 */
    mkdir("/dev", 0755);
    mknode("/dev/kmsg", S_IFCHR | 0600, 1, 11);
    mknode("/dev/console", S_IFCHR | 0600, 5, 1);
    mknode("/dev/null", S_IFCHR | 0666, 1, 3);
    mkdir("/dev/block", 0755);
    mknode("/dev/block/mmcblk0p4", S_IFBLK | 0600, 179, 4);
    stage("S0-START");
    kmsg("w527-initramfs: start\n");

    /* 2. chroot 到 tmpfs，让当前根有父挂载（绕过 rootfs 的 pivot_root EINVAL） */
    mkdir("/mnt", 0755);
    if (mount("tmpfs", "/mnt", "tmpfs", 0, NULL) != 0) {
        stage("S1-TMPFS-FAIL");
        for (;;) sleep(3600);
    }
    if (chroot("/mnt") != 0) {
        stage("S1-CHROOT-FAIL");
        for (;;) sleep(3600);
    }
    chdir("/");
    stage("S1-TMPFS-OK");

    /* 3. 在 tmpfs 里建节点、挂 system 分区（rw，稍后 remount ro） */
    mkdir("/dev", 0755);
    mkdir("/dev/block", 0755);
    mknode("/dev/block/mmcblk0p4", S_IFBLK | 0600, 179, 4);
    mknode("/dev/block/mmcblk0p33", S_IFBLK | 0600, 259, 25);

    mkdir("/newroot", 0755);
    int r = mount("/dev/block/mmcblk0p33", "/newroot", "ext4", 0, NULL);
    if (r != 0) {
        stage("S2-MOUNT-FAIL");
        kmsg("w527-initramfs: system mount FAILED\n");
        for (;;) sleep(3600);
    }
    stage("S2-MOUNTED");
    kmsg("w527-initramfs: system mounted\n");

    /* 4. pivot 到 system 分区 */
    if (chdir("/newroot") != 0) {
        stage("S3-CHDIR-FAIL");
        for (;;) sleep(3600);
    }
    if (do_pivot_root(".", ".") != 0) {
        int e = errno;
        char b[32];
        snprintf(b, sizeof(b), "S3-PIVOT-FAIL-%d", e);
        stage(b);
        kmsg("w527-initramfs: pivot_root FAILED, fallback chroot\n");
        if (chroot(".") != 0) {
            stage("S3-CHROOT-FAIL");
            for (;;) sleep(3600);
        }
        chdir("/");
        execl("/init", "/init", NULL);
        stage("S4-EXEC-FAIL");
        for (;;) sleep(3600);
    }
    stage("S3-PIVOT-OK");
    umount2(".", MNT_DETACH);
    chroot(".");
    chdir("/");
    /* 恢复只读根，贴近原厂 */
    mount(NULL, "/", NULL, MS_REMOUNT | MS_RDONLY, NULL);
    kmsg("w527-initramfs: pivot done, exec /init\n");
    execl("/init", "/init", NULL);
    stage("S4-EXEC-FAIL");
    for (;;) sleep(3600);
}
