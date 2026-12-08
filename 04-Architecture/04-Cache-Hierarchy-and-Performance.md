---
title: Cache Hierarchy and Performance
tags: [arch, cache, performance]
status: evergreen
---

# 🗄️ Cache Hierarchy and Performance

> [!abstract] The one idea
> Memory is a hierarchy: fast/small near the CPU, slow/large far away. Performance is largely the art of **keeping working data in the fast levels** and **not invalidating shared lines**.

---

## 1. The hierarchy

| Level | Typical size | Latency | Bandwidth | Shared by |
|---|---:|---:|---:|---|
| Registers | ~1 KB | 0 | — | thread |
| L1 | 32–64 KB | ~1 ns | ~100 GB/s | core |
| L2 | 512 KB–2 MB | ~4 ns | ~50 GB/s | core |
| L3 / LLC | 8–64 MB | ~15 ns | ~20 GB/s | socket |
| DRAM | GBs | ~80–100 ns | ~10–50 GB/s | all |
| NVMe | TBs | ~20–100 µs | ~1–7 GB/s | all |

At 3 GHz, one cycle ≈ 0.33 ns. A DRAM access is ~300 cycles — enough time for hundreds of instructions.

---

## 2. Cache lines and associativity

- Data moves in **cache lines** of 64 bytes (x86).
- A line maps to a **set** determined by address bits; associativity is the number of ways per set.
- L1 is typically 8–12-way; L2 8–16-way; L3 16-way.

```
address: [ tag | set index | block offset ]
                        6 bits (64 B)  → 64 lines per 4 KiB page
```

Conflict misses occur when many hot addresses map to the same set.

---

## 3. Locality

| Type | Meaning | Example |
|---|---|---|
| Temporal | reuse same data soon | loop counter, hot struct |
| Spatial | use nearby data | array traversal |
| Sequential | stride-1 access | `for (i) a[i]` |

```c
/* row-major: cache-friendly */
for (i = 0; i < N; i++)
    for (j = 0; j < N; j++)
        sum += a[i][j];

/* column-major: stride N, cache-hostile */
for (j = 0; j < N; j++)
    for (i = 0; i < N; i++)
        sum += a[i][j];
```

> [!tip] Measure, don't assume
> `perf stat -e cache-misses,cache-references ./prog` or `perf c2c` for false sharing.

---

## 4. Coherence: MESI

Each line is in one of four states per core:

| State | Meaning |
|---|---|
| **M**odified | dirty, only copy |
| **E**xclusive | clean, only copy |
| **S**hared | clean, may be in other caches |
| **I**nvalid | not usable |

A write to a shared line sends invalidations; the writer waits for acknowledgements (RFO). This is **cache ping-pong** and can dominate multithreaded performance.

---

## 5. False sharing

```c
struct counters {
    long a;   /* same line */
    long b;
};
```

Thread 1 writes `a`, thread 2 writes `b`; the line bounces even though the variables are independent.

Fix: pad to a cache line.

```c
struct counters {
    _Alignas(64) long a;
    _Alignas(64) long b;
};
```

Kernel: `____cacheline_aligned`, per-CPU data, `struct rq` layout (you saw the deliberate cache-line comments in `kernel/sched/sched.h:1162`).

Benchmark:

```bash
perf c2c record ./prog && perf c2c report
```

---

## 6. Prefetching

Hardware prefetchers detect sequential/strided patterns. Software hints:

```c
__builtin_prefetch(&a[i + 16], 0, 3);   /* read, high locality */
```

Too much prefetch wastes bandwidth; too little exposes latency. `perf stat -e cache-misses` tells you.

Kernel: `prefetch()`, `prefetchw()`, `netdev_alloc_cache`.

---

## 7. Huge pages and TLB

- TLB caches virtual→physical translations; a miss triggers a **page walk** (4 memory accesses without caching).
- 4 KiB pages → many TLB entries for a large working set.
- **Huge pages** (2 MiB, 1 GiB on x86) cover more with one entry.
- Transparent Huge Pages (THP) coalesce automatically; `madvise(MADV_HUGEPAGE)`.

```bash
grep -i huge /proc/meminfo
cat /sys/kernel/mm/transparent_hugepage/enabled
```

Kernel: `mm/huge_memory.c`, `mm/hugetlb.c`.

---

## 8. NUMA

On multi-socket machines, memory is local to a socket. Remote access is slower and shares interconnect bandwidth.

```bash
numactl --hardware
numactl --cpunodebind=0 --membind=0 ./prog
```

Kernel: per-node page allocators, NUMA balancing (`kernel/sched/fair.c`), `set_mempolicy`.

---

## 9. Writing cache-friendly code

1. **Contiguous over linked.** Arrays beat pointer chasing.
2. **Struct of arrays** for streaming through one field.
3. **Hot/cold splitting.** Keep hot fields in one struct, cold elsewhere.
4. **Avoid false sharing** with alignment.
5. **Block/tile loops** to fit in L1/L2.
6. **Prefetch** predictable future accesses.
7. **Reduce pointer indirection**; each dereference is a potential miss.
8. **Use per-CPU data** to avoid coherence traffic.
9. **Batch syscalls** (`io_uring`, `writev`) to amortise transitions.
10. **Measure with perf**, don't guess.

---

## 10. Exercises

1. Measure the cost of a cache miss with a pointer-chasing benchmark.
2. Demonstrate false sharing; fix it with `alignas(64)`.
3. Compare row-major vs column-major matrix traversal.
4. Measure TLB misses with 4 KiB vs 2 MiB pages.
5. Use `perf stat` to show IPC differences.
6. Optimise a linked list into an array and measure.

---

Next: [[05-Virtual-Memory-and-MMU]] · Back: [[Architecture-MOC]]
