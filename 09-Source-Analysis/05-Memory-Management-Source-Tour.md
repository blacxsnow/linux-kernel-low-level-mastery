---
title: Memory Management Source Tour
tags: [source, mm, page, slab, fault]
status: evergreen
---

# 🧠 Memory Management Source Tour — 7.3.8

> [!abstract] Trace
> A page fault → VMA lookup → page allocation or file read → PTE install. Then the allocator layers underneath.

All line numbers from Linux 7.3.8.

---

## 1. The objects

| Object | Header:line |
|---|---|
| `struct page` | `include/linux/mm_types.h:80` |
| `struct folio` | `include/linux/mm_types.h:404` |
| `struct vm_area_struct` | `include/linux/mm_types.h:923` |
| `struct mm_struct` | `include/linux/mm_types.h:1179` |

### `struct page`

```c
struct page {
    memdesc_flags_t flags;
    union {
        struct {                    /* page cache / anon */
            union {
                struct list_head lru;
                struct list_head buddy_list;
                struct list_head pcp_list;
                struct llist_node pcp_llist;
            };
            struct address_space *mapping;
            union {
                pgoff_t __folio_index;
                unsigned long share;
            };
            unsigned long private;
        };
        struct {                    /* page_pool */
            unsigned long pp_magic;
            struct page_pool *pp;
            unsigned long _pp_mapping_pad;
            unsigned long dma_addr;
            atomic_long_t pp_ref_count;
        };
        struct {                    /* compound tail */
            unsigned long compound_info;
        };
        /* ... */
    };
};
```

The union is why `struct page` stays 64 bytes.

---

## 2. Page fault

```
exc_page_fault                 arch/x86/mm/fault.c
  → handle_mm_fault            mm/memory.c:6906
    → __handle_mm_fault
      → find VMA (mm->mm_mt, maple tree)
      → handle_pte_fault
        → do_anonymous_page   (no file)
        → do_fault            (file-backed)
        → do_wp_page          (COW)
        → do_swap_page        (swap)
        → do_numa_page        (NUMA hint)
```

`handle_mm_fault()` signature (`mm/memory.c:6906`):

```c
vm_fault_t handle_mm_fault(struct vm_area_struct *vma, unsigned long address,
                           unsigned int flags, struct pt_regs *regs)
```

Returns a `vm_fault_t` bitmask: `VM_FAULT_RETRY`, `VM_FAULT_OOM`, `VM_FAULT_SIGBUS`, `VM_FAULT_SIGSEGV`, etc.

---

## 3. Creating a mapping

```
mmap
  → ksys_mmap_pgoff
    → vm_mmap_pgoff          mm/util.c:565
      → do_mmap              mm/mmap.c:338
        → get_unmapped_area
        → mmap_region
          → vma linked into mm->mm_mt
```

`do_mmap()` (`mm/mmap.c:338`):

```c
unsigned long do_mmap(struct file *file, unsigned long addr,
                      unsigned long len, unsigned long prot,
                      unsigned long flags, vm_flags_t vm_flags,
                      unsigned long pgoff, unsigned long *populate,
                      struct list_head *uf)
```

VMA lookup is via the **maple tree** (`mm->mm_mt`), not the old rbtree. See `lib/maple_tree.c` (7,229 lines).

---

## 4. Physical allocation

### Buddy

`mm/page_alloc.c`:

```c
struct page *alloc_pages(gfp_t gfp, unsigned int order);
void __free_pages(struct page *page, unsigned int order);
```

Free areas are indexed by order (0..MAX_ORDER). Allocation splits; free merges buddies.

### SLUB

`mm/slub.c`:

```c
struct kmem_cache *kmem_cache_create(const char *name, unsigned int size,
                                     unsigned int align, slab_flags_t flags,
                                     void (*ctor)(void *));
void *kmem_cache_alloc(struct kmem_cache *s, gfp_t gfp);
void kmem_cache_free(struct kmem_cache *s, void *x);
```

`kmalloc` uses size-class caches. Per-CPU freelists avoid locks.

---

## 5. Page cache

`struct address_space` (in `include/linux/fs.h`) holds an **XArray**:

```c
struct address_space {
    struct inode *host;
    struct xarray i_pages;
    unsigned long nrpages;
    const struct address_space_operations *a_ops;
    /* ... */
};
```

- `filemap_read()` looks up folios by index.
- `read_folio` loads from storage.
- `writepages` flushes dirty folios.

```c
folio = filemap_get_folio(mapping, index);
```

---

## 6. Reclaim

`mm/vmscan.c`:

- LRU lists (`active`/`inactive`, `anon`/`file`).
- `shrink_folio_list()` evicts.
- `kswapd()` background; direct reclaim in allocation.
- `try_to_free_pages()`.

`mm/swap.c` manages LRU movement; `mm/swapfile.c` swap slots; `mm/zswap.c` compressed swap.

---

## 7. OOM

`mm/oom_kill.c`:

- `out_of_memory()` picks a victim by `oom_score`.
- `oom_score_adj` tunes it (−1000…1000).
- memcg OOM scopes to a cgroup.

---

## 8. Huge pages

- `mm/huge_memory.c` — THP, PMD mappings.
- `mm/hugetlb.c` — hugetlbfs, reserved pools.
- `do_huge_pmd_anonymous_page`, `do_huge_pmd_wp_page`.

---

## 9. Address space limits

| Constant | Meaning |
|---|---|
| `TASK_SIZE` | user address limit |
| `PAGE_OFFSET` | kernel direct map base |
| `VMALLOC_START/END` | vmalloc range |
| `MAX_PHYSMEM_BITS` | physical address width |

`Documentation/arch/x86/x86_64/mm.rst` has the full map.

---

## 10. Verify

```bash
cat /proc/self/smaps
cat /proc/meminfo
cat /proc/zoneinfo
cat /proc/slabinfo
perf stat -e page-faults,minor-faults,major-faults ./prog
sudo bpftrace -e 'kprobe:handle_mm_fault { @[comm]=count(); }'
```

---

## 11. What to notice

1. `struct page` is a **union** to fit one cache line.
2. VMAs live in a **maple tree** for lockless reads.
3. Faults allocate **lazily**.
4. SLUB sits on top of the buddy allocator.
5. The page cache is the **central** file I/O cache.
6. Reclaim is **global + per-cgroup**.

---

Next: [[06-VFS-Source-Tour]] · Back: [[Source-Analysis-MOC]]
