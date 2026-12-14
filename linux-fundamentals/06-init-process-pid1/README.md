# Lab 06 — Init Process and PID Namespace

- **Project:** Embedded Linux Labs
- **Learning Track:** Linux Fundamentals
- **Lab:** 06 — Init Process / PID 1
- **Verification Date:** 2026-12-14
- **Platform:** Ubuntu VM / VirtualBox
- **Architecture:** x86-64 (amd64)
- **Verification Status:** PASS — 5/5 Host-side Verification

## 1. Objective

This lab demonstrates the difference between changing a process root directory and creating a new PID namespace.

The experiment uses the same minimal BusyBox root filesystem and the same shell script under two different execution environments.

The primary objectives are to:

- Reconstruct a minimal BusyBox root filesystem.
- Create a shell script that identifies its own process ID.
- Verify that ordinary chroot execution does not assign PID 1.
- Create a new PID namespace using unshare.
- Verify that the first process in the new PID namespace receives PID 1.
- Use explicit exit codes to distinguish expected test outcomes.
- Understand the relationship between PID namespaces and the Linux init process.
- Distinguish host-side namespace verification from actual Linux kernel boot verification.

This experiment extends Lab 05, which demonstrated static BusyBox execution inside a minimal root filesystem.

## 2. Hardware and Software Environment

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
| Root directory management | chroot |
| PID namespace creation | unshare |
| Script interpreter | BusyBox sh |
| Required privilege | sudo |
| Physical target board | Not used |
| Kernel compilation | Not required |

The experiment was performed entirely inside the existing Ubuntu virtual machine.

Both test cases used the same running Linux kernel.

## 3. Relationship to Previous Labs

The Linux Fundamentals learning track has established the following foundations:

| Lab | Topic | Git Commit |
|---|---|---|
| Lab 01 | ELF Dynamic Linking | 73483b5 |
| Lab 02 | Device Tree Inspection | 1e45834 |
| Lab 03 | ELF Interpreter Failure | 64d2498 |
| Lab 04 | Minimal RootFS | ad1d2bd |
| Lab 05 | BusyBox Minimal RootFS | 2b1de34 |
| Lab 06 | Init Process / PID Namespace | Current lab |

Lab 04 demonstrated that a dynamically linked executable may fail when its required ELF interpreter is missing.

Lab 05 demonstrated that a statically linked BusyBox executable can provide basic userspace functionality without a separate dynamic loader or shared libraries for the tested operations.

Lab 06 extends these concepts from executable and filesystem management to process identity and namespace isolation.

## 4. Technical Background

### 4.1 Linux Init Process

During a conventional Linux boot sequence, the kernel initializes the system and starts the first userspace process.

This process normally receives PID 1 in the initial PID namespace.

Common init implementations include:

- systemd.
- BusyBox init.
- SysV init.
- Custom embedded init programs.

An init process typically performs responsibilities such as:

- Initializing the userspace environment.
- Starting system services.
- Managing child processes.
- Reaping terminated child processes when required.
- Handling shutdown and reboot procedures.

These responsibilities depend on the actual init implementation.

This lab verifies PID 1 identity only. It does not implement or validate a complete init system.

### 4.2 Typical Embedded Linux Boot Sequence

```text
Power On
    |
    v
Boot ROM / SPL
    |
    v
Bootloader (e.g., U-Boot)
    |
    v
Linux Kernel
    |
    v
Initial Userspace Process (PID 1)
    |
    v
System Services and Applications
```

This diagram represents a typical embedded Linux boot sequence.

The current experiment does not execute the bootloader or start a new kernel.

### 4.3 chroot

The chroot operation changes the root directory used for pathname resolution by a process and its descendants.

For example:

```bash
sudo chroot "$ROOTFS" /bin/sh
```

The shell sees the specified root filesystem as its root directory.

However, chroot alone does not create a new PID namespace.

