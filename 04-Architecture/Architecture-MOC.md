---
title: Architecture MOC
aliases: [Architecture Track]
tags: [moc, arch]
status: evergreen
---

# 🏛️ Computer Architecture

> [!abstract] Why this track
> C is a lie about a machine that is itself a lie about transistors. To read the kernel you need the real model: registers, caches, page tables, privilege rings, and interrupts.

---

## Syllabus

| # | Note | Core skill |
|---|---|---|
| 01 | [[01-CPU-Internals]] | pipeline, OoO, speculation, SMT |
| 02 | [[02-x86-64-Registers-and-Instructions]] | registers, ISA, addressing modes |
| 03 | [[03-Calling-Conventions-and-Stack-Frames]] | ABI, prologue/epilogue, disassembly |
| 04 | [[04-Cache-Hierarchy-and-Performance]] | locality, false sharing, prefetch |
| 05 | [[05-Virtual-Memory-and-MMU]] | page tables, TLB, faults, COW |
| 06 | [[06-Interrupts-Exceptions-and-Traps]] | IDT, vectors, privilege transitions |
| 07 | [[07-Assembly-to-C]] | read/write asm, inline asm |
| — | [[Architecture-Labs]] | measure everything |

---

## The machine in one diagram

```mermaid
flowchart TD
    CPU[CPU core] --> L1[L1 I/D cache]
    L1 --> L2[L2 cache]
    L2 --> L3[L3 cache / LLC]
    L3 --> MC[Memory controller]
    MC --> DRAM[DRAM]
    CPU --> MMU[MMU / TLB]
    MMU --> PT[Page tables in DRAM]
    CPU --> IO[PCIe / devices]
    IO --> DMA[DMA engine]
    DMA --> DRAM
```

Key numbers to memorise (order of magnitude):

| Operation | Latency | Cycles @ 3 GHz |
|---|---:|---:|
| Register access | 0 | <1 |
| L1 cache hit | ~1 ns | ~3–4 |
| L2 cache hit | ~4 ns | ~12 |
| L3 cache hit | ~15 ns | ~40 |
| DRAM | ~80–100 ns | ~250 |
| NVMe SSD | ~20–100 µs | — |
| Context switch | ~1–10 µs | — |
| Syscall (with mitigations) | ~0.5–2 µs | — |

> [!tip] The memory wall
> A cache miss costs hundreds of instructions. This is why data layout and locality matter more than instruction count in hot code.

---

## Privilege and modes

| Ring | Use |
|---|---|
| 0 | kernel |
| 1–2 | unused on Linux |
| 3 | user |

Transitions: `syscall`/`sysret`, `int 0x80` (legacy), interrupts, exceptions. The CPU uses the **IDT** (Interrupt Descriptor Table) and **GDT** (Global Descriptor Table). Modern x86 also has **FRED** (Flexible Return and Event Delivery), supported in Linux 7.3.

---

## Checkpoints

- [ ] Name the 16 general-purpose x86-64 registers and their roles
- [ ] Explain a 5-stage pipeline and two hazards
- [ ] Sketch the 4-level x86-64 page-table walk
- [ ] Compute the number of cache lines in a 32 KiB L1
- [ ] Explain the difference between an interrupt, an exception, and a trap
- [ ] Disassemble a C function and identify the stack frame

---

Next: [[01-CPU-Internals]]
