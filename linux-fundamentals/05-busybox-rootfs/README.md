# Lab 05 — BusyBox Minimal RootFS

- **Project:** Embedded Linux Labs
- **Learning Track:** Linux Fundamentals
- **Lab:** 05 — BusyBox Minimal RootFS
- **Verification Date:** 2026-12-07
- **Platform:** Ubuntu VM / VirtualBox
- **Architecture:** x86-64 (amd64)
- **Verification Status:** PASS — 5/5

## 1. Objective

This lab demonstrates how a statically linked BusyBox executable can provide a functional minimal Linux userspace without requiring a separate ELF interpreter or shared libraries inside the root filesystem.

The primary objectives are to:

- Obtain a statically linked BusyBox executable.
- Inspect its ELF format and runtime dependencies.
- Construct a minimal root filesystem.
- Execute a shell and basic Linux commands inside a chroot environment.
- Understand BusyBox multi-call binary behavior.
- Verify the difference between a missing executable path and a missing runtime dependency.

This experiment extends Lab 04, which demonstrated the runtime dependencies of a dynamically linked executable inside a minimal root filesystem.

## 2. Environment

| Component | Configuration |
|---|---|
| Host environment | Ubuntu VM |
| Virtualization | VirtualBox |
| Ubuntu release family | Noble |
| Architecture | amd64 / x86-64 |
| Package | busybox-static |
| Package version | 1:1.36.1-6ubuntu3.1 |
| Package repository | noble-updates/main |
| Package extraction | dpkg-deb |
| ELF inspection | file, readelf |
| Root filesystem isolation | chroot |
| Target hardware | Not used |

The experiment was performed entirely inside the Ubuntu virtual machine.

No physical development board or cross-compilation toolchain was required.

## 3. Technical Background

### 3.1 Dynamic Linking

A dynamically linked ELF executable may require:

- An ELF interpreter specified by the PT_INTERP program header.
- Shared libraries specified by DT_NEEDED entries.
- Compatible runtime library versions.
- Correct runtime filesystem paths.

An executable can exist on the filesystem and still fail to execute if its required ELF interpreter is missing.

This behavior was verified in Lab 04.

### 3.2 Static Linking

A statically linked executable incorporates the required linked library code into the executable itself.

For the BusyBox binary used in this experiment, no separate ELF interpreter or shared library dependency was identified.

This makes it suitable for constructing a minimal userspace environment.

Static linking does not eliminate dependencies on the Linux kernel, CPU architecture, system calls, or application-specific runtime resources.

### 3.3 BusyBox Multi-call Binary

BusyBox combines multiple Unix utilities into a single executable.

Different utilities can be selected through:

1. The name used to invoke the executable.
2. An explicitly specified applet name.

For example:

```bash
/bin/sh
/bin/ls
/bin/busybox echo HELLO
```

The first two paths can be implemented as symbolic links to the same BusyBox executable.

This reduces executable duplication and simplifies root filesystem construction.

## 4. Workspace Preparation

The repository directory was created under:

```text
~/projects/embedded_linux_labs/linux-fundamentals/05-busybox-rootfs
```

A temporary workspace was used for downloaded packages, extracted files, and the generated root filesystem.

```bash
WORKDIR=$(mktemp -d)
ROOTFS="$WORKDIR/rootfs"

mkdir -p "$ROOTFS/bin"

echo "$ROOTFS"
```

Actual root filesystem path:

```text
/tmp/tmp.nQ4AfCMuph/rootfs
```

The temporary workspace prevents generated binaries and downloaded packages from being unintentionally committed to the source repository.

## 5. BusyBox Package Acquisition

### 5.1 Download the Package

```bash
cd "$WORKDIR"

apt download busybox-static
```

Actual output:

```text
Get:1 http://tw.archive.ubuntu.com/ubuntu noble-updates/main amd64 busybox-static amd64 1:1.36.1-6ubuntu3.1 [1,009 kB]
Fetched 1,009 kB in 0s (4,326 kB/s)
```

The package was downloaded without installing it into the host operating system.

### 5.2 Extract the Package

```bash
dpkg-deb -x busybox-static_*.deb extracted

BUSYBOX=$(find extracted -type f -name busybox -print -quit)

echo "$BUSYBOX"
```

Actual output:

```text
extracted/usr/bin/busybox
```

The executable was successfully extracted from the Debian package.

