---
title: Linux Kernel & Low-Level Mastery
aliases: [Home, Vault Home, Kernel Vault]
tags: [moc, home]
status: evergreen
created: 2026-12-08
---

# 🐧 Linux Kernel & Low-Level Mastery

> [!abstract] What this vault is
> A complete, source-grounded course that takes you from **computer-science fundamentals → C → C++ → machine architecture → operating-system theory → the Linux kernel → low-level tooling**, with hands-on labs and walkthroughs of **real Linux 7.3.8 source code**.

This vault is designed for Obsidian: every concept is a note, every note links to prerequisites and next steps, and the graph view becomes your mental model of the machine.

---

## 🎯 The target

| Fact | Value |
|---|---|
| Kernel analysed | **Linux 7.3.8** (stable) |
| Released | 2026-12-06 |
| Codename | *Baby Opossum Posse* |
| Mainline at time of writing | 7.4-rc6 |
| Extracted source size | ~1.8 GB |
| C files / lines | 37,384 / ~26.8M |
| Header files / lines | 27,171 / ~11.0M |
| Rust files / lines | 496 / ~192K |
| Architectures | 21 (`arch/*`) |
| Kernel config symbols | 1,945 `Kconfig*` files |
| Documentation | 4,042 reStructuredText files |

> [!info] Source location used for this vault
> The tarball was fetched from `https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.3.8.tar.xz` and extracted to `~/src/linux-7.3.8`.
> Re-create it any time with the commands in [[How-to-Use-This-Vault#Fetch the source]].

---

## 🗺️ Start here

1. **[[How-to-Use-This-Vault]]** — set up Obsidian, understand the conventions.
2. **[[Learning-Path]]** — pick a 12-week or 24-week route.
3. **[[Study-Method]]** — the read → predict → verify → build loop.
4. **[[Progress-Tracker]]** — tick off modules as you go.

---

## 📚 The curriculum (Maps of Content)

| # | Track | MOC | You will learn |
|---|---|---|---|
| 01 | Foundations | [[Foundations-MOC]] | Data representation, logic, algorithms, complexity |
| 02 | C | [[C-MOC]] | Pointers, memory, UB, POSIX, concurrency, modern C |
| 03 | C++ | [[Cpp-MOC]] | RAII, move semantics, templates, atomics, kernel C++ |
| 04 | Architecture | [[Architecture-MOC]] | x86-64, calling conventions, caches, MMU, interrupts |
| 05 | OS Theory | [[OS-Theory-MOC]] | Processes, scheduling, VM, filesystems, deadlock |
| 06 | Linux Kernel | [[Kernel-MOC]] | Boot, syscalls, scheduler, mm, VFS, net, drivers |
| 07 | Tooling | [[Tooling-MOC]] | Compiler, linker, ELF, GDB, perf, QEMU |
| 08 | Labs | [[Labs-MOC]] | Build a malloc, raw syscalls, a kernel module, eBPF |
| 09 | Source Analysis | [[Source-Analysis-MOC]] | Line-by-line tours of Linux 7.3.8 |
| 10 | Reference | [[Glossary]] | Glossaries, syscall table, structs, cheat sheets |

---

## 🧭 The one-paragraph mental model

A computer is a **finite state machine** that executes instructions. C describes that machine with **types, pointers, and memory**; the compiler turns it into **assembly**; the CPU executes it through **registers, caches, and the MMU**. An operating system multiplexes this machine among processes using **privilege levels, traps, page tables, and schedulers**. Linux is one such OS: a monolithic kernel whose **system-call boundary** is the contract between user space and kernel space. Everything in this vault elaborates one arrow in that chain.

```mermaid
flowchart LR
    A[Transistors & Logic] --> B[Machine Code / ISA]
    B --> C[C & C++]
    C --> D[Compiler & Linker]
    D --> E[ELF & Loader]
    E --> F[CPU + MMU + Devices]
    F --> G[Operating System]
    G --> H[Linux Kernel 7.3.8]
    H --> I[Drivers, FS, Net, eBPF]
```

---

## ⚡ Quick starts

- **Never written C?** → [[01-Your-First-C-Program]]
- **Know C, want the kernel?** → [[01-Kernel-Overview-and-Source-Tree]]
- **Want to read code today?** → [[03-Syscall-Path-Walkthrough]]
- **Want to build something?** → [[Lab-03-Build-a-Malloc]] or [[Lab-08-Kernel-Module-Hello]]
- **Interview prep?** → [[Interview-Questions]]

---

> [!tip] The golden rule
> **Never read a subsystem without tracing one concrete request through it.** A syscall, a page fault, a packet, or a disk read. This vault is built around traces, not summaries.
