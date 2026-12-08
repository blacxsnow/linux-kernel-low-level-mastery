---
title: OS Theory MOC
aliases: [Operating Systems]
tags: [moc, os]
status: evergreen
---

# 🖧 Operating Systems Theory

> [!abstract] Why theory before the kernel
> Linux is one implementation of ideas that predate it: processes, virtual memory, scheduling, filesystems, IPC. Learn the ideas and the source becomes a set of choices, not a pile of code.

---

## Syllabus

| # | Note | Core question |
|---|---|---|
| 01 | [[01-What-an-OS-Does]] | what is the kernel's job? |
| 02 | [[02-Processes-and-Threads]] | what is a process, really? |
| 03 | [[03-Scheduling-Theory]] | who runs next, and why? |
| 04 | [[04-Memory-Management-Theory]] | how do we virtualise memory? |
| 05 | [[05-Filesystems-Theory]] | how do we persist data? |
| 06 | [[06-IPC-and-Synchronization]] | how do processes talk? |
| 07 | [[07-Deadlock-and-Concurrency]] | how do we avoid disaster? |
| 08 | [[08-Security-and-Isolation]] | how do we contain damage? |

---

## The OS in one picture

```mermaid
flowchart TD
    A[Applications] -->|syscalls| B[Kernel]
    B --> C[Process management]
    B --> D[Memory management]
    B --> E[File systems]
    B --> F[Networking]
    B --> G[Device drivers]
    C --> H[Hardware: CPU, MMU, devices]
    D --> H
    E --> H
    F --> H
    G --> H
```

The kernel is a **resource multiplexer** and **abstractor**. It turns one machine into many isolated virtual machines (processes), each with its own CPU, memory, and files.

---

## Kernel design space

| Design | Example | Pros | Cons |
|---|---|---|---|
| Monolithic | Linux | performance, shared caches | large, less isolation |
| Microkernel | seL4, QNX | isolation, modularity | IPC overhead |
| Hybrid | Windows NT, XNU | compromise | complexity |
| Unikernel | MirageOS | tiny, fast | single-purpose |
| Exokernel | — | minimal abstraction | application complexity |

Linux is **monolithic but modular**: loadable modules, but all kernel code shares an address space and privilege level.

---

## Checkpoints

- [ ] Define process, thread, address space, file descriptor
- [ ] Explain the difference between a trap and an interrupt
- [ ] Compare FCFS, RR, and CFS
- [ ] Compute page-table size for a 48-bit address space
- [ ] Explain journaling vs COW filesystems
- [ ] State the four Coffman conditions

---

Next: [[01-What-an-OS-Does]]