## 6. ELF Inspection

### 6.1 Executable Format

```bash
file "$BUSYBOX"
```

Actual output:

```text
extracted/usr/bin/busybox: ELF 64-bit LSB executable, x86-64, version 1 (GNU/Linux), statically linked, BuildID[sha1]=351ba74c282274bdd56e030c641d226cab5c14b7, for GNU/Linux 3.2.0, stripped
```

Observed properties:

| Property | Result |
|---|---|
| ELF class | ELF64 |
| Byte order | Little-endian |
| Architecture | x86-64 |
| Linking | Statically linked |
| Symbol information | Stripped |
| Build ID | 351ba74c282274bdd56e030c641d226cab5c14b7 |

**Result: PASS**

### 6.2 ELF Interpreter Inspection

```bash
readelf -l "$BUSYBOX" | grep INTERP

echo "grep exit=$?"
```

Actual output:

```text
grep exit=1
```

No INTERP entry was matched in the program header output.

The exit code of 1 belongs to grep and indicates that no matching line was found.

It does not indicate that BusyBox failed to execute.

### 6.3 Shared Library Dependency Inspection

```bash
readelf -d "$BUSYBOX" | grep NEEDED

echo "grep exit=$?"
```

Actual output:

```text
grep exit=1
```

No NEEDED entry was matched in the dynamic section output.

Together with the file command result and subsequent successful chroot execution, these observations support the conclusion that this BusyBox executable does not require a separate dynamic loader or shared libraries for the tested operations.

**Result: PASS**

## 7. Minimal Root Filesystem Construction

### 7.1 Install the BusyBox Executable

```bash
cp "$BUSYBOX" "$ROOTFS/bin/busybox"
```

### 7.2 Create Applet Symbolic Links

```bash
ln -s busybox "$ROOTFS/bin/sh"
ln -s busybox "$ROOTFS/bin/ls"

ls -l "$ROOTFS/bin"
```

Actual output:

```text
total 2076
-rwxr-xr-x 1 leon leon 2124608 12月  7 20:57 busybox
lrwxrwxrwx 1 leon leon       7 12月  7 20:58 ls -> busybox
lrwxrwxrwx 1 leon leon       7 12月  7 20:58 sh -> busybox
```

### 7.3 Resulting Filesystem Layout

```text
rootfs/
└── bin/
    ├── busybox
    ├── ls -> busybox
    └── sh -> busybox
```

The constructed root filesystem contains:

- One physical executable.
- Two relative symbolic links.
- No separately installed ELF interpreter.
- No separately installed shared libraries.

The BusyBox executable size was:

```text
2,124,608 bytes
```

Approximately 2.03 MiB.

The symbolic links reference the same executable rather than storing additional copies of its machine code.

**Result: PASS**

## 8. Test A — Minimal RootFS Execution

### 8.1 Test Objective

Verify that the constructed root filesystem can execute a shell and a basic filesystem command without additional runtime libraries.

### 8.2 Test Procedure

```bash
sudo chroot "$ROOTFS" /bin/sh -c \
'echo ROOTFS_OK; /bin/ls -a /'

echo "chroot exit=$?"
```

### 8.3 Actual Output

```text
ROOTFS_OK
.    ..   bin
chroot exit=0
```

### 8.4 Result Analysis

The successful execution confirms that:

- The kernel can execute the BusyBox binary within the chroot environment.
- The `/bin/sh` symbolic link resolves correctly.
- BusyBox provides functional shell execution.
- The `/bin/ls` symbolic link invokes the corresponding BusyBox applet.
- The root directory is presented relative to the new process root.
- No separate dynamic loader or shared libraries were required for these operations.

The exit code of zero confirms successful completion of the tested command sequence.

**Result: PASS**

## 9. Test B — Missing Applet Path Boundary Test

### 9.1 Test Objective

Determine whether the existence of a BusyBox applet automatically makes a corresponding executable path available inside the root filesystem.

The `/bin/echo` symbolic link was intentionally not created.

### 9.2 Test B1 — Execute the Missing Path

```bash
sudo chroot "$ROOTFS" /bin/echo HELLO

echo "exit=$?"
```

Actual output:

```text
chroot: failed to run command ‘/bin/echo’: No such file or directory
exit=127
```

The requested executable path does not exist inside the constructed root filesystem.

The existence of an echo applet inside BusyBox does not automatically create `/bin/echo`.

