# Unisoc UWS6152 SPL 解锁 / FDL 研究源码

2026-11 对展讯 UMS312（产品名 UWS6152）boot 级解锁与签名绕过的研究代码（CVE-2022-38691/38692 路线），结论见 `docs/reference/unlock-research.md`。最终没有走这条路线：boot 级 Magisk/Zygisk 不可达，2026-12 起日常 root 改用内核级 ReSukiSU + Vector。

## 文件

| 文件 | 说明 |
| --- | --- |
| `cve38691_main.c`、`cve38691/`（`main.c`、`Makefile`、`sha256.c`、`mincrypt`） | CVE-2022-38691 持久化签名绕过 PoC，含 BTHD boot head 结构（`mMagicNum=0x42544844`、`mPayloadHash` 等）；`cve38691_Makefile`、`cve38691_sha256.c` 为其早期副本 |
| `gen_spl-unlock.c`、`gen_spl-unlock-legacy.c` | 生成去签名检查的 SPL 镜像（legacy 版对应 big resign 流程） |
| `gen_fdl1-dl.c` | 生成 FDL1 下载镜像 |
| `gen_fdl1-dl`、`gen_spl-unlock-legacy` | 上述两个生成器的已编译二进制 |
| `chsize.c` | 镜像尺寸调整工具 |
| `spl_orig.bin` | 原厂 SPL 备份（64KiB） |
| `spl-unlock.bin`、`spl_work.bin`、`spl_work2.bin` | 试验生成的 SPL 镜像 |
| `ums312.cfg` | CVE-2022-38691 patcher 的 ums312 配置（execute `0x5700`、g_n `0x2168`、g_sig `0x2268`） |
| `mincrypt/sha256.c`、`mincrypt/sha256.h` | AOSP mincrypt SHA-256 |
