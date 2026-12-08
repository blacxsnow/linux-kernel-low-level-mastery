---
title: Learning Path
tags: [meta, curriculum]
status: evergreen
---

# 🧗 Learning Path

Two routes through the vault. **12-week sprint** (≈15 h/week) or **24-week deep dive** (≈8 h/week). Both are ordered so that no note depends on something you haven't seen.

> [!tip] Rule of three
> For every module: **1** read the concept note, **2** trace the source tour, **3** finish the lab. If you skip the lab, you have only read *about* the machine.

---

## 🟢 Phase 0 — Setup (2–3 days)

- [ ] Read [[How-to-Use-This-Vault]]
- [ ] Install a Linux VM (Fedora/Ubuntu) + `build-essential`, `git`, `gdb`, `strace`, `perf`
- [ ] Fetch Linux 7.3.8 source
- [ ] Run [[Lab-01-Hello-World-Toolchain]]

---

## 🟦 Phase 1 — Foundations (Weeks 1–2)

| Note | Est. |
|---|---|
| [[Number-Systems-and-Data-Representation]] | 2 h |
| [[Boolean-Logic-and-Digital-Circuits]] | 2 h |
| [[From-Transistor-to-Process]] | 1.5 h |
| [[Algorithms-and-Complexity]] | 2 h |
| [[Data-Structures]] | 3 h |
| [[Discrete-Math-for-Systems]] | 2 h |

**Checkpoint:** you can convert hex↔binary↔decimal, explain two's complement, and reason about O(n log n).

---

## 🟨 Phase 2 — C (Weeks 3–5)

Start at [[C-MOC]] and go in order:

`01 First program → 02 Types → 03 Pointers → 04 Arrays/structs → 05 Unions/bitfields → 06 Stack/calling → 07 Preprocessor → 08 UB → 09 Allocators → 10 POSIX → 11 Concurrency → 12 Modern C`

**Labs:** [[Lab-02-Pointers-and-Memory-Layout]], [[Lab-03-Build-a-Malloc]], [[Lab-05-Fork-and-Exec]], [[Lab-06-Threads-and-Races]]

**Checkpoint:** implement a bump allocator and a free-list malloc; explain UB in strict aliasing.

---

## 🟪 Phase 3 — C++ for systems (Weeks 6–7)

[[Cpp-MOC]]: RAII, value semantics, move, templates, `constexpr`, atomics and the C++ memory model, then [[06-Cpp-in-Kernel-and-Embedded]] to understand *why Linux is C plus Rust, not C++*.

**Checkpoint:** write a `unique_ptr`-like RAII wrapper and a lock-free counter with `std::atomic`.

---

## 🟧 Phase 4 — Architecture (Weeks 8–9)

[[Architecture-MOC]]: CPU internals → x86-64 → calling conventions → caches → MMU → interrupts → assembly.

**Labs:** [[Architecture-Labs]]

**Checkpoint:** disassemble a C function with `objdump -d`, identify the stack frame; sketch a 4-level page table walk.

---

## 🟥 Phase 5 — OS theory (Weeks 10–11)

[[OS-Theory-MOC]]: processes/threads, scheduling, virtual memory, filesystems, IPC, deadlock, security.

**Checkpoint:** explain how a context switch works; design a scheduler; compute page-table sizes.

---

## ⬛ Phase 6 — Linux kernel (Weeks 12–18)

The heart of the vault. Read [[Kernel-MOC]] then, in order:

1. [[01-Kernel-Overview-and-Source-Tree]]
2. [[02-Building-and-Configuring]]
3. [[03-Boot-Sequence]] + [[02-Boot-Path-Walkthrough]]
4. [[04-System-Calls-and-Entry]] + [[03-Syscall-Path-Walkthrough]]
5. [[05-Processes-Fork-Exec-Exit]]
6. [[06-Scheduler]] + [[04-Scheduler-Source-Tour]]
7. [[07-Memory-Management]] + [[05-Memory-Management-Source-Tour]]
8. [[08-VFS-and-File-Objects]] + [[06-VFS-Source-Tour]]
9. [[09-Filesystems-and-Block-Layer]]
10. [[10-Interrupts-and-Timers]]
11. [[11-Locking-RCU-and-Atomics]]
12. [[12-Kernel-Modules]]
13. [[13-Device-Drivers]] + [[08-Driver-Model-Tour]]
14. [[14-Networking-Stack]] + [[07-Networking-Source-Tour]]
15. [[15-IPC-Namespaces-and-Cgroups]]
16. [[16-Security-Subsystems]]
17. [[17-Tracing-Perf-and-eBPF]]
18. [[18-io_uring]]
19. [[19-Rust-for-Linux]]
20. [[20-Kernel-Coding-Style-and-Patch-Process]]

**Labs:** [[Lab-08-Kernel-Module-Hello]], [[Lab-09-Tracing-with-ftrace]], [[Lab-10-eBPF-Observer]], [[Lab-11-Read-the-Kernel-Source]]

---

## 🟫 Phase 7 — Tooling & mastery (Weeks 19–24)

[[Tooling-MOC]]: toolchain, ELF, GDB, objdump, perf, sanitizers, QEMU.

Then specialise:

- **Embedded / drivers** → [[13-Device-Drivers]], [[07-QEMU-and-Virtualization]]
- **Performance** → [[17-Tracing-Perf-and-eBPF]], [[11-Locking-RCU-and-Atomics]]
- **Security** → [[16-Security-Subsystems]], [[08-Security-and-Isolation]]
- **Filesystems** → [[09-Filesystems-and-Block-Layer]], [[05-Filesystems-Theory]]
- **Networking** → [[14-Networking-Stack]]

---

## 🏁 Capstone ideas

1. Write a character device driver with `ioctl`, `mmap`, and a wait queue.
2. Implement a tiny filesystem in FUSE, then read `fs/ext4` and compare.
3. Build an eBPF tool that traces `vfs_read` latency per process.
4. Implement a user-space scheduler simulator and compare with CFS/EEVDF.
5. Write a blog-quality source walkthrough of one syscall end-to-end.

---

## Dependencies at a glance

```mermaid
flowchart TD
    F[Foundations] --> C[C]
    C --> CPP[C++]
    C --> ARCH[Architecture]
    ARCH --> OS[OS Theory]
    C --> OS
    OS --> K[Linux Kernel]
    ARCH --> K
    K --> TOOL[Tooling / perf / eBPF]
    TOOL --> CAP[Capstone]
```

Next: [[Study-Method]]