**Result: PASS — Expected Failure**

### 9.3 Test B2 — Explicit BusyBox Applet Invocation

```bash
sudo chroot "$ROOTFS" /bin/busybox echo HELLO

echo "exit=$?"
```

Actual output:

```text
HELLO
exit=0
```

BusyBox successfully selected and executed its echo applet.

No additional symbolic link or executable was required.

**Result: PASS — Successful Alternative Invocation**

### 9.4 Boundary Test Summary

| Test | Actual Output | Exit Code | Result |
|---|---|---|---|
| Direct `/bin/echo` execution | No such file or directory | 127 | PASS |
| Explicit BusyBox echo applet | HELLO | 0 | PASS |

The expected failure and successful alternative invocation were both reproduced.

## 10. Comparison with Lab 04

Lab 04 and Lab 05 produced similar error messages through different failure mechanisms.

### 10.1 Lab 04 — Missing ELF Interpreter

```text
/sbin/init
    |
    +-- Executable exists
    |
    +-- Required ELF interpreter is missing
    |
    +-- Execution fails
```

The dynamically linked executable existed inside the root filesystem, but its required interpreter was unavailable.

Installing the correct interpreter allowed the same executable to run successfully.

### 10.2 Lab 05 — Missing Applet Path

```text
/bin/echo
    |
    +-- Executable path does not exist
    |
    +-- BusyBox echo applet exists
    |
    +-- Direct path execution fails
```

Explicit invocation through `/bin/busybox echo` successfully executed the available applet.

### 10.3 Failure Mechanism Comparison

| Property | Lab 04 | Lab 05 |
|---|---|---|
| Requested executable path | Exists | Missing |
| Failure mechanism | Missing ELF interpreter | Missing executable path |
| Error message | No such file or directory | No such file or directory |
| Failure exit code | 127 | 127 |
| Resolution | Install required interpreter | Invoke BusyBox applet directly |
| Successful exit code | 0 | 0 |

The identical error message does not establish an identical root cause.

This distinction is important when investigating executable failures during embedded Linux system bring-up.

## 11. Engineering Findings

### 11.1 RootFS Does Not Require a Full Linux Distribution

A minimal userspace environment can be constructed from a small number of essential files.

For the operations tested in this experiment, one static executable and two symbolic links were sufficient.

However, a functional chroot environment is not necessarily a complete bootable root filesystem.

### 11.2 Executable Availability and Applet Availability Are Different

The presence of a BusyBox applet does not automatically guarantee that a corresponding filesystem path exists.

Applet availability and command-path availability must be evaluated separately.

### 11.3 Symbolic Links Do Not Duplicate Executable Code

The symbolic links `/bin/sh` and `/bin/ls` reference the same BusyBox executable.

This allows multiple command names to share one physical executable.

If the target executable is removed, these symbolic links become dangling links and cannot be used to execute BusyBox.

This behavior was reviewed conceptually but was not tested by deleting the executable.

### 11.4 Static Linking Simplifies Runtime Deployment

The tested static BusyBox executable did not require a separate dynamic loader or shared libraries.

This reduces the number of runtime components that must be deployed into the root filesystem.

The trade-offs of static and dynamic linking depend on application size, library sharing, update requirements, and deployment constraints.

### 11.5 Error Messages Require Context

An execution failure reporting No such file or directory may result from several conditions, including:

- A missing executable.
- A dangling symbolic link.
- A missing ELF interpreter.
- A missing script interpreter.

The correct investigation should examine filesystem paths, symbolic links, ELF headers, and runtime dependencies before determining the root cause.

### 11.6 chroot Is Not a Kernel Boot

The chroot command changes the root directory used by a process and its descendants.

The experiment continues to use the host Linux kernel.

It does not start a new kernel or create an independent operating system instance.

A chroot environment should not be treated as a complete security sandbox.

## 12. Reproduction Procedure

The following command sequence reconstructs the experiment using the current available Ubuntu package.

