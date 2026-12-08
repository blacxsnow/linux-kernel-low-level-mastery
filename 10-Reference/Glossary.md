---
title: Glossary
tags: [reference, glossary]
status: evergreen
---

# 📖 Glossary

> [!abstract] How to use
> Terms are grouped by area. Link to the note that explains each in depth.

---

## General CS

| Term | Meaning |
|---|---|
| **ABI** | Application Binary Interface: calling convention, layout, symbol rules |
| **API** | Source-level interface |
| **Alignment** | Address must be a multiple of a size |
| **Amortised** | Cost averaged over a sequence |
| **Endianness** | Byte order (LE/BE) |
| **Heap** | Dynamic memory region |
| **Stack** | LIFO memory for frames |
| **UB** | Undefined behaviour: no requirements |
| **Two's complement** | Signed integer encoding |
| **Cache line** | 64-byte transfer unit (x86) |
| **NUMA** | Non-uniform memory access |
| **False sharing** | Independent vars on one cache line |
| **TLB** | Translation lookaside buffer |
| **DMA** | Direct memory access by devices |
| **MMIO** | Memory-mapped I/O |
| **IRQ** | Interrupt request |
| **NMI** | Non-maskable interrupt |
| **ISR** | Interrupt service routine |

## C / C++

| Term | Meaning |
|---|---|
| **Pointer** | Address of an object |
| **Dangling** | Pointer to freed/invalid memory |
| **Strict aliasing** | Compiler assumption that types don't alias |
| **Sequence point** | Ordering point in evaluation |
| **Bitfield** | Packed integer field |
| **Flexible array** | `T data[]` at struct end |
| **Container_of** | Recover struct from member pointer |
| **RAII** | Resource acquisition is initialization |
| **Move semantics** | Transfer ownership |
| **Template** | Compile-time generic |
| **`constexpr`** | Compile-time evaluable |
| **`noexcept`** | Guarantees no exception |

## OS / Kernel

| Term | Meaning |
|---|---|
| **Kernel** | Privileged core of the OS |
| **User space** | Unprivileged code |
| **Syscall** | Controlled kernel entry |
| **Process** | Address space + threads |
| **Thread** | Schedulable execution context |
| **Task** | Linux's `task_struct` |
| **Context switch** | Save/restore a task |
| **Scheduler** | Picks the next task |
| **Run queue** | Per-CPU ready list (`rq`) |
| **EEVDF** | Linux fair scheduler (6.6+) |
| **CFS** | Previous fair scheduler |
| **VMA** | Virtual memory area |
| **Page fault** | Access to unmapped/protected page |
| **COW** | Copy-on-write |
| **Demand paging** | Load pages on fault |
| **Overcommit** | Allocate more virtual than physical |
| **OOM killer** | Kills a process under memory pressure |
| **Buddy allocator** | Power-of-two page allocator |
| **SLUB** | Slab allocator |
| **Page cache** | Cached file data |
| **Writeback** | Flush dirty pages |
| **Inode** | File metadata |
| **Dentry** | Name → inode cache entry |
| **Superblock** | Mounted filesystem |
| **VFS** | Virtual File System |
| **Mount namespace** | Filesystem view |
| **Cgroup** | Resource control group |
| **Namespace** | Isolation domain |
| **Seccomp** | Syscall filter |
| **Capability** | Split root privilege |
| **LSM** | Linux Security Module |
| **RCU** | Read-copy-update |
| **Lockdep** | Lock correctness checker |
| **Softirq** | Deferred interrupt work |
| **Workqueue** | Deferred process-context work |
| **NAPI** | Interrupt mitigation for NICs |
| **`sk_buff`** | Network packet |
| **`bio`** | Block I/O request |
| **blk-mq** | Multiqueue block layer |
| **io_uring** | Async I/O ring |
| **eBPF** | Verified kernel bytecode |
| **BTF** | BPF type format |
| **CO-RE** | Compile once, run everywhere |
| **ftrace** | Kernel function tracer |
| **perf** | Performance counters/sampling |
| **KASAN** | Kernel address sanitizer |
| **KCSAN** | Kernel concurrency sanitizer |

## Hardware

| Term | Meaning |
|---|---|
| **ISA** | Instruction set architecture |
| **Pipeline** | Overlapped instruction stages |
| **OoO** | Out-of-order execution |
| **Superscalar** | Multiple instructions/cycle |
| **SMT** | Simultaneous multithreading |
| **SIMD** | Vector instructions |
| **MESI** | Cache coherence protocol |
| **PCID** | Process-context ID for TLB |
| **SMEP/SMAP** | Supervisor access restrictions |
| **KPTI** | Kernel page-table isolation |
| **CET/CFI** | Control-flow integrity |
| **MSR** | Model-specific register |
| **APIC** | Advanced programmable interrupt controller |
| **IOMMU** | DMA remapping unit |
| **FRED** | New x86 event delivery |

Back: [[Home]]
