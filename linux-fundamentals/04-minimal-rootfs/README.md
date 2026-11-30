# Lab 04 — Minimal RootFS and Runtime Dependencies

- **Project:** Embedded Linux Labs
- **Category:** Linux Fundamentals / RootFS / Runtime Dependencies
- **Environment:** Ubuntu 24.04 LTS (VirtualBox VM)
- **Architecture:** x86-64
- **Date:** 2026-11-30
- **Status:** PASS — Host Verification

## 1. Objective

Investigate the relationship between dynamically linked ELF executables and runtime root filesystem dependencies.

This lab demonstrates that a correctly compiled ELF executable can fail to start when its required dynamic loader is missing from the runtime root filesystem.

The primary objectives are to:

- Inspect ELF interpreter and shared-library dependencies.
- Construct a minimal runtime filesystem.
- Reproduce an execution failure caused by a missing dynamic loader.
- Restore the missing runtime dependency without recompiling the executable.
- Verify executable integrity using SHA-256 before and after recovery.
- Understand the distinction between build-time sysroot dependencies and runtime root filesystem requirements.

Unlike Lab 03, this experiment does not modify the ELF interpreter path. Instead, it modifies the runtime filesystem while preserving the original executable.

## 2. Development Environment

| Component | Configuration |
|---|---|
| Operating system | Ubuntu 24.04 LTS |
| Virtualization | VirtualBox |
| Architecture | x86-64 |
| Compiler | GCC |
| ELF inspection tool | GNU readelf |
| Runtime isolation tool | GNU chroot |
| Integrity verification | SHA-256 |
| C library | glibc |
| Language | C |
| Target | Native Linux host |

The experiment was performed entirely inside an Ubuntu VM.

No physical embedded development board, bootloader, or target kernel was modified.

## 3. Project Structure

```text
04-minimal-rootfs/
├── .gitignore
├── README.md
├── init.c
└── init.demo       # Generated executable, not committed
```

The experimental root filesystem is created separately under `/tmp` and is not included in the Git repository.

## 4. Source Code

File: `init.c`

```c
#include <stdio.h>

int main(void)
{
    puts("RootFS runtime OK");
    return 0;
}
```

The program prints a message when its runtime dependencies are successfully resolved.

Although the executable is deployed as `/sbin/init` inside the experimental root filesystem, it is not a real system initialization process or PID 1.

## 5. ELF Compilation and Dependency Inspection

### 5.1 Build

```bash
gcc -Wall -Wextra init.c -o init.demo
```

### 5.2 Inspect ELF Metadata

```bash
file init.demo

readelf -lW init.demo | grep 'Requesting program interpreter'

readelf -dW init.demo | grep NEEDED
```

**Observed ELF properties:**

```text
ELF 64-bit LSB pie executable
Architecture: x86-64
Linking: dynamically linked
Interpreter: /lib64/ld-linux-x86-64.so.2
BuildID: f80b990e9ca2eb0f48f462c7011adc404d31962e
```

**Actual interpreter output:**

```text
[Requesting program interpreter: /lib64/ld-linux-x86-64.so.2]
```

**Actual shared-library dependency output:**

```text
0x0000000000000001 (NEEDED) Shared library: [libc.so.6]
```

The executable requires both a valid ELF interpreter and the C runtime library.

### 5.3 Native Execution

```bash
./init.demo
```

**Actual output:**

```text
RootFS runtime OK
```

**Result: PASS**

The executable runs successfully in the original Ubuntu runtime environment.

## 6. Constructing a Minimal RootFS

### 6.1 Create an Isolated Directory

```bash
ROOTFS=$(mktemp -d /tmp/rootfs-lab04.XXXXXX)

echo "$ROOTFS"

mkdir -p "$ROOTFS/sbin"
```

The actual temporary directory created during verification was:

```text
/tmp/rootfs-lab04.WAv1k5
```

### 6.2 Deploy the Executable

```bash
install -m 755 init.demo "$ROOTFS/sbin/init"
```

### 6.3 Deploy the C Runtime Library

```bash
install -D -m 755 \
    /lib/x86_64-linux-gnu/libc.so.6 \
    "$ROOTFS/lib/x86_64-linux-gnu/libc.so.6"
```

The dynamic loader is deliberately omitted at this stage.

### 6.4 Inspect the Initial RootFS

```bash
find "$ROOTFS" -type f
```

**Actual output:**

```text
/tmp/rootfs-lab04.WAv1k5/sbin/init
/tmp/rootfs-lab04.WAv1k5/lib/x86_64-linux-gnu/libc.so.6
```

Initial filesystem structure:

```text
rootfs-lab04.WAv1k5/
├── sbin/
│   └── init
└── lib/
    └── x86_64-linux-gnu/
        └── libc.so.6
```

