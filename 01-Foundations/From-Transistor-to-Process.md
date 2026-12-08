---
title: From Transistor to Process
tags: [cs, foundations, overview]
status: evergreen
---

# 🧬 From Transistor to Process

> [!abstract] The whole stack in one page
> This note is the map. Every other note zooms into one box. Read it first, then again after the kernel track — it will feel different.

---

## The layers

```mermaid
flowchart TD
    T[Transistors] --> G[Logic gates]
    G --> R[Registers / ALU / FSMs]
    R --> C[CPU core + caches]
    C --> S[SMP SoC + DRAM + devices]
    S --> F[Firmware / bootloader]
    F --> K[Kernel]
    K --> L[libc / runtime]
    L --> A[Application]
    K --> D[Device drivers]
    D --> H[Hardware]
```

| Layer | Abstraction | Implemented by | You'll study |
|---|---|---|---|
| Physics | charge, voltage | silicon | [[Boolean-Logic-and-Digital-Circuits]] |
| Gates | Boolean function | CMOS | same |
| Microarchitecture | instructions, registers | CPU | [[01-CPU-Internals]] |
| ISA | machine code | CPU + compiler | [[02-x86-64-Registers-and-Instructions]] |
| Memory | virtual addresses | MMU + kernel | [[05-Virtual-Memory-and-MMU]] |
| OS | processes, files, sockets | kernel | [[01-What-an-OS-Does]] |
| Runtime | `malloc`, threads | libc | [[09-Dynamic-Memory-and-Allocators]] |
| Application | your program | you | all labs |

---

## The life of one instruction

```c
int x = a + b;
```

1. **Compiler** chooses registers, emits `add`.
2. **Assembler** encodes it, e.g. `48 01 d8` (`add %rbx,%rax`).
3. **Linker** places it in an ELF section.
4. **Loader** maps the ELF into a process's address space.
5. **CPU** fetches the bytes, decodes, reads registers, adds, writes back.
6. **MMU** translates every load/store through page tables.
7. **Kernel** handles faults, scheduling, and syscalls around it.

---

## The life of a process

```mermaid
sequenceDiagram
    participant Shell
    participant Kernel
    participant CPU
    Shell->>Kernel: fork()
    Kernel-->>Shell: child pid
    Shell->>Kernel: execve("/bin/ls")
    Kernel->>Kernel: load ELF, map segments
    Kernel->>CPU: set RIP to entry point
    CPU->>Kernel: page fault (first instruction)
    Kernel->>CPU: map page, resume
    CPU->>CPU: execute
    CPU->>Kernel: syscall write()
    Kernel->>Kernel: VFS → file → driver
    CPU->>Kernel: exit_group()
    Kernel->>Shell: SIGCHLD / wait()
```

Each arrow is a note in this vault: [[05-Processes-Fork-Exec-Exit]], [[03-Boot-Sequence]], [[04-System-Calls-and-Entry]], [[07-Memory-Management]], [[08-VFS-and-File-Objects]].

---

## The three walls

| Wall | Limit | Response |
|---|---|---|
| **Power** | $P \propto CV^2f$; can't keep raising clock | multicore, dark silicon, accelerators |
| **Memory** | DRAM latency ~100 ns vs ~0.3 ns cycle | caches, prefetch, NUMA awareness |
| **ILP** | can't extract unlimited parallelism | out-of-order, speculation, SMT |

These walls explain why the kernel cares so much about **locality** ([[04-Cache-Hierarchy-and-Performance]]), **per-CPU data**, and **lock contention** ([[11-Locking-RCU-and-Atomics]]).

---

## What "systems programming" means

You are a systems programmer when you must reason about:

- **Representation** — bytes, layout, alignment, endianness
- **Lifetime** — who owns this memory, when is it freed
- **Concurrency** — which threads touch this, under which lock
- **Boundaries** — user/kernel, process/process, machine/network
- **Failure** — partial writes, EINTR, OOM, faults
- **Cost** — cache misses, syscalls, copies, context switches

C gives you all of these with almost no safety net. That is the point, and the danger.

---

## Reading order recommendation

1. This note.
2. [[Number-Systems-and-Data-Representation]] → [[03-Pointers-and-Memory]]
3. [[01-CPU-Internals]] → [[03-Calling-Conventions-and-Stack-Frames]]
4. [[01-What-an-OS-Does]] → [[01-Kernel-Overview-and-Source-Tree]]
5. Pick a trace: [[03-Syscall-Path-Walkthrough]]

---

Back: [[Foundations-MOC]] · Next: [[Algorithms-and-Complexity]]
