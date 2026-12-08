---
title: Lab 03 — Build a Malloc
tags: [lab, c, allocator, memory]
status: evergreen
difficulty: intermediate
time: 3 h
---

# 🧪 Lab 03 — Build a Malloc

> [!abstract] Goal
> Implement a working allocator from scratch: `my_malloc`, `my_free`, `my_calloc`, `my_realloc`. Then measure it.

**Theory:** [[09-Dynamic-Memory-and-Allocators]], [[07-Memory-Management]]

---

## Version 1 — Bump allocator

```c
#include <stddef.h>
#include <string.h>
#include <sys/mman.h>

typedef struct { unsigned char *base; size_t cap, used; } arena;

static arena A;

void arena_init(size_t cap) {
    A.base = mmap(NULL, cap, PROT_READ|PROT_WRITE,
                  MAP_PRIVATE|MAP_ANONYMOUS, -1, 0);
    A.cap = cap; A.used = 0;
}

void *arena_alloc(size_t n) {
    n = (n + 15) & ~(size_t)15;
    if (A.used + n > A.cap) return NULL;
    void *p = A.base + A.used;
    A.used += n;
    return p;
}

void arena_reset(void) { A.used = 0; }
```

**Question 1:** Why is `mmap` better than `sbrk` for a standalone arena?

## Version 2 — Free list with coalescing

```c
typedef struct block {
    size_t size;              /* payload bytes, 16-aligned */
    int free;
    struct block *next, *prev;
} block;

#define HDR sizeof(block)
static block *head;

static block *extend(size_t need) {
    size_t total = (need + HDR + 4095) & ~(size_t)4095;
    block *b = mmap(NULL, total, PROT_READ|PROT_WRITE,
                    MAP_PRIVATE|MAP_ANONYMOUS, -1, 0);
    if (b == MAP_FAILED) return NULL;
    b->size = total - HDR;
    b->free = 1;
    b->next = head; b->prev = NULL;
    if (head) head->prev = b;
    head = b;
    return b;
}

static void split(block *b, size_t n) {
    if (b->size < n + HDR + 16) return;
    block *rest = (block *)((char *)(b + 1) + n);
    rest->size = b->size - n - HDR;
    rest->free = 1;
    rest->next = b->next;
    rest->prev = b;
    if (b->next) b->next->prev = rest;
    b->next = rest;
    b->size = n;
}

void *my_malloc(size_t n) {
    if (!n) n = 1;
    n = (n + 15) & ~(size_t)15;
    for (block *b = head; b; b = b->next)
        if (b->free && b->size >= n) {
            b->free = 0;
            split(b, n);
            return b + 1;
        }
    block *b = extend(n);
    if (!b) return NULL;
    b->free = 0;
    return b + 1;
}

void my_free(void *p) {
    if (!p) return;
    block *b = (block *)p - 1;
    b->free = 1;
    if (b->next && b->next->free) {
        b->size += HDR + b->next->size;
        b->next = b->next->next;
        if (b->next) b->next->prev = b;
    }
    if (b->prev && b->prev->free) {
        b->prev->size += HDR + b->size;
        b->prev->next = b->next;
        if (b->next) b->next->prev = b->prev;
    }
}
```

**Question 2:** Why align to 16? **Question 3:** Why is coalescing necessary?

## Version 3 — `calloc` and `realloc`

```c
void *my_calloc(size_t n, size_t sz) {
    if (n && sz > (size_t)-1 / n) return NULL;
    size_t t = n * sz;
    void *p = my_malloc(t);
    if (p) memset(p, 0, t);
    return p;
}

void *my_realloc(void *p, size_t n) {
    if (!p) return my_malloc(n);
    if (!n) { my_free(p); return NULL; }
    block *b = (block *)p - 1;
    if (b->size >= n) return p;          /* shrink in place */
    void *q = my_malloc(n);
    if (!q) return NULL;
    memcpy(q, p, b->size);
    my_free(p);
    return q;
}
```

## Version 4 — Test and measure

```c
// test: random alloc/free, verify contents
// benchmark: 1M malloc(64)/free pairs vs glibc
```

Compare:

```bash
perf stat -e cycles,instructions,cache-misses ./bench
valgrind --leak-check=full ./bench
```

**Question 4:** Which is faster for 64-byte allocations: your allocator or glibc? Why?

## Version 5 — Break it

1. Free twice. What happens?
2. Overflow a buffer by 1 byte. What happens to the next header?
3. Free a stack pointer. Crash?

**Question 5:** Add a magic field to detect double-free; test it.

---

## Deliverable

Working code, benchmark table, and a short write-up comparing your design with SLUB.

## Stretch

- Add size-class bins (16/32/64/128).
- Make it thread-safe with a mutex or per-thread arenas.
- Run under ASan and fix a planted bug.

---

Next: [[Lab-04-Syscalls-From-Scratch]]