The process continues to have a process ID within its existing PID namespace.

### 4.4 PID Namespace

A PID namespace provides an isolated process-ID numbering environment.

The first process created inside a new PID namespace receives PID 1 within that namespace.

A process may have different PID values when viewed from different levels of the PID namespace hierarchy.

The outer namespace can identify processes within its descendant namespaces using their corresponding outer-namespace PID values.

This lab observes only the PID reported inside the execution environment.

The outer-namespace PID of the namespace-init process was not recorded.

### 4.5 chroot versus PID Namespace

| Property | chroot | PID Namespace |
|---|---|---|
| Changes filesystem root | Yes | No |
| Creates independent PID numbering | No | Yes |
| Automatically starts a new kernel | No | No |
| First process receives PID 1 | Not necessarily | Yes |
| Uses existing host kernel | Yes | Yes |

The two mechanisms control different aspects of the process execution environment.

They can be combined when constructing isolated Linux userspace environments.

## 5. Workspace Preparation

The repository directory was created under:

```text
~/projects/embedded_linux_labs/linux-fundamentals/06-init-process-pid1
```

A temporary workspace was used for downloaded packages, extracted files, and the generated root filesystem.

```bash
WORKDIR=$(mktemp -d)
ROOTFS="$WORKDIR/rootfs"

mkdir -p "$ROOTFS/bin"

cd "$WORKDIR"
```

The actual root filesystem path was:

```text
/tmp/tmp.Lp1MI4mc59/rootfs
```

Using a temporary workspace avoids unintentionally committing generated binaries or downloaded packages to the Git repository.

## 6. BusyBox RootFS Construction

### 6.1 Download the BusyBox Package

```bash
apt download busybox-static
```

Actual output:

```text
Get:1 http://tw.archive.ubuntu.com/ubuntu noble-updates/main amd64 busybox-static amd64 1:1.36.1-6ubuntu3.1 [1,009 kB]
Fetched 1,009 kB in 0s (4,552 kB/s)
```

The package was downloaded without installing it into the host operating system.

The package version matches the version used in Lab 05.

### 6.2 Extract the Package

```bash
dpkg-deb -x busybox-static_*.deb extracted

BUSYBOX=$(find extracted -type f -name busybox -print -quit)
```

The BusyBox executable was located within the extracted package contents.

### 6.3 Install BusyBox into the RootFS

```bash
cp "$BUSYBOX" "$ROOTFS/bin/busybox"

ln -s busybox "$ROOTFS/bin/sh"
```

A relative symbolic link was created so that `/bin/sh` invokes the BusyBox shell applet.

No additional applet links were required for this experiment.

### 6.4 Verify the RootFS Contents

```bash
echo "$ROOTFS"

ls -l "$ROOTFS/bin"
```

Actual output:

```text
/tmp/tmp.Lp1MI4mc59/rootfs

total 2076
-rwxr-xr-x 1 leon leon 2124608 12月 14 22:42 busybox
lrwxrwxrwx 1 leon leon       7 12月 14 22:42 sh -> busybox
```

Observed BusyBox executable size:

```text
2,124,608 bytes
```

Approximately 2.03 MiB.

The root filesystem was constructed successfully.

The executable was obtained from the same busybox-static package version used in Lab 05.

ELF headers and dynamic dependencies were not independently re-inspected during this lab.

**Result: PASS**

## 7. PID Verification Script

### 7.1 Script Implementation

The following shell script was created inside the temporary root filesystem.

File: `pid_check.sh`

```bash
#!/bin/sh

echo "Current PID=$$"

if [ "$$" -eq 1 ]; then
    echo "PID1_OK"
    exit 0
else
    echo "NOT_PID1"
    exit 42
fi
```

### 7.2 Script Creation

The script was originally created using a quoted shell here-document:

