---
title: CPU Internals
tags: [arch, cpu, pipeline]
status: evergreen
---

# 🧠 CPU Internals

> [!abstract] The one idea
> A CPU overlaps instructions to hide latency: **pipeline** (stages), **superscalar** (width), **out-of-order** (window), and **speculation** (predict the future). All of it is invisible until you measure, and some of it is visible to attackers (Spectre).

---

## 1. The instruction cycle

```
fetch → decode → execute → memory → writeback
```

A classic 5-stage RISC pipeline processes one instruction per stage; ideally one retires per cycle.

### Hazards

| Hazard | Cause | Fix |
|---|---|---|
| Structural | two instructions need same unit | duplicate hardware, stall |
| Data | later instruction needs earlier result | forwarding, stall |
| Control | branch target unknown | predict, speculate, flush |

---

## 2. Superscalar and out-of-order

- **Superscalar:** fetch/decode/execute multiple instructions per cycle (width 4–8 on modern cores).
- **Out-of-order (OoO):** execute instructions as soon as operands are ready, within a **reorder buffer**; retire in program order to preserve semantics.
- **Register renaming:** removes false dependencies (WAR/WAW), enabling more parallelism.
- **Reservation stations / scheduler:** pick ready uops.
- **Load/store queues:** allow memory ops to overlap while preserving ordering rules.

```mermaid
flowchart LR
    F[Fetch] --> D[Decode]
    D --> R[Register rename]
    R --> S[Scheduler]
    S --> E1[ALU]
    S --> E2[LSU]
    S --> E3[FPU]
    E1 --> RB[Reorder buffer]
    E2 --> RB
    E3 --> RB
    RB --> C[Commit]
```

---

## 3. Branch prediction

Branches are ~15–20% of instructions. A misprediction flushes the pipeline (~15–20 cycles).

| Predictor | Idea |
|---|---|
| Bimodal | 2-bit counter per branch |
| Global history | pattern of recent branches |
| TAGE | multiple history lengths, tagged |
| Return stack | predicts function returns |
| Indirect | predicts targets of virtual calls |

> [!warning] Spectre
> Speculative execution can leak data through caches even when the branch is wrong. Mitigations (retpoline, IBRS, eIBRS, BHI, RSB stuffing) cost performance. This is why syscalls got slower after 2018.

---

## 4. SMT (hyper-threading)

Two logical threads share one physical core's execution units. Gains ~20–30% on mixed workloads; can hurt when both threads compete for cache. Linux exposes `siblings` in `/sys/devices/system/cpu/cpu*/topology/`.

```bash
lscpu | grep -E 'Thread|Core|Socket'
```

Scheduler implications: [[06-Scheduler]] (SMT awareness, `SD_SHARE_CPUCAPACITY`).

---

## 5. SIMD

| ISA | Width | Example |
|---|---|---|
| SSE | 128-bit | `_mm_add_ps` |
| AVX2 | 256-bit | `_mm256_add_epi32` |
| AVX-512 | 512-bit | `_mm512_add_ps` |
| NEON (ARM) | 128-bit | `vaddq_f32` |

Compiler auto-vectorisation (`-O3 -march=native`) turns loops into SIMD when possible. Alignment and aliasing (`restrict`) help. The kernel has hand-written SIMD for crypto, RAID, and networking (`lib/raid6`, `arch/x86/crypto`).

> [!warning] AVX-512 and frequency
> Wide SIMD can reduce clock speed and requires `vzeroupper` discipline. The kernel saves/restores FPU/SIMD state lazily (`fpu` code).

---

## 6. Multicore and coherence

- Each core has private L1/L2; L3 is shared.
- **MESI** (Modified, Exclusive, Shared, Invalid) keeps caches coherent.
- A write to a shared line invalidates other copies → **cache ping-pong**.
- **False sharing:** two variables on one line written by different cores.

```c
struct shared {
    _Alignas(64) atomic_long a;
    _Alignas(64) atomic_long b;
};
```

Atomic operations use cache-line locking (`lock` prefix) and are far more expensive under contention.

---

## 7. Performance counters

```bash
perf stat -e cycles,instructions,cache-misses,branch-misses ./prog
perf stat -e LLC-load-misses,LLC-store-misses ./prog
```

| Counter | Meaning |
|---|---|
| `cycles` | core clock cycles |
| `instructions` | retired instructions |
| IPC | `instructions / cycles` |
| `cache-misses` | last-level misses |
| `branch-misses` | mispredictions |

A CPU-bound loop with IPC < 1 is usually stalled on memory or branches.

---

## 8. The kernel's view

- `arch/x86/kernel/cpu/` — feature detection, bugs, mitigations
- `arch/x86/kernel/process.c` — context switch, FPU
- `arch/x86/mm/` — page tables, TLB
- `arch/x86/events/` — perf counters
- `kernel/sched/` — topology, SMT, NUMA

The kernel writes MSRs, sets up page tables, handles MCEs, and applies microcode mitigations. It is the only code allowed to touch most of this.

---

## 9. Exercises

1. Measure IPC for a memory-bound and a compute-bound loop.
2. Cause branch mispredictions with random vs sorted data (the "branchless" demo).
3. Measure false sharing with and without padding.
4. Use `perf stat` to compare `-O0` and `-O3`.
5. Read `/proc/cpuinfo` and `lscpu`; map your CPU's caches.
6. Explain why Spectre mitigations slow syscalls.

---

Next: [[02-x86-64-Registers-and-Instructions]] · Back: [[Architecture-MOC]]
