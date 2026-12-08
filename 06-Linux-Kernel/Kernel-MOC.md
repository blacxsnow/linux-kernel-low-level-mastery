---
title: Linux Kernel MOC
aliases: [Kernel Track, Linux Kernel]
tags: [moc, kernel]
status: evergreen
---

# 🐧 Linux Kernel

> [!abstract] Version studied
> **Linux 7.3.8** (stable), released **2026-12-06**, codename **"Baby Opossum Posse"**. Mainline at the time was **7.4-rc6**. All line numbers in this vault refer to the 7.3.8 tarball.

---

## Syllabus

| # | Note | Subsystem |
|---|---|---|
| 01 | [[01-Kernel-Overview-and-Source-Tree]] | map of 1.8 GB |
| 02 | [[02-Building-and-Configuring]] | Kconfig + Kbuild |
| 03 | [[03-Boot-Sequence]] | firmware → init |
| 04 | [[04-System-Calls-and-Entry]] | user ↔ kernel |
| 05 | [[05-Processes-Fork-Exec-Exit]] | `task_struct` lifecycle |
| 06 | [[06-Scheduler]] | EEVDF, RT, DL |
| 07 | [[07-Memory-Management]] | pages, folios, slabs, VMAs |
| 08 | [[08-VFS-and-File-Objects]] | superblock/inode/dentry/file |
| 09 | [[09-Filesystems-and-Block-Layer]] | ext4, btrfs, bio, blk-mq |
| 10 | [[10-Interrupts-and-Timers]] | IRQ, softirq, hrtimer |
| 11 | [[11-Locking-RCU-and-Atomics]] | spinlock → RCU |
| 12 | [[12-Kernel-Modules]] | loadable code |
| 13 | [[13-Device-Drivers]] | device model, probe, char |
| 14 | [[14-Networking-Stack]] | socket → sk_buff → NAPI |
| 15 | [[15-IPC-Namespaces-and-Cgroups]] | isolation + accounting |
| 16 | [[16-Security-Subsystems]] | creds, LSM, seccomp |
| 17 | [[17-Tracing-Perf-and-eBPF]] | observe the kernel |
| 18 | [[18-io_uring]] | async I/O |
| 19 | [[19-Rust-for-Linux]] | 496 `.rs` files |
| 20 | [[20-Kernel-Coding-Style-and-Patch-Process]] | contribute |

Source deep-dives live in [[Source-Analysis-MOC]].

---

## The kernel in numbers (measured from 7.3.8)

| Metric | Value |
|---|---:|
| Extracted size | ~1.8 GB |
| Top-level dirs | 24 |
| `.c` files | 37,384 |
| `.h` files | 27,171 |
| C lines | ~26.8M |
| Header lines | ~11.0M |
| `.rs` files / lines | 496 / ~192K |
| `.S` files / lines | 1,339 / ~372K |
| `Kconfig*` files | 1,945 |
| Makefiles / Kbuild | 3,351 |
| Documentation `.rst` | 4,042 |
| Architectures | 21 |
| Largest subsystem | `drivers/` (1.2 GB; `drivers/gpu/` 617 MB) |

---

## The kernel's job

```mermaid
flowchart TB
    U[User space] -->|syscalls| S[Syscall layer]
    S --> P[Processes & scheduler]
    S --> M[Memory management]
    S --> V[VFS & filesystems]
    S --> N[Networking]
    S --> D[Device drivers]
    P --> H[Hardware]
    M --> H
    V --> B[Block layer]
    B --> H
    N --> H
    D --> H
```

Linux is a **monolithic, modular, preemptible** kernel: all core services share one address space, modules can be loaded at runtime, and most kernel code can be preempted (depending on config).

---

## How to read this track

1. Skim [[01-Kernel-Overview-and-Source-Tree]] for the map.
2. Build the kernel once ([[02-Building-and-Configuring]]) — even if you never change it.
3. Trace boot ([[03-Boot-Sequence]]) and a syscall ([[04-System-Calls-and-Entry]]).
4. Then follow one request through your favourite subsystem:
   - process: [[05-Processes-Fork-Exec-Exit]] → [[06-Scheduler]]
   - memory: [[07-Memory-Management]]
   - file: [[08-VFS-and-File-Objects]] → [[09-Filesystems-and-Block-Layer]]
   - packet: [[14-Networking-Stack]]
5. Read the matching source tour in `09-Source-Analysis/`.
6. Do the labs.

> [!tip] The kernel is a graph, not a list
> Everything connects: the scheduler touches memory, VFS touches block I/O, networking touches interrupts and RCU. Follow the arrows.

---

## Versioning and releases

| Term | Meaning |
|---|---|
| mainline | Linus's tree, e.g. 7.4-rc6 |
| stable | backported fixes, e.g. 7.3.8 |
| longterm | LTS, e.g. 6.18.67 |
| -rc | release candidate |
| merge window | ~2 weeks after a release |
| stable rules | `Documentation/process/stable-kernel-rules.rst` |

Check live: <https://www.kernel.org/releases.json>.

---

Next: [[01-Kernel-Overview-and-Source-Tree]]
