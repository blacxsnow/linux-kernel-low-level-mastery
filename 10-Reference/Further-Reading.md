---
title: Further Reading
tags: [reference, books, papers, links]
status: evergreen
---

# 📚 Further Reading

> [!abstract] Curated
> Books, papers, and primary sources worth your time. Kernel-specific facts should always be checked against the version you're studying.

---

## Books — C & systems

| Book | Why |
|---|---|
| *The C Programming Language* — Kernighan & Ritchie | the canonical C |
| *Modern C* — Jens Gustedt | modern, free PDF |
| *Expert C Programming* — van der Linden | deep C folklore |
| *C Programming: A Modern Approach* — King | thorough exercises |
| *Effective C* — Robert Seacord | modern best practices |
| *The C++ Programming Language* — Stroustrup | reference |
| *Effective Modern C++* — Meyers | move, smart pointers |
| *C++ Concurrency in Action* — Williams | memory model, atomics |

## Books — architecture

| Book | Why |
|---|---|
| *Computer Systems: A Programmer's Perspective* (CS:APP) | the best bridge from C to hardware |
| *Computer Architecture: A Quantitative Approach* — Hennessy & Patterson | depth |
| *Digital Design and Computer Architecture* — Harris & Harris | gates → CPU |
| *What Every Programmer Should Know About Memory* — Drepper | caches, NUMA |

## Books — OS & kernel

| Book | Why |
|---|---|
| *Operating Systems: Three Easy Pieces* (OSTEP) | free, excellent |
| *Linux Kernel Development* — Love | overview (older but good) |
| *Linux Kernel Programming* — Kaiwan Billimoria | practical |
| *Understanding the Linux Kernel* — Bovet & Cesati | classic (older) |
| *Linux Device Drivers* (LDD3) | drivers (older API) |
| *Linux Kernel Networking* — Rosen | networking |
| *Professional Linux Kernel Architecture* — Mauerer | broad |
| *The Linux Programming Interface* — Kerrisk | POSIX API bible |

## Primary sources

| Source | Link |
|---|---|
| Kernel docs | <https://docs.kernel.org> |
| Kernel releases | <https://www.kernel.org> |
| lore (mailing lists) | <https://lore.kernel.org> |
| LWN | <https://lwn.net> |
| Bootlin Elixir | <https://elixir.bootlin.com/linux/latest/source> |
| Kernel Newbies | <https://kernelnewbies.org> |
| Rust for Linux | <https://rust-for-linux.com> |
| eBPF docs | <https://docs.ebpf.io> |
| perf wiki | <https://perf.wiki.kernel.org> |

## Key Documentation files

```
Documentation/process/coding-style.rst
Documentation/process/submitting-patches.rst
Documentation/process/stable-kernel-rules.rst
Documentation/core-api/
Documentation/mm/
Documentation/filesystems/
Documentation/networking/
Documentation/driver-api/
Documentation/locking/locktypes.rst
Documentation/RCU/
Documentation/memory-barriers.txt
Documentation/atomic_t.txt
Documentation/scheduler/
Documentation/bpf/
Documentation/rust/
Documentation/admin-guide/
Documentation/arch/x86/x86_64/mm.rst
```

## Papers

| Paper | Topic |
|---|---|
| *The UNIX Time-Sharing System* — Ritchie & Thompson | Unix design |
| *The Design and Implementation of the 4.4BSD OS* | OS internals |
| *Lottery Scheduling* — Waldspurger & Weihl | proportional share |
| *The Linux Scheduler: a Decade of Wasted Cores* | scheduler bugs |
| *EEVDF Scheduling* — Stoica & Abdel-Wahab | fair scheduling |
| *RCU: Read-Copy Update* — McKenney | RCU |
| *io_uring* — Axboe | async I/O |
| *Spectre Attacks* — Kocher et al. | speculation |
| *Meltdown* — Lipp et al. | KPTI |
| *BPF: The Definitive Guide* (book) | eBPF |

## Courses & videos

- MIT 6.828 / 6.S081 — Operating Systems Engineering
- MIT 6.004 — Computation Structures
- CS:APP labs (bomb, malloc, shell)
- Linux Foundation LFD103 / LFD420
- Bootlin kernel and driver training (free materials)
- `linux-kernel-labs` (French universities, free)

## Practice

| Site | What |
|---|---|
| <https://leetcode.com> | algorithms |
| <https://pwn.college> | systems/security |
| <https://sadservers.com> | debugging |
| <https://exercism.org> | C/C++ |
| <https://kernelnewbies.org/FirstKernelPatch> | first patch |
| <https://syzkaller.appspot.com> | kernel fuzzing |

---

Back: [[Reference-MOC]] · [[Home]]