The executable and its C runtime library are present, but the required ELF interpreter is missing.

### 6.5 Record Executable Integrity

```bash
sha256sum "$ROOTFS/sbin/init"
```

**Actual SHA-256:**

```text
8fec1822f3c977402958ffffc8e07bafe3cc75df00186ea0067932458e41407c
```

This checksum serves as the baseline for the recovery experiment.

## 7. Test A — Missing Dynamic Loader

### 7.1 Test Procedure

Execute the program using the experimental root filesystem:

```bash
sudo chroot --userspec="$(id -u):$(id -g)" \
    --groups='' "$ROOTFS" /sbin/init

rc=$?
printf 'Exit status: %s\n' "$rc"
```

The `chroot` command changes the root directory used by the executed process.

The `--userspec` and `--groups` options allow the test program to execute with the specified non-root user and group credentials.

### 7.2 Actual Results

```text
chroot: failed to run command ‘/sbin/init’: No such file or directory
Exit status: 127
```

Although `/sbin/init` exists inside the experimental root filesystem, execution fails because the ELF interpreter cannot be located.

The required interpreter path is:

```text
/lib64/ld-linux-x86-64.so.2
```

This path does not exist inside the initial root filesystem.

The observed exit status of 127 is reported by the `chroot` command after the failed execution attempt. It is not a return value from the C program.

**Result: PASS — Expected Failure Reproduced**

## 8. Test B — Runtime Environment Recovery

### 8.1 Restore the Dynamic Loader

```bash
install -D -m 755 \
    /lib64/ld-linux-x86-64.so.2 \
    "$ROOTFS/lib64/ld-linux-x86-64.so.2"
```

The executable is not rebuilt or modified.

The recovered filesystem structure is:

```text
rootfs-lab04.WAv1k5/
├── sbin/
│   └── init
├── lib/
│   └── x86_64-linux-gnu/
│       └── libc.so.6
└── lib64/
    └── ld-linux-x86-64.so.2
```

### 8.2 Repeat the Execution Test

```bash
sudo chroot --userspec="$(id -u):$(id -g)" \
    --groups='' "$ROOTFS" /sbin/init

rc=$?
printf 'Exit status: %s\n' "$rc"

sha256sum "$ROOTFS/sbin/init"
```

### 8.3 Actual Results

```text
RootFS runtime OK
Exit status: 0
8fec1822f3c977402958ffffc8e07bafe3cc75df00186ea0067932458e41407c  /tmp/rootfs-lab04.WAv1k5/sbin/init
```

After restoring the missing dynamic loader, the same executable runs successfully.

**Result: PASS — Runtime Environment Recovered**

## 9. Executable Integrity Verification

| Verification stage | SHA-256 |
|---|---|
| Before recovery | `8fec1822f3c977402958ffffc8e07bafe3cc75df00186ea0067932458e41407c` |
| After recovery | `8fec1822f3c977402958ffffc8e07bafe3cc75df00186ea0067932458e41407c` |

Both SHA-256 values are identical.

This provides evidence that the executable remained unchanged throughout the experiment.

The observed execution failure and subsequent recovery are attributable to the controlled change in runtime filesystem contents rather than a modification to the executable.

**Integrity Verification: PASS**

## 10. Comparison of Runtime Environments

| Component | Before Recovery | After Recovery |
|---|---|---|
| `/sbin/init` | Present | Present |
| `libc.so.6` | Present | Present |
| Dynamic loader | Missing | Present |
| ELF interpreter metadata | Unchanged | Unchanged |
| Executable SHA-256 | Baseline | Identical |
| Program output | None | RootFS runtime OK |
| Exit status | 127 | 0 |
| Execution result | Expected failure | Success |

The only intentional filesystem change between the two execution tests was the addition of the required dynamic loader.

## 11. Technical Explanation

### 11.1 ELF Execution Flow

A dynamically linked ELF executable contains a `PT_INTERP` program header identifying the required interpreter.

The Linux kernel uses this pathname during executable loading.

The interpreter then resolves the shared-library dependencies required by the application.

```text
Application execution request
            |
            v
         execve()
            |
            v
       Linux Kernel
            |
            v
     Read ELF PT_INTERP
            |
            v
     Load Dynamic Loader
            |
            v
    Resolve Shared Libraries
            |
            v
      Program Startup
            |
            v
          main()
```

### 11.2 Missing Interpreter Failure

When the required interpreter is absent from the runtime root filesystem, the kernel cannot complete the executable loading process.

```text
/sbin/init exists
        |
        v
Kernel reads PT_INTERP
        |
        v
Required interpreter missing
        |
        v
Execution fails with ENOENT
        |
        v
chroot reports exit status 127
```

