# Lab 02 — Device Tree Runtime Inspection

## Objective

Inspect the Device Tree used by a running ARM64 Linux system and understand the `model`, `compatible`, and `bootargs` properties.

## Environment

- Board: Embedfire LubanCat 5 V2
- SoC: Rockchip RK3588
- Architecture: AArch64
- Linux Kernel: 6.1.118
- OS: Ubuntu 26.04 LTS

## Commands

```bash
uname -m
uname -r

cat /proc/device-tree/model
echo

tr '\0' '\n' < /proc/device-tree/compatible

od -An -tx1 /proc/device-tree/compatible

if [ -r /proc/device-tree/chosen/bootargs ]; then
    tr '\0' '\n' < /proc/device-tree/chosen/bootargs
else
    echo "bootargs property not available"
fi
```

## Results

**Board model**

```text
Embedfire LubanCat-5 V2
```

**Compatible strings**

```text
embedfire,rk3588-lubancat-5-v2
rockchip,rk3588
```

The raw hexadecimal output confirmed that the strings are separated by NUL bytes (`0x00`).

The `/chosen/bootargs` property was present and readable.

## Bootloader Observation

The captured U-Boot log showed the following DTB being loaded:

```text
/dtbs/rockchip/rk3588-lubancat-5-v2.dtb
```

U-Boot subsequently reported using a Flattened Device Tree at address `0x08300000`.

The boot log also contained several resource initialization warnings. These were not investigated in this lab.

## Key Findings

1. `uname -m` identifies the running machine architecture, not the complete board configuration.
2. Device Tree describes board-specific hardware information.
3. `compatible` contains NUL-terminated strings, typically ordered from specific to general.
4. Device Tree properties can be inspected through `/proc/device-tree`.
5. Bootloader logs can help identify the DTB used during Linux startup.

## Verification

| Test | Result |
|---|---|
| Read board model | PASS |
| Read compatible strings | PASS |
| Verify NUL separators | PASS |
| Read bootargs safely | PASS |
| Confirm DTB path in boot log | PASS |

**Status: PASS — 2026-10-26**
