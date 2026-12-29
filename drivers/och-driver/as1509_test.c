#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/ioctl.h>
#include <errno.h>

#define IOCTL_GET_STATUS    0x80046101
#define IOCTL_GET_XYZ       0x40046102
#define IOCTL_SET_INOUT     0x4004611f
#define IOCTL_SET_FRONT_BACK 0x40046120

int main(int argc, char **argv)
{
    int fd;
    int16_t xyz[3];
    int status;
    int i;

    fd = open("/dev/och1970", O_RDWR);
    if (fd < 0) {
        perror("open /dev/och1970");
        return 1;
    }

    if (argc < 2) {
        printf("usage: %s read|status|ref|poll\n", argv[0]);
        close(fd);
        return 1;
    }

    if (!strcmp(argv[1], "read")) {
        if (ioctl(fd, IOCTL_GET_XYZ, xyz) < 0) {
            perror("ioctl GET_XYZ");
            close(fd);
            return 1;
        }
        printf("xyz: %d %d %d\n", xyz[0], xyz[1], xyz[2]);
    } else if (!strcmp(argv[1], "status")) {
        if (ioctl(fd, IOCTL_GET_STATUS, &status) < 0) {
            perror("ioctl GET_STATUS");
            close(fd);
            return 1;
        }
        printf("status: %d\n", status);
    } else if (!strcmp(argv[1], "ref")) {
        /* 用 /mnt/customer/hall_data 的校准值设置参考点 */
        FILE *f = fopen("/mnt/customer/hall_data", "r");
        int16_t v[6];
        int vals[12] = {0};
        char line[128];
        if (!f) {
            perror("open hall_data");
            close(fd);
            return 1;
        }
        while (fgets(line, sizeof(line), f)) {
            char key[64];
            int val;
            if (sscanf(line, "%63[^=]=%d", key, &val) == 2) {
                const char *names[12] = {
                    "3d_hall_in_x", "3d_hall_in_y", "3d_hall_in_z",
                    "3d_hall_out_x", "3d_hall_out_y", "3d_hall_out_z",
                    "3d_hall_front_x", "3d_hall_front_y", "3d_hall_front_z",
                    "3d_hall_back_x", "3d_hall_back_y", "3d_hall_back_z"
                };
                for (i = 0; i < 12; i++) {
                    if (!strcmp(key, names[i]))
                        vals[i] = val;
                }
            }
        }
        fclose(f);
        for (i = 0; i < 6; i++) v[i] = (int16_t)vals[i];
        if (ioctl(fd, IOCTL_SET_INOUT, v) < 0) perror("set inout");
        for (i = 0; i < 6; i++) v[i] = (int16_t)vals[6 + i];
        if (ioctl(fd, IOCTL_SET_FRONT_BACK, v) < 0) perror("set front_back");
        printf("ref set: in(%d,%d,%d) out(%d,%d,%d) front(%d,%d,%d) back(%d,%d,%d)\n",
               vals[0], vals[1], vals[2], vals[3], vals[4], vals[5],
               vals[6], vals[7], vals[8], vals[9], vals[10], vals[11]);
    } else if (!strcmp(argv[1], "poll")) {
        int n = argc > 2 ? atoi(argv[2]) : 20;
        for (i = 0; i < n; i++) {
            if (ioctl(fd, IOCTL_GET_XYZ, xyz) < 0) {
                perror("ioctl GET_XYZ");
                break;
            }
            printf("xyz: %d %d %d\n", xyz[0], xyz[1], xyz[2]);
            fflush(stdout);
            usleep(200000);
        }
    } else {
        printf("unknown command\n");
    }

    close(fd);
    return 0;
}