The `ENOENT` explanation is consistent with the observed error message. The system call itself was not directly traced in this experiment.

### 11.3 Runtime Recovery

After the required dynamic loader is deployed, the kernel can load the interpreter and the interpreter can resolve the required shared library.

```text
/sbin/init exists
        |
        v
Dynamic Loader available
        |
        v
libc.so.6 available
        |
        v
Program starts successfully
        |
        v
RootFS runtime OK
```

No source-code modification or recompilation is required.

## 12. Sysroot vs. RootFS

| Component | Primary role |
|---|---|
| Cross-toolchain | Generates executable code for a target architecture |
| Sysroot | Provides target headers and libraries during compilation and linking |
| ELF metadata | Records interpreter and shared-library requirements |
| RootFS | Provides files required by the running target system |
| Dynamic loader | Loads and resolves runtime shared-library dependencies |

A successful build does not guarantee successful runtime execution.

A correctly configured build-time sysroot must be accompanied by a compatible runtime filesystem containing the necessary interpreter and shared libraries.

```text
Build-time Environment
----------------------
Compiler + Headers + Libraries
              |
              v
         ELF Executable
              |
              v
Runtime Environment
-------------------
RootFS + Dynamic Loader + Shared Libraries
              |
              v
       Successful Execution
```

## 13. Relationship to Previous Labs

| Experiment | Primary focus |
|---|---|
| Lab 01 — ELF Dynamic Linking | Shared-library resolution |
| Lab 02 — Device Tree Inspection | Runtime hardware description |
| Lab 03 — ELF Interpreter Failure | Invalid ELF interpreter metadata |
| Lab 04 — Minimal RootFS | Missing runtime filesystem dependencies |

### Lab 03 vs. Lab 04

Lab 03 deliberately modified the ELF interpreter path during linking.

Lab 04 preserved the ELF interpreter path and reproduced the failure by omitting the required loader from the runtime filesystem.

Together, these experiments demonstrate two distinct causes of executable startup failure:

- Incorrect executable metadata.
- Incomplete runtime environment.

Both conditions can produce similar execution errors.

## 14. Relevance to Embedded Linux and BSP Development

During embedded Linux system bring-up, the kernel must locate and mount the root filesystem before starting the initial userspace process.

For a dynamically linked init executable, the root filesystem must provide the required ELF interpreter and compatible runtime libraries.

A missing interpreter can prevent userspace startup even when:

- The kernel has mounted the root filesystem.
- The init executable exists.
- The init executable has execute permission.
- The executable was compiled successfully.

Useful diagnostic commands include:

```bash
file ./application

readelf -lW ./application | grep interpreter

readelf -dW ./application | grep NEEDED

sha256sum ./application
```

These commands help distinguish executable architecture, interpreter requirements, direct shared-library dependencies, and executable integrity.

The experiment reinforces the importance of runtime dependency verification during BSP integration and root filesystem deployment.

## 15. Limitations

The following were not evaluated:

- Actual Linux kernel boot
- Execution as PID 1
- Bootloader integration
- ARM or AArch64 target execution
- Physical development-board verification
- BusyBox-based root filesystem
- Buildroot-generated root filesystem
- Kernel module dependencies
- Missing shared-library failure as a separate test
- Direct system-call tracing using `strace`
- Full filesystem isolation or security testing

The experimental root filesystem contains only the files required for this specific application.

It is not a complete bootable Linux root filesystem.

The `chroot` environment is used to demonstrate pathname resolution and runtime dependencies. It is not a complete virtual machine or security sandbox.

## 16. Verification Summary

| Verification item | Result |
|---|---|
| Native ELF compilation | PASS |
| ELF interpreter inspection | PASS |
| Shared-library dependency inspection | PASS |
| Native executable execution | PASS |
| Minimal RootFS construction | PASS |
| Missing interpreter failure reproduction | PASS |
| Expected failure exit status 127 | PASS |
| Dynamic loader restoration | PASS |
| Successful execution after recovery | PASS |
| Recovery exit status 0 | PASS |
| SHA-256 integrity verification | PASS |

**Final Result: PASS — Host Verification, 2026-11-30**

This experiment successfully demonstrated that a dynamically linked ELF executable can fail due to an incomplete runtime filesystem and recover without recompilation after the missing dynamic loader is restored.

The identical SHA-256 checksums confirm that the executable remained unchanged during the recovery process.

## 17. Future Learning Direction

Potential follow-up experiments include:

- BusyBox-based minimal root filesystem.
- Static versus dynamic linking in minimal runtime environments.
- ARM root filesystem execution using QEMU.
- Kernel and root filesystem boot integration.
- Buildroot-based root filesystem generation.

These topics are outside the current verification scope.

---

**Key Takeaway: Build Success Does Not Guarantee Runtime Success.**
