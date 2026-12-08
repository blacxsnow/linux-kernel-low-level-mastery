---
title: What an OS Does
tags: [os, kernel, fundamentals]
status: evergreen
---

# 🎛️ What an Operating System Does

> [!abstract] The one idea
> An OS **multiplexes** hardware among programs and **abstracts** hardware behind stable interfaces. It does this with privilege, traps, page tables, and schedulers.

---

## 1. The two jobs

### Multiplexing (sharing)
One CPU, many programs. One disk, many files. One network card, many sockets. The OS decides **who gets what, when**.

### Abstraction (hiding)
Programs see files, not disk blocks; processes, not registers; sockets, not packets. The abstraction is enforced by hardware privilege and the syscall boundary.

---

## 2. Privilege and the syscall boundary

| Mode | Can do | Cannot do |
|---|---|---|
| User (ring 3) | run own code, access own memory | execute privileged instructions, touch kernel memory |
| Kernel (ring 0) | everything | — |

The boundary is crossed by:

- **system calls** (intentional, `syscall`)
- **interrupts** (devices, timer)
- **exceptions** (faults)

Each transition saves state, switches stack, validates arguments, and returns.

```
user:   read(fd, buf, n)
          │  syscall instruction
kernel: entry → sys_read → vfs_read → driver
          │  sysret
user:   return value
```

---

## 3. Core abstractions

| Abstraction | Kernel object | Lifetime |
|---|---|---|
| Process | `task_struct` | fork → exit |
| Thread | `task_struct` (shared mm) | clone → exit |
| Address space | `mm_struct` + VMAs | fork/exec → exit |
| File | `struct file` + `inode` | open → close |
| Socket | `struct socket`/`sock` | socket → close |
| Signal | `sigpending` | send → deliver |
| Namespace | `nsproxy` | unshare/clone |
| cgroup | `cgroup` | create → rmdir |

---

## 4. Kernel responsibilities

1. **CPU scheduling** — pick the next task.
2. **Memory management** — page tables, allocation, reclaim, swap.
3. **Process lifecycle** — fork, exec, signals, wait.
4. **File systems** — VFS, inodes, dentries, page cache.
5. **Networking** — sockets, TCP/IP, netfilter, drivers.
6. **Device drivers** — enumerate, probe, DMA, interrupts.
7. **Security** — credentials, capabilities, LSM, namespaces.
8. **Time** — clocks, timers, tickless idle.
9. **IPC** — pipes, sockets, shared memory, futexes.
10. **Diagnostics** — tracing, perf, BPF, procfs/sysfs.

---

## 5. Monolithic vs microkernel

| | Monolithic (Linux) | Microkernel (seL4) |
|---|---|---|
| Services | all in kernel space | user-space servers |
| IPC | function call | message passing |
| Performance | high | IPC overhead |
| Isolation | weaker | stronger |
| Size | ~30M lines | ~10K lines (seL4) |
| Fault isolation | module crash can panic | server crash restartable |

Linux mitigates the monolithic risk with **modules**, **namespaces**, **seccomp**, **LSMs**, and **KASAN** in development.

---

## 6. The boot contract

```
firmware (UEFI/BIOS)
  → bootloader (GRUB/systemd-boot)
    → kernel (decompresses, sets up MMU, initialises subsystems)
      → init (PID 1: systemd/OpenRC)
        → services and login
```

See [[03-Boot-Sequence]] for the exact Linux 7.3.8 path.

---

## 7. System calls as the API

| Category | Examples |
|---|---|
| Process | `fork`, `execve`, `exit`, `wait4`, `clone` |
| Memory | `mmap`, `munmap`, `mprotect`, `brk` |
| Files | `openat`, `read`, `write`, `close`, `stat`, `ioctl` |
| Network | `socket`, `bind`, `listen`, `accept`, `sendto`, `recvfrom` |
| IPC | `pipe`, `shmget`, `semget`, `mq_open`, `futex` |
| Signals | `kill`, `sigaction`, `sigprocmask` |
| Time | `clock_gettime`, `nanosleep`, `timerfd_create` |
| Security | `setuid`, `capset`, `seccomp`, `prctl` |

Linux 7.3 has ~450 syscalls on x86-64. `arch/x86/entry/syscalls/syscall_64.tbl` is the authoritative list.

---

## 8. Why the interface is stable

The syscall ABI is **forever**: old binaries must keep working. This is why:

- Syscalls are only added, rarely changed.
- `struct stat`, `struct sockaddr`, etc. have fixed layouts (with padding reserved).
- New features use new syscalls (`openat2`, `clone3`, `io_uring_setup`).
- The kernel exposes info via `/proc`, `/sys`, `netlink`, not by changing old APIs.

> [!important] This is the social contract
> "We do not break user space." It shapes every kernel design decision.

---

## 9. Exercises

1. List the syscalls made by `ls` with `strace`.
2. Explain why a microkernel needs fast IPC.
3. Draw the transition user → kernel → user for `read`.
4. Name three abstractions that are *not* files and why.
5. Read `Documentation/admin-guide/` and find one stable ABI rule.

---

Next: [[02-Processes-and-Threads]] · Back: [[OS-Theory-MOC]]