```bash
WORKDIR=$(mktemp -d)
ROOTFS="$WORKDIR/rootfs"

mkdir -p "$ROOTFS/bin"
cd "$WORKDIR"

apt download busybox-static

dpkg-deb -x busybox-static_*.deb extracted

BUSYBOX=$(find extracted -type f -name busybox -print -quit)

file "$BUSYBOX"

readelf -l "$BUSYBOX" | grep INTERP
echo "INTERP grep exit=$?"

readelf -d "$BUSYBOX" | grep NEEDED
echo "NEEDED grep exit=$?"

cp "$BUSYBOX" "$ROOTFS/bin/busybox"

ln -s busybox "$ROOTFS/bin/sh"
ln -s busybox "$ROOTFS/bin/ls"

ls -l "$ROOTFS/bin"

sudo chroot "$ROOTFS" /bin/sh -c \
'echo ROOTFS_OK; /bin/ls -a /'

echo "chroot exit=$?"

sudo chroot "$ROOTFS" /bin/echo HELLO
echo "missing path exit=$?"

sudo chroot "$ROOTFS" /bin/busybox echo HELLO
echo "applet exit=$?"
```

Expected exit codes:

```text
INTERP grep exit=1
NEEDED grep exit=1
chroot exit=0
missing path exit=127
applet exit=0
```

Package versions, executable sizes, build IDs, and temporary directory names may differ when reproducing the experiment.

The commands should be executed in a shell without automatic termination on the intentionally nonzero grep and missing-path test results.

## 13. Verification Summary

| Verification Item | Actual Evidence | Result |
|---|---|---|
| Static BusyBox acquisition | Package download and ELF inspection | PASS |
| Runtime dependency inspection | No INTERP or NEEDED matches | PASS |
| Minimal RootFS construction | Executable and symbolic links | PASS |
| Shell and ls execution | ROOTFS_OK, exit 0 | PASS |
| Applet boundary test | Exit 127 followed by exit 0 | PASS |

**Final Verification Result: 5/5 PASS**

## 14. Limitations

The following were not evaluated:

- ARM or AArch64 cross-compilation.
- BusyBox compilation from source.
- Custom BusyBox configuration.
- Target-board execution.
- Linux kernel boot.
- Initramfs generation.
- PID 1 behavior.
- BusyBox init configuration.
- Device node creation.
- Mounting procfs, sysfs, or devtmpfs.
- Network configuration.
- Filesystem persistence.
- Boot-time performance.
- Memory consumption.
- Production security isolation.

The downloaded BusyBox executable is an x86-64 binary and cannot be directly executed on an incompatible ARM target.

The experiment verifies selected userspace operations under the host kernel only.

The ELF inspection used filtered readelf output rather than retaining a complete ELF inspection report.

The generated root filesystem and downloaded package were kept in a temporary workspace rather than committed to the repository.

## 15. Relevance to Embedded Linux and BSP Development

This experiment provides a foundation for understanding:

| Lab Concept | BSP / Embedded Linux Application |
|---|---|
| Static executable | Minimal userspace deployment |
| BusyBox applets | Embedded command-line utilities |
| Symbolic links | Root filesystem command layout |
| ELF interpreter inspection | Runtime dependency diagnosis |
| chroot | Host-side userspace validation |
| Missing executable path | RootFS integration troubleshooting |
| Minimal RootFS | Foundation for target system construction |

These concepts are relevant when working with Buildroot, Yocto Project, recovery environments, initramfs images, and embedded Linux system bring-up.

## 16. Learning Progression

| Lab | Topic |
|---|---|
| Lab 01 | ELF Dynamic Linking |
| Lab 02 | Device Tree Inspection |
| Lab 03 | ELF Interpreter Failure |
| Lab 04 | Minimal RootFS |
| Lab 05 | BusyBox Minimal RootFS |

Potential future topics include:

- Init process and PID 1.
- BusyBox init configuration.
- Initramfs construction.
- Target architecture root filesystem deployment.
- Integration with bootloader and kernel boot sequences.

These topics are outside the current lab verification scope.

## 17. Final Status

- Static BusyBox inspection: PASS
- Minimal RootFS construction: PASS
- Shell execution: PASS
- BusyBox applet execution: PASS
- Missing-path boundary test: PASS
- Host-side userspace verification: PASS
- Target-board boot verification: Not performed

**Verification Date: 2026-12-07**

This lab successfully demonstrated that a statically linked BusyBox executable can provide basic Linux userspace functionality inside a minimal root filesystem without a separate dynamic loader or shared libraries for the tested operations.

The experiment also demonstrated the importance of distinguishing missing executable paths from missing runtime dependencies during embedded Linux troubleshooting.

---

**Final Result: PASS — 5/5 Host-side Verification**
