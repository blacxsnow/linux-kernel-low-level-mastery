---
title: Dynamic Memory and Allocators
tags: [c, memory, allocator, malloc]
status: evergreen
---

# 🧠 Dynamic Memory and Allocators

> [!abstract] The one idea
> `malloc` is not magic. It asks the kernel for pages (`brk`/`mmap`) and then **manages free space inside them** with metadata, free lists, and coalescing. Writing one teaches you more than reading ten articles.

---

## 1. The C heap API

```c
void *malloc(size_t n);          /* uninitialised */
void *calloc(size_t n, size_t sz); /* zeroed, overflow-checked */
void *realloc(void *p, size_t n);  /* resize, may move */
void  free(void *p);
```

Rules:
- Every `malloc` must be matched by exactly one `free`.
- `free(NULL)` is a no-op.
- After `free`, the pointer is dangling; set it to `NULL`.
- `realloc` may move; use the returned pointer.
- `malloc(0)` may return `NULL` or a unique pointer — both valid.

---

## 2. What the kernel provides

```c
void *sbrk(intptr_t increment);              /* adjust program break */
void *mmap(void *addr, size_t len, int prot, int flags, int fd, off_t off);
int   munmap(void *addr, size_t len);
```

- **`brk`** extends the contiguous heap. Simple, but fragments and can't return memory easily.
- **`mmap`** maps anonymous pages anywhere. Used for large allocations (glibc threshold ≈ 128 KB).

glibc `malloc` uses **arenas** (per-thread), **bins** (free lists by size), and `mmap` for large chunks. See `mallopt`, `M_MMAP_THRESHOLD`.

```bash
strace -e brk,mmap,munmap ./prog
```

---

## 3. Build a bump allocator (5 minutes)

```c
typedef struct {
    unsigned char *base;
    size_t         cap;
    size_t         used;
} arena;

void *arena_alloc(arena *a, size_t n)
{
    n = (n + 15) & ~(size_t)15;          /* 16-byte align */
    if (a->used + n > a->cap) return NULL;
    void *p = a->base + a->used;
    a->used += n;
    return p;
}

void arena_reset(arena *a) { a->used = 0; }
```

- $O(1)$ allocation, no free.
- Perfect for request-scoped work (compilers, parsers, kernels' `mempool`).
- This is the idea behind `kmem_cache` per-object caches and `mempool_t`.

---

## 4. Build a free-list allocator

### Block header

```c
typedef struct block {
    size_t size;              /* payload size */
    int    free;
    struct block *next;       /* free list */
    struct block *prev;
} block;
```

### Naive first-fit

```c
void *my_malloc(size_t n)
{
    n = (n + 15) & ~(size_t)15;
    for (block *b = free_list; b; b = b->next) {
        if (b->free && b->size >= n) {
            b->free = 0;
            return (char *)b + sizeof(block);
        }
    }
    return extend_heap(n);     /* sbrk/mmap */
}

void my_free(void *p)
{
    if (!p) return;
    block *b = (block *)((char *)p - sizeof(block));
    b->free = 1;
    coalesce(b);               /* merge with neighbours */
}
```

Problems to solve:
- **Alignment** (return 16-byte aligned pointers).
- **Fragmentation** (internal and external).
- **Coalescing** (merge adjacent free blocks).
- **Splitting** (carve a large block).
- **Thread safety** (lock or per-thread arenas).
- **Metadata overhead** (header per allocation).
- **`realloc`** (grow in place, or copy).

### Segregated free lists (bins)

```
size class 16  → [free blocks of 16]
size class 32  → [free blocks of 32]
...
large          → [sorted tree]
```

$O(1)$ allocation for common sizes. glibc, tcmalloc, jemalloc, and the kernel's SLUB all use variants.

---

## 5. Fragmentation

| Type | Meaning |
|---|---|
| Internal | allocated block larger than requested (rounding) |
| External | enough total free memory, but not contiguous |

Mitigations: size classes, best-fit, coalescing, compaction (kernel), huge pages.

> [!example] Why the kernel has a page allocator *and* slab
> The buddy allocator manages **pages** (4 KiB units) with power-of-two splitting/merging. SLUB carves those pages into **same-size objects** for `kmalloc`/`kmem_cache`, eliminating external fragmentation for common sizes. See [[07-Memory-Management]].

---

## 6. The kernel allocator stack

```mermaid
flowchart TD
    A[kmalloc / kmem_cache_alloc] --> B[SLUB]
    B --> C[Buddy allocator]
    C --> D[Page frames]
    A2[vmalloc] --> C
    A3[alloc_pages] --> C
    A4[mempool] --> A
    A5[kmem_cache] --> B
```

| API | Use |
|---|---|
| `kmalloc(size, gfp)` | small, physically contiguous |
| `kzalloc` | zeroed |
| `kmem_cache_alloc(cache, gfp)` | fixed-size objects |
| `vmalloc(size)` | virtually contiguous, not physically |
| `alloc_pages(gfp, order)` | raw pages, $2^{order}$ |
| `mempool_alloc` | guaranteed forward progress |
| `devm_kmalloc` | auto-freed on driver unbind |

`gfp_t` flags control context: `GFP_KERNEL` (can sleep), `GFP_ATOMIC` (cannot), `GFP_DMA`, `__GFP_ZERO`, `__GFP_NOWARN`.

> [!warning] Sleeping in atomic context
> `GFP_KERNEL` may sleep. Never use it while holding a spinlock or in interrupt context. Use `GFP_ATOMIC` there.

---

## 7. Common allocator bugs

| Bug | Consequence |
|---|---|
| Buffer overflow | corrupts next block header |
| Double free | free-list corruption / arbitrary write |
| Use-after-free | data corruption / exploit |
| Free of non-heap pointer | crash |
| `malloc(strlen(s))` (no NUL) | off-by-one overflow |
| Integer overflow in `nmemb*size` | undersized allocation |
| Leak | OOM over time |
| Wrong `free` for `new` | UB |

Use `calloc` or check multiplication:

```c
if (n && size > SIZE_MAX / n) return NULL;
void *p = malloc(n * size);
```

Kernel: `array_size()` and `struct_size()`.

---

## 8. Exercises

1. Implement a bump allocator; measure allocation cost.
2. Implement a free-list allocator with coalescing; test fragmentation.
3. Add size classes (16/32/64/128) and compare speed.
4. Write a `realloc` that grows in place when possible.
5. Run your allocator under ASan and find a bug you planted.
6. Read `mm/slub.c` and map its structures to your allocator.
7. Explain why `malloc` returns 16-byte aligned memory on x86-64.

---

Next: [[10-File-IO-and-POSIX]] · Back: [[C-MOC]]
