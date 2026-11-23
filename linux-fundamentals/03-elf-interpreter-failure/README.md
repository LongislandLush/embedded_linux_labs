# Lab 03 — ELF Interpreter Failure

**Project:** Embedded Linux Labs  
**Category:** Linux Fundamentals / ELF / Dynamic Linking  
**Environment:** Ubuntu 24.04 LTS (VirtualBox VM)  
**Architecture:** x86-64  
**Date:** 2026-11-23  
**Status:** PASS — Host Verification

## 1. Objective

Investigate why a dynamically linked ELF executable can fail to start even when the executable file exists and has execute permission.

This lab demonstrates how the Linux kernel uses the ELF `PT_INTERP` program header to locate the dynamic linker/loader, and how an invalid interpreter path prevents program execution.

The experiment compares two executables built from the same C source:

- `hello.ok` — uses the system's valid dynamic loader.
- `hello.bad` — deliberately specifies a nonexistent dynamic loader.

## 2. Development Environment

| Component | Configuration |
|---|---|
| Operating system | Ubuntu 24.04 LTS |
| Virtualization | VirtualBox |
| Architecture | x86-64 |
| Compiler | GCC 13.3.0 |
| Binutils | GNU Binutils 2.42 |
| Shell | Bash |
| Language | C |
| Target | Native Linux host (Ubuntu VM) |

This experiment was performed entirely in the Ubuntu VM. It does not constitute ARM target-board verification.

## 3. Project Structure

```text
03-elf-interpreter-failure/
├── hello.c
├── README.md
├── hello.ok       # Generated, not committed
└── hello.bad      # Generated, not committed
```

Both ELF executables are generated from the same source file.

## 4. Source Code

File: `hello.c`

```c
#include <stdio.h>

int main(void)
{
    puts("ELF loader OK");
    return 0;
}
```

The program prints a message and returns successfully if the executable is loaded and started.

## 5. Test A — Valid ELF Interpreter

### 5.1 Build

```bash
gcc -Wall -Wextra hello.c -o hello.ok
```

### 5.2 Inspect ELF Metadata

```bash
file hello.ok

readelf -lW hello.ok | grep 'Requesting program interpreter'
```

**Actual output:**

```text
hello.ok: ELF 64-bit LSB pie executable, x86-64,
dynamically linked,
interpreter /lib64/ld-linux-x86-64.so.2,
not stripped

[Requesting program interpreter: /lib64/ld-linux-x86-64.so.2]
```

The executable uses the system's valid ELF interpreter.

### 5.3 Execute

```bash
./hello.ok
```

**Actual output:**

```text
ELF loader OK
```

**Result: PASS**

The program started successfully using the valid dynamic loader.

## 6. Test B — Missing ELF Interpreter

### 6.1 Build with an Invalid Interpreter

```bash
gcc -Wall -Wextra hello.c \
  -Wl,--dynamic-linker=/__missing__/ld-linux.so \
  -o hello.bad
```

The `-Wl,` option passes the `--dynamic-linker` argument to the linker.

The specified interpreter path is deliberately invalid.

### 6.2 Verify Executable File

```bash
ls -l hello.bad
```

**Actual output:**

```text
-rwxrwxr-x 1 leon leon 15960 ... hello.bad
```

The file exists and has execute permission.

### 6.3 Inspect the Interpreter

```bash
readelf -lW hello.bad | grep 'Requesting program interpreter'
```

**Actual output:**

```text
[Requesting program interpreter: /__missing__/ld-linux.so]
```

The ELF executable requests a dynamic loader that does not exist in the VM.

### 6.4 Execute and Check Exit Status

```bash
./hello.bad
rc=$?
printf 'Exit status: %s\n' "$rc"
```

**Actual output:**

```text
bash: ./hello.bad: cannot execute: required file not found
Exit status: 127
```

**Result: PASS — Expected Failure Reproduced**

Although `hello.bad` exists and is executable, the Linux kernel cannot load the interpreter specified by `PT_INTERP`.

The program's `main()` function is never reached.

The exit status of 127 is reported by Bash after the execution attempt fails. It is not an exit code returned by the C program.

## 7. Comparison of Results

| Item | `hello.ok` | `hello.bad` |
|---|---|---|
| ELF exists | Yes | Yes |
| Execute permission | Yes | Yes |
| Architecture | x86-64 | x86-64 |
| Dynamic linking | Yes | Yes |
| Interpreter | Valid system loader | Nonexistent loader |
| Program starts | Yes | No |
| Expected message | Printed | Not printed |
| Test result | PASS | PASS (expected failure) |

Both files were built from the same `hello.c` source.

The observed difference is consistent with their different ELF interpreter paths.

## 8. Technical Explanation

### 8.1 ELF Program Headers

The ELF `PT_INTERP` program header identifies the pathname of the interpreter required to start a dynamically linked executable.

The kernel reads this information during `execve()` processing.

### 8.2 Missing Interpreter and ENOENT

When the interpreter pathname cannot be resolved, the execution attempt can fail with `ENOENT`.

This may produce a confusing shell error indicating that a required file was not found, even though the requested ELF executable itself exists.

### 8.3 Missing Loader vs. Missing Shared Library

These failures occur at different stages.

**Case A — Missing Dynamic Loader**

```text
Shell
  |
  v
execve()
  |
  v
Linux Kernel
  |
  +-- Read ELF PT_INTERP
  |
  +-- Interpreter missing
  |
  v
Execution fails before program startup
```

**Case B — Missing Shared Library**

```text
Shell
  |
  v
execve()
  |
  v
Linux Kernel
  |
  +-- Load ELF interpreter
  |
  v
Dynamic Loader
  |
  +-- Resolve shared libraries
  |
  +-- Required library missing
  |
  v
Dynamic loading fails
```

The earlier `01-elf-dynamic-linking` lab investigated shared library resolution.

This experiment focuses specifically on failure to load the ELF interpreter.

## 9. Relevance to Embedded Linux

Cross-compilation produces executables for a target architecture, but successful compilation does not guarantee successful execution on the target system.

For dynamically linked executables, the target root filesystem must provide the required ELF interpreter and compatible shared libraries.

The sysroot used during cross-compilation helps supply target headers and libraries, but it does not automatically guarantee that the deployed root filesystem contains all required runtime components.

When investigating an executable that exists but fails to start, useful checks include:

```bash
file ./application

readelf -lW ./application | grep 'Requesting program interpreter'

readelf -dW ./application | grep NEEDED
```

These commands help identify architecture, interpreter, and direct shared-library dependencies.

## 10. Limitations

The following were not tested:

- ARM or AArch64 target execution
- Custom root filesystem deployment
- Buildroot-generated root filesystem
- QEMU execution in this specific lab
- Missing shared-library behavior in this specific lab
- Static linking comparison in this specific lab
- Direct tracing of the `execve()` system call

The observed behavior was verified on an x86-64 Ubuntu VM.

## 11. Verification Summary

| Verification Item | Result |
|---|---|
| Valid ELF compilation | PASS |
| Valid interpreter inspection | PASS |
| Valid ELF execution | PASS |
| Invalid interpreter compilation | PASS |
| Executable existence and permissions | PASS |
| Invalid interpreter inspection | PASS |
| Expected execution failure | PASS |
| Bash exit status 127 | PASS |

**Final Result: PASS — 2026-11-23**

This lab demonstrates that the existence and execute permission of an ELF file are not sufficient to guarantee successful program startup. A dynamically linked executable also depends on a valid ELF interpreter path.

The results reinforce the distinction between build-time dependencies, ELF metadata, and runtime root filesystem requirements.
