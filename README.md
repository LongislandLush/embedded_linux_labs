# Embedded Linux Labs

Hands-on Embedded Linux learning projects and experiments, focusing on cross-compilation, bootloaders, Linux kernel, device drivers, root filesystems, and Buildroot.

## Development Environment

- Lab 01 host: Ubuntu 24.04 LTS (VirtualBox)
- Lab 01 toolchain target: BeagleBone Black (ARM Cortex-A8); executable verified with QEMU user-mode emulation
- Lab 02 runtime platform: Embedfire LubanCat 5 V2, Rockchip RK3588 (AArch64), Linux 6.1.118, Ubuntu 26.04 LTS
- Languages: C, Shell
- Tools: GCC, crosstool-NG, QEMU, Git

## Lab Progress

| Lab | Topic | Status |
|---|---|---|
| 01 | ARM Cross-Compilation Toolchain | Completed |
| 02 | [Device Tree Runtime Inspection](linux-fundamentals/02-device-tree-inspection/README.md) | PASS — 2026-10-26 (5/5 checks) |

## Learning Objectives

Build practical knowledge of Embedded Linux development, from toolchain setup to board bring-up, kernel configuration, and driver development.

## Lab Documentation

- [Lab 01 — ARM Cross-Compilation Toolchain](bootlin/01-cross-toolchain/README.md)
- [Lab 02 — Device Tree Runtime Inspection](linux-fundamentals/02-device-tree-inspection/README.md): inspected `model`, NUL-separated `compatible` strings, and `bootargs`; confirmed the DTB path from the U-Boot log. Resource initialization warnings remain uninvestigated.
