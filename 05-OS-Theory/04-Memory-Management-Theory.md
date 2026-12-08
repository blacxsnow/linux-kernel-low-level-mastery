---
title: Memory Management Theory
tags: [os, memory, virtual-memory]
status: evergreen
---

# 🧠 Memory Management Theory

> [!abstract] The one idea
> Virtual memory gives every process the illusion of a private, contiguous address space. The OS maps virtual pages to physical frames on demand, protects them, and reclaims them under pressure.

---

## 1. Contiguous allocation

Early systems loaded a process into one contiguous block. Problems: external fragmentation, relocation, no isolation.

**Fragmentation:**

| Type | Cause |
|---|---|
| Internal | fixed partitions larger than needed |
| External | free holes too small, scattered |

**Compaction** defragments but is expensive.

---

## 2. Segmentation

Divide the address space into logical segments (code, data, stack). Each segment has base + limit. Allows protection and sharing, but external fragmentation remains.

x86 still has segmentation, but Linux uses a **flat model** (base 0, limit 4 GiB/64-bit) and relies on paging.

---

## 3. Paging

Split virtual memory into fixed **pages** (4 KiB) and physical memory into **frames** of the same size. A **page table** maps pages to frames.

```
virtual address = [ VPN | offset ]
physical address = [ PFN | offset ]
```

Benefits: no external fragmentation, easy allocation, sharing, protection. Cost: page-table memory, TLB, page walks.

### Page-table size

For a 48-bit address space, 4 KiB pages, 8-byte PTEs:
- $2^{48}/2^{12} = 2^{36}$ pages.
- One flat table: $2^{36} \times 8 = 512$ GiB — impossible.
- Multi-level: 4 levels × 512 entries × 8 B = 4 KiB per table, only allocated for used ranges.

### Multi-level tables

```
PGD → PUD → PMD → PTE → frame
```

Each level is indexed by 9 bits. Sparse address spaces allocate only the used tables.

---

## 4. TLB and page walks

The TLB caches translations. A miss triggers a page walk (hardware on x86). Effective access time:

$$EAT = h \cdot (t_{TLB} + t_{mem}) + (1-h)\cdot(t_{TLB} + k \cdot t_{mem} + t_{mem})$$

where $h$ is hit rate and $k$ the number of levels. With $h=0.99$, $k=4$: a 1% miss rate can double average latency.

---

## 5. Page replacement

When a page must be evicted:

| Algorithm | Idea | Notes |
|---|---|---|
| FIFO | evict oldest | Belady's anomaly |
| Optimal (OPT) | evict furthest future use | theoretical bound, needs future |
| LRU | evict least recently used | good, expensive exact |
| Clock / second-chance | approximate LRU with reference bit | used in practice |
| Working set | keep pages used in last $\Delta$ | prevents thrashing |
| LFU | least frequently used | stale popularity |

**Belady's anomaly:** FIFO can have more faults with more frames. Stack algorithms (LRU, OPT) do not.

**Thrashing:** system spends more time paging than executing. Causes: too many processes, working set > RAM. Fixes: working-set model, admission control, more RAM, better locality.

---

## 6. Demand paging

Pages are loaded on first access (page fault):

1. CPU faults on a non-present PTE.
2. Kernel validates the address (VMA).
3. Allocates a frame (or finds a file page).
4. Reads from disk / zero-fills.
5. Updates the PTE, flushes TLB.
6. Returns to the faulting instruction.

This is why process startup is fast: only touched pages are loaded.

---

## 7. Copy-on-write

After `fork`, parent and child share pages marked read-only. On write:

1. Fault.
2. Kernel copies the page.
3. Remaps the writer's PTE to the new frame (writable).
4. Decrements the old page's refcount.

COW makes `fork` cheap and is also used by `mmap(MAP_PRIVATE)` and some container images.

---

## 8. Allocation strategies

| Allocator | Unit | Use |
|---|---|---|
| Buddy | power-of-two pages | physical pages |
| Slab / SLUB | fixed-size objects | kernel objects |
| Bump / arena | sequential | request-scoped |
| Free list | variable blocks | malloc |
| Segregated | size classes | malloc, tcmalloc |
| vmalloc | virtually contiguous | large kernel buffers |

### Buddy system

Split a large block in half until the request fits; merge adjacent free buddies on free. $O(\log n)$, low fragmentation for power-of-two sizes.

### Slab

Carve pages into same-size objects; cache constructors/destructors. Eliminates internal fragmentation for common objects and improves cache locality. Linux: SLUB (`mm/slub.c`).

---

## 9. Overcommit and swap

- **Overcommit:** allocate virtual memory beyond physical RAM, betting not all is touched. Modes in `/proc/sys/vm/overcommit_memory`.
- **Swap:** evict anonymous pages to disk; slow but extends capacity.
- **OOM killer:** when memory is exhausted and reclaim fails, kill a process (chosen by `oom_score`).
- **zswap/zram:** compressed swap in RAM.

---

## 10. Address space layout

```
0x0000000000000000  unmapped
0x0000000000400000  text/data/heap
...
0x00007ffffffff000  stack
0xffff800000000000  kernel
```

ASLR randomises the base of text, heap, stack, mmap, and (with KASLR) the kernel.

---

## 11. Exercises

1. Compute the page-table memory for 1 GiB of address space, 4 KiB pages.
2. Simulate FIFO/LRU/OPT on a reference string; count faults.
3. Show Belady's anomaly with a sequence.
4. Explain how COW makes `fork` cheap.
5. Read `/proc/meminfo` and identify `AnonPages`, `Cached`, `SwapCached`.
6. Explain why huge pages reduce TLB pressure.

---

Next: [[05-Filesystems-Theory]] · Back: [[OS-Theory-MOC]]