```bash
cat > "$ROOTFS/pid_check.sh" <<'EOF'
#!/bin/sh

echo "Current PID=$$"

if [ "$$" -eq 1 ]; then
    echo "PID1_OK"
    exit 0
else
    echo "NOT_PID1"
    exit 42
fi
EOF

chmod +x "$ROOTFS/pid_check.sh"
```

Quoting the here-document delimiter prevents the outer shell from expanding the PID variable while the script is being created.

Consequently, the PID expression is evaluated only when the verification script is executed.

### 7.3 Script Components

| Component | Purpose |
|---|---|
| `#!/bin/sh` | Select the shell interpreter |
| `$$` | Obtain the executing shell's process ID |
| `echo` | Display the observed PID and test result |
| `-eq` | Perform integer equality comparison |
| `exit 0` | Report that the PID 1 condition is satisfied |
| `exit 42` | Report that the PID 1 condition is not satisfied |
| `chmod +x` | Enable direct script execution |

Exit code 42 is a deliberately selected application-specific test result.

It is not a standard Linux error code indicating a missing PID namespace.

### 7.4 Script Verification

```bash
cat "$ROOTFS/pid_check.sh"
```

The displayed script matched the intended implementation.

The script was successfully executed in both subsequent test cases.

**Result: PASS**

## 8. Final Root Filesystem Layout

The constructed root filesystem contains:

```text
rootfs/
├── bin/
│   ├── busybox
│   └── sh -> busybox
└── pid_check.sh
```

The environment includes:

- One BusyBox executable.
- One symbolic link to the BusyBox shell applet.
- One executable verification script.

No separate dynamic loader or shared libraries were installed into this root filesystem.

No procfs, sysfs, or devtmpfs mount was required for the tested operations.

The script obtains its PID directly through the shell's PID variable rather than reading `/proc`.

## 9. Test A — Ordinary chroot Execution

### 9.1 Test Objective

Verify that changing a process root directory does not automatically assign PID 1.

This test serves as the negative control for the experiment.

### 9.2 Test Procedure

```bash
sudo chroot "$ROOTFS" /pid_check.sh

echo "exit=$?"
```

### 9.3 Expected Result

```text
Current PID=<non-1 PID>
NOT_PID1
exit=42
```

The exact PID depends on the host system's process allocation state.

### 9.4 Actual Output

```text
Current PID=5702
NOT_PID1
exit=42
```

### 9.5 Actual Verification Data

| Parameter | Expected | Actual |
|---|---|---|
| Script execution | Successful | Successful |
| PID | Not equal to 1 | 5702 |
| Diagnostic message | NOT_PID1 | NOT_PID1 |
| Exit code | 42 | 42 |

### 9.6 Result Analysis

The script executed successfully within the constructed root filesystem.

The executing shell reported PID 5702 rather than PID 1.

The script returned the expected application-defined exit code of 42.

This result is consistent with chroot changing the filesystem root without creating a new PID namespace.

The nonzero exit code is intentional and represents a successful negative-control test.

**Result: PASS — Expected Negative Test**

## 10. Test B — New PID Namespace Execution

### 10.1 Test Objective

Verify that the same shell script receives PID 1 when executed as the first process in a newly created PID namespace.

### 10.2 Test Procedure

```bash
sudo unshare --pid --fork --kill-child -- \
    chroot "$ROOTFS" /pid_check.sh

echo "exit=$?"
```

### 10.3 Command Parameter Explanation

| Parameter | Purpose |
|---|---|
| `unshare` | Create the requested namespace environment |
| `--pid` | Create a new PID namespace for subsequently created children |
| `--fork` | Fork a child process to execute the specified program |
| `--kill-child` | Request termination of the child if unshare terminates |
| `--` | End unshare option parsing |
| `chroot` | Change the process root directory |
| `/pid_check.sh` | Execute the PID verification script |

The `--fork` option is important because creating a new PID namespace affects subsequently created child processes rather than changing the calling process's own PID namespace membership.

