#define _GNU_SOURCE
#include <sys/stat.h>
#include <sys/sysmacros.h>
#include <sys/syscall.h>
#include <fcntl.h>
#include <unistd.h>
#include <string.h>
#include <errno.h>
#include <stdio.h>

/* misc 分区裸日志布局（不挂任何文件系统，避免和 init 的 /cache 挂载冲突）：
 * 槽位 i: 0x10000 + (i%8)*0x10000
 *    +0x0000 头 "DUMP i uptime=..."
 *    +0x0008 内核日志最后 48KB
 *    +0xC000 /proc/1/status
 *    +0xE000 /proc/1/stack + wchan
 * 阶段码仍在 0x80000。
 */

static int mfd = -1;

static void wr(int off, const void *buf, int len) {
    if (mfd < 0 || len <= 0) return;
    pwrite(mfd, buf, len, off);
}

static int readfile(const char *path, char *buf, int cap) {
    int fd = open(path, O_RDONLY);
    if (fd < 0) return 0;
    int n = read(fd, buf, cap - 1);
    close(fd);
    if (n < 0) n = 0;
    buf[n] = 0;
    return n;
}

static void stage(const char *s) {
    char b[32];
    memset(b, 0, sizeof(b));
    snprintf(b, sizeof(b), "%s", s);
    wr(0x80000, b, sizeof(b));
}

static void child(void) {
    static char kbuf[1 << 20];
    static char sbuf[8192];
    char hdr[96];
    for (int i = 0;; i++) {
        sleep(5);
        int slot = i % 8;
        int off = 0x10000 + slot * 0x10000;
        long r = syscall(SYS_syslog, 3, kbuf, sizeof(kbuf) - 1);
        int hl = snprintf(hdr, sizeof(hdr), "DUMP %d uptime=%ld\n", i, (long)syscall(SYS_times, NULL));
        wr(off, hdr, hl);
        if (r > 0) {
            int start = r > 49152 ? (int)r - 49152 : 0;
            wr(off + hl, kbuf + start, (int)r - start);
        }
        int n = readfile("/proc/1/status", sbuf, sizeof(sbuf));
        wr(off + 0xC000, sbuf, n);
        n = readfile("/proc/1/stack", sbuf, sizeof(sbuf));
        wr(off + 0xE000, sbuf, n);
        n = readfile("/proc/1/wchan", sbuf, sizeof(sbuf));
        wr(off + 0xF000, sbuf, n);
    }
}

int main(int argc, char **argv, char **envp) {
    mkdir("/dev", 0755);
    mkdir("/dev/block", 0755);
    mknod("/dev/kmsg", S_IFCHR | 0600, makedev(1, 11));
    mknod("/dev/block/mmcblk0p4", S_IFBLK | 0600, makedev(179, 4));

    mfd = open("/dev/block/mmcblk0p4", O_RDWR | O_CLOEXEC);
    stage("W0-START");

    pid_t p = fork();
    if (p == 0) child();

    /* 关键：原样传递 argv（/sbin/ueventd、/sbin/watchdogd 都是 /init 的符号链接，
     * 真 init 需要 argv[0] 来扮演对应角色） */
    execve("/init.real", argv, envp);
    int e = errno;
    char b[32];
    snprintf(b, sizeof(b), "W1-EXECFAIL-%d", e);
    stage(b);
    for (;;) sleep(3600);
}
