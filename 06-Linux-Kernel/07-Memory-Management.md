---
title: Memory Management
tags: [kernel, mm, memory, page, slab]
status: evergreen
---

# 🧠 Memory Management

> [!abstract] The one idea
> Linux manages physical memory in **4 KiB pages** (grouped into folios), allocates them with the **buddy system**, carves them into objects with **SLUB**, and maps them into processes as **VMAs**. The **page cache** ties files to memory.

---

## 1. The core objects

| Object | Header | Represents |
|---|---|---|
| `struct page` | `include/linux/mm_types.h:80` | one physical page (metadata) |
| `struct folio` | `mm_types.h:404` | a compound page (head + order) |
| `struct mm_struct` | `mm_types.h:1179` | a process address space |
| `struct vm_area_struct` | `mm_types.h:923` | a contiguous mapping |
| `struct address_space` | `include/linux/fs.h` | page-cache mapping |
| `struct anon_vma` | `mm/rmap.c` | anonymous page reverse map |

`struct page` is a union: page-cache, anonymous, slab, buddy, page-table, etc. The union keeps it 64 bytes (one cache line) on 64-bit.

---

## 2. `mm_struct` and VMAs

```c
struct mm_struct {
    struct maple_tree mm_mt;        /* VMA tree (lockless reads) */
    unsigned long mmap_base;
    unsigned long task_size;
    pgd_t *pgd;                     /* top-level page table */
    atomic_t mm_users;              /* threads sharing */
    atomic_t mm_count;              /* kernel references */
    struct list_head mmlist;
    unsigned long total_vm, locked_vm, data_vm;
    /* ... */
};
```

Each mapping is a `vm_area_struct`:

```c
struct vm_area_struct {
    unsigned long vm_start, vm_end;
    struct mm_struct *vm_mm;
    pgprot_t vm_page_prot;
    unsigned long vm_flags;          /* VM_READ, VM_WRITE, VM_EXEC, ... */
    struct file *vm_file;
    const struct vm_operations_struct *vm_ops;
    /* ... */
};
```

VMAs are stored in the **maple tree** (`mm_mt`), which replaced the rbtree + linked list and supports RCU reads. `do_mmap()` (`mm/mmap.c:338`) creates them; `vm_mmap_pgoff()` (`mm/util.c:565`) is the entry from `mmap`.

---

## 3. Physical memory: zones and buddy

| Zone | Use |
|---|---|
| `ZONE_DMA` / `ZONE_DMA32` | devices with address limits |
| `ZONE_NORMAL` | normal RAM |
| `ZONE_HIGHMEM` | 32-bit high memory (mostly legacy) |
| `ZONE_MOVABLE` | hotplug / huge pages |

The **buddy allocator** (`mm/page_alloc.c`) manages free pages by order (0 = 1 page, 1 = 2, … 10 = 1024). Allocation splits blocks; free merges buddies.

```c
struct page *p = alloc_pages(GFP_KERNEL, order);   /* 2^order pages */
__free_pages(p, order);
```

`GFP` flags: `GFP_KERNEL` (may sleep), `GFP_ATOMIC` (may not), `GFP_DMA`, `__GFP_ZERO`, `__GFP_HIGHMEM`.

---

## 4. SLUB

`mm/slub.c` carves pages into fixed-size objects:

```c
struct kmem_cache *c = kmem_cache_create("foo", sizeof(struct foo), 0, 0, NULL);
void *o = kmem_cache_alloc(c, GFP_KERNEL);
kmem_cache_free(c, o);
```

`kmalloc` uses size-class caches (8, 16, 32, …, 8 KiB). Per-CPU freelists avoid locks on the hot path. Slab metadata lives in `struct slab` / `struct folio`.

| API | Size | Contiguous |
|---|---|---|
| `kmalloc` | ≤ 8 KiB typically | physically |
| `vmalloc` | large | virtually only |
| `alloc_pages` | power-of-two pages | physically |
| `kmem_cache_alloc` | fixed object | physically |
| `mempool_alloc` | guaranteed | preallocated reserve |

---

## 5. Page faults

`handle_mm_fault()` (`mm/memory.c:6906`) handles:

| Case | Handler |
|---|---|
| anonymous page not present | `do_anonymous_page` |
| file page not present | `do_fault` → `filemap_fault` |
| write to COW page | `do_wp_page` |
| swap entry | `do_swap_page` |
| NUMA hint | `do_numa_page` |
| huge page | `do_huge_pmd_*` |

Flow:

```
CPU #PF → exc_page_fault → handle_mm_fault
  → find VMA (maple tree)
  → validate permissions
  → handle_pte_fault
    → allocate/read page
    → set PTE, flush TLB
  → return, retry instruction
```

---

## 6. Page cache

Files are cached in memory as `struct folio`s indexed by `(mapping, index)` in an **XArray**:

```
inode->i_mapping->i_pages  (XArray)
   index 0 → folio
   index 1 → folio
```

- Reads hit the cache; misses call `read_folio` → block layer.
- Writes mark folios dirty; writeback flushes them.
- `mmap` maps folios directly into user space.

```bash
cat /proc/meminfo | grep -E 'Cached|Dirty|Writeback'
sync
echo 3 | sudo tee /proc/sys/vm/drop_caches
```

---

## 7. Reclaim and swap

When free memory is low:

1. **Direct reclaim** in the allocating task.
2. **kswapd** background reclaim.
3. Shrinkers free caches (dentries, inodes).
4. Anonymous pages go to **swap** (or `zswap`/`zram`).
5. If nothing works → **OOM killer**.

LRU lists: active/inactive, file/anon (`mm/swap.c`, `mm/vmscan.c`). `MADV_*` hints influence reclaim.

---

## 8. Huge pages

| Type | Size | API |
|---|---|---|
| THP | 2 MiB (PMD) | `madvise(MADV_HUGEPAGE)` |
| hugetlbfs | 2 MiB / 1 GiB | `mmap(MAP_HUGETLB)` |
| PUD THP | 1 GiB | `CONFIG_HAVE_ARCH_TRANSPARENT_HUGEPAGE_PUD` |

Benefits: fewer TLB entries, less fault overhead. Costs: fragmentation, latency spikes during compaction.

---

## 9. Kernel memory protection

| Feature | Purpose |
|---|---|
| KASAN | detect out-of-bounds/use-after-free |
| KFENCE | low-overhead sampling detector |
| `init_on_alloc/free` | zero pages |
| `CONFIG_SLAB_FREELIST_HARDENED` | allocator hardening |
| `CONFIG_DEBUG_PAGEALLOC` | unmap free pages |
| `CONFIG_PAGE_TABLE_CHECK` | validate page tables |
| `CONFIG_HARDENED_USERCOPY` | check copy_to/from_user bounds |

---

## 10. memcg and cgroups

Memory cgroups (`mm/memcontrol.c`) account and limit:

- `memory.max`, `memory.high`, `memory.current`
- `memory.swap.max`
- `memory.stat` (anon, file, slab, …)

Reclaim is per-cgroup; OOM can be scoped to a cgroup.

---

## 11. Exercises

1. Read `/proc/self/maps` and `/proc/self/smaps`; explain each field.
2. Trigger a page fault with `mmap` and a write; count with `perf stat -e page-faults`.
3. Read `do_anonymous_page` and `do_fault`.
4. Compare `kmalloc` vs `vmalloc` addresses (`%p`).
5. Force OOM in a cgroup and watch the OOM killer.
6. Measure THP benefit with a large array.

---

Next: [[08-VFS-and-File-Objects]] · Back: [[Kernel-MOC]]