The child process becomes the first process inside the new PID namespace.

The chroot utility then executes the verification script.

### 10.4 Expected Result

```text
Current PID=1
PID1_OK
exit=0
```

### 10.5 Actual Output

```text
Current PID=1
PID1_OK
exit=0
```

### 10.6 Actual Verification Data

| Parameter | Expected | Actual |
|---|---|---|
| Script execution | Successful | Successful |
| Namespace PID | 1 | 1 |
| Diagnostic message | PID1_OK | PID1_OK |
| Exit code | 0 | 0 |

### 10.7 Result Analysis

The shell reported PID 1 inside the newly created PID namespace.

The script successfully satisfied the PID verification condition and returned exit code zero.

The result confirms that the process was assigned PID 1 within its execution namespace.

The experiment continued to use the existing Ubuntu Linux kernel.

No new kernel was booted.

**Result: PASS — PID Namespace Verification**

## 11. Controlled Experiment Comparison

Both test cases used the same:

- BusyBox executable.
- Root filesystem.
- Shell interpreter.
- Verification script.
- Host operating system.
- Running Linux kernel.

The principal experimental change was the process launch method.

### 11.1 Quantitative Comparison

| Parameter | Test A: chroot | Test B: unshare + chroot |
|---|---|---|
| Root filesystem | Same | Same |
| Script | pid_check.sh | pid_check.sh |
| Interpreter | BusyBox sh | BusyBox sh |
| New PID namespace | No | Yes |
| Observed PID | 5702 | 1 |
| Diagnostic message | NOT_PID1 | PID1_OK |
| Exit code | 42 | 0 |
| Verification result | PASS | PASS |

### 11.2 Execution Model

```text
                 Same BusyBox RootFS
                         |
                 Same pid_check.sh
                         |
            +------------+------------+
            |                         |
            v                         v
     Ordinary chroot          unshare + chroot
            |                         |
            v                         v
    Existing PID Namespace     New PID Namespace
            |                         |
            v                         v
        PID 5702                   PID 1
            |                         |
            v                         v
        NOT_PID1                   PID1_OK
        Exit 42                    Exit 0
```

The diagram is reconstructed from the actual terminal results and the intended namespace execution model.

It is not a process-tracing capture.

### 11.3 Experimental Conclusion

Changing the filesystem root alone does not create an independent process-ID numbering environment.

Creating a new PID namespace allows the first process within that namespace to receive PID 1.

The observed results demonstrate that filesystem-root management and process-ID namespace management are separate mechanisms.

## 12. Exit Code-Based Verification

The verification script uses explicit exit codes to provide machine-readable test outcomes.

| Exit Code | Meaning in This Lab |
|---|---|
| 0 | The executing shell reports PID 1 |
| 42 | The executing shell does not report PID 1 |

Both outcomes can represent a passing test when they match the corresponding expected condition.

This distinction is useful when designing automated regression tests.

A negative test should verify that an expected failure condition is reproduced, rather than treating every nonzero exit code as an unexpected defect.

The observed test sequence was:

```text
Test A: exit=42 — PASS

Test B: exit=0  — PASS
```

## 13. Key Engineering Findings

### 13.1 Filesystem Root and Process Identity Are Independent

A process can execute within a different filesystem root without receiving a new PID.

The root filesystem controls pathname resolution.

The PID namespace controls process-ID visibility and numbering.

These mechanisms can be combined but should not be treated as equivalent.

### 13.2 PID 1 Is Namespace-Relative

A process reporting PID 1 is not necessarily the initial userspace process of the entire host system.

It may be the first process inside a nested PID namespace.

The process may have another PID when observed from an outer namespace.

This experiment verified the namespace-local PID but did not capture its outer-namespace PID.

### 13.3 PID 1 Does Not Imply a New Kernel Boot

The new PID namespace was created by the already running Linux kernel.

The BusyBox shell executed using that same kernel.

Therefore, observing PID 1 does not independently establish that another Linux kernel has booted.

### 13.4 A Shell Can Become PID 1

The experiment demonstrates that a BusyBox shell can execute as PID 1 inside a newly created PID namespace.

However, obtaining PID 1 does not automatically make a shell a complete init implementation.

A production init process may need to manage signals, child processes, service startup, and system lifecycle operations.

Those behaviors were not evaluated.

### 13.5 Minimal RootFS Is Sufficient for Selected Process Tests

The tested environment required only BusyBox, a shell symbolic link, and a verification script.

A full Linux distribution was not required.

This demonstrates how a minimal userspace environment can be useful for controlled system experiments.

It does not establish that the constructed filesystem is sufficient for complete target-board boot.

### 13.6 Test Isolation Improves Fault Diagnosis

The experiment retained the same executable, filesystem, and script while changing the process launch mechanism.

This reduced the number of experimental variables and made the observed PID difference easier to interpret.

Controlled comparisons are useful during embedded Linux system bring-up and driver troubleshooting.

### 13.7 Namespace Isolation Is Not Complete Security Isolation

The experiment used chroot and a PID namespace.

Other isolation mechanisms, including mount namespaces, user namespaces, capability restrictions, and resource controls, were not configured or evaluated.

The constructed environment should not be treated as a production security sandbox.

## 14. Conceptual Knowledge Verification

Question:

Does successfully obtaining PID 1 inside a new PID namespace mean that another Linux kernel has been booted?

Correct answer:

No.

The process continues to use the existing host kernel. The new PID namespace provides an independent process-ID numbering environment.

The operator correctly selected this answer during the conceptual verification.

**Result: PASS**

## 15. Reproduction Procedure

The repository includes the `pid_check.sh` verification script.

The following procedure reconstructs the temporary BusyBox root filesystem and executes both test cases.

### 15.1 Prepare the Workspace

Run from the Lab 06 repository directory.

```bash
LABDIR="$PWD"

WORKDIR=$(mktemp -d)
ROOTFS="$WORKDIR/rootfs"

mkdir -p "$ROOTFS/bin"

cd "$WORKDIR"
```

### 15.2 Obtain and Extract BusyBox

```bash
apt download busybox-static

dpkg-deb -x busybox-static_*.deb extracted

BUSYBOX=$(find extracted -type f -name busybox -print -quit)

cp "$BUSYBOX" "$ROOTFS/bin/busybox"

ln -s busybox "$ROOTFS/bin/sh"
```

### 15.3 Install the Verification Script

```bash
install -m 755 \
    "$LABDIR/pid_check.sh" \
    "$ROOTFS/pid_check.sh"
```

The install command copies the script into the temporary root filesystem and assigns executable permissions.

### 15.4 Execute Test A

```bash
sudo chroot "$ROOTFS" /pid_check.sh

echo "exit=$?"
```

Expected output:

```text
Current PID=<non-1 PID>
NOT_PID1
exit=42
```

### 15.5 Execute Test B

```bash
sudo unshare --pid --fork --kill-child -- \
    chroot "$ROOTFS" /pid_check.sh

echo "exit=$?"
```

Expected output:

```text
Current PID=1
PID1_OK
exit=0
```

### 15.6 Reproduction Notes

- The exact temporary directory name may differ.
- The ordinary chroot PID will vary.
- The available BusyBox package version may change.
- The host kernel must support PID namespaces.
- Sufficient privileges are required for the namespace and chroot operations.
- Test A intentionally returns a nonzero exit code.
- Run the commands in a shell that does not automatically terminate on the expected nonzero result.

The reproduction procedure uses the repository copy of the verification script rather than recreating it through a here-document.

This is a documented reproduction variant of the original successful experiment.

## 16. Verification Summary

| Verification Item | Actual Evidence | Result |
|---|---|---|
| BusyBox RootFS construction | Package download and filesystem listing | PASS |
| PID verification script | Script listing and successful execution | PASS |
| Ordinary chroot negative test | PID 5702, NOT_PID1, exit 42 | PASS |
| New PID namespace test | PID 1, PID1_OK, exit 0 | PASS |
| Conceptual understanding | Correct answer to knowledge check | PASS |

**Final Verification Result: 5/5 PASS**

## 17. Limitations

The following were not evaluated:

- Physical ARM target-board execution.
- ARM or AArch64 cross-compilation.
- Bootloader execution.
- Linux kernel compilation.
- Actual kernel boot.
- Initramfs construction.
- BusyBox init configuration.
- Full init-system implementation.
- PID 1 signal-handling behavior.
- Child-process reparenting.
- Zombie-process reaping.
- Process termination behavior after namespace-init exit.
- Outer-namespace PID mapping.
- Process-tree inspection through procfs.
- Mount namespace isolation.
- User namespace isolation.
- Network namespace isolation.
- Capability restrictions.
- Production security isolation.
- Boot-time performance.
- Resource consumption.

The BusyBox package version matched Lab 05, but ELF headers and dynamic dependencies were not independently re-inspected during this experiment.

The experiment verifies process identity inside a host-created PID namespace.

It does not establish that a complete embedded Linux operating system has successfully booted.

## 18. Relevance to Embedded Linux and BSP Development

| Lab Concept | Embedded Linux / BSP Application |
|---|---|
| Minimal RootFS | Userspace deployment |
| BusyBox shell | Minimal system and recovery environments |
| PID 1 | Initial userspace process |
| PID namespace | Process isolation and container fundamentals |
| chroot | Host-side root filesystem validation |
| Shell script interpreter | Runtime execution dependencies |
| Explicit exit codes | Automated verification and regression testing |
| Controlled comparison | System bring-up fault isolation |

Understanding the relationship between the kernel, root filesystem, and initial userspace process is important when investigating embedded Linux boot failures.

For example, a kernel may initialize successfully but fail to execute its intended init program because of an incorrect path, missing interpreter, incompatible executable architecture, or incomplete runtime environment.

The previous labs established several of these runtime dependency concepts.

The current lab adds process identity and namespace behavior to that foundation.

## 19. Future Learning Direction

Potential follow-up experiments include:

1. Initramfs filesystem construction.
2. Kernel execution of an initial userspace program.
3. BusyBox init configuration.
4. PID 1 signal handling.
5. Child-process lifecycle management.
6. ARM target root filesystem deployment.
7. Bootloader, kernel, and root filesystem integration.

These topics are outside the current verification scope.

## 20. References

- Linux unshare manual: https://man7.org/linux/man-pages/man1/unshare.1.html
- Linux PID namespaces manual: https://man7.org/linux/man-pages/man7/pid_namespaces.7.html
- Linux chroot manual: https://man7.org/linux/man-pages/man2/chroot.2.html
- BusyBox project: https://busybox.net/

## 21. Final Status

- BusyBox RootFS construction: PASS
- PID verification script: PASS
- Ordinary chroot execution: PASS
- Negative-control exit code: 42
- Ordinary chroot PID: 5702
- PID namespace execution: PASS
- Namespace-local PID: 1
- Positive-test exit code: 0
- Conceptual understanding: PASS
- Host-side verification: PASS
- Physical target-board boot: Not performed

**Verification Date: 2026-12-14**

This experiment successfully demonstrated that changing a process root directory and creating a new PID namespace are separate Linux mechanisms.

Using the same BusyBox root filesystem and verification script, ordinary chroot execution reported PID 5702, while execution inside a newly created PID namespace reported PID 1.

The observed exit codes matched both expected test conditions.

The results establish a foundation for understanding the Linux initial userspace process and future embedded Linux boot integration experiments.

---

**Final Result: PASS — 5/5 Host-side Verification**
