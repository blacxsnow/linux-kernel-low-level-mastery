---
title: Data Structures
tags: [cs, foundations, data-structures]
status: evergreen
related: [11-Locking-RCU-and-Atomics]
---

# 🧱 Data Structures

> [!abstract] The one idea
> A data structure is a **layout choice** that trades time, space, and locality. The kernel's favourites are intrusive lists, radix trees, and per-CPU arrays because they avoid allocation and keep hot data close.

---

## 1. Arrays

Contiguous, $O(1)$ index, perfect locality.

```c
int a[10];          /* 40 bytes, a[i] at a + 4*i */
int *p = malloc(n * sizeof *p);
```

- **Pros:** cache-friendly, prefetchable, no per-element overhead.
- **Cons:** fixed size (or realloc/copy), insertion/deletion $O(n)$.
- **Kernel:** `struct page *mem_map` is a giant array indexed by PFN; `struct task_struct` is allocated from a slab, but CPU masks and ID tables are arrays/bitmaps.

> [!warning] `sizeof` a pointer is not the array
> In a function parameter, `int a[]` decays to `int *`. Pass the length explicitly. `ARRAY_SIZE(a)` works only where the array type is visible.

---

## 2. Linked lists

### Singly linked

```c
struct node { int val; struct node *next; };
```

Insert at head $O(1)$; search $O(n)$; no random access; each node is a separate allocation → cache miss per hop.

### Doubly linked, **intrusive**

Linux does not put data inside list nodes. It puts list nodes inside data. From `include/linux/types.h:206`:

```c
struct list_head {
    struct list_head *next, *prev;
};
```

Your struct embeds it:

```c
struct task_struct {
    /* ... */
    struct list_head tasks;      /* member of init_task's list */
    /* ... */
};
```

You recover the containing object with `container_of()` (`include/linux/container_of.h`):

```c
#define container_of(ptr, type, member) \
    ((type *)((char *)(ptr) - offsetof(type, member)))

#define list_entry(ptr, type, member) container_of(ptr, type, member)
```

Iteration (`include/linux/list.h:834`):

```c
#define list_for_each_entry(pos, head, member) \
    for (pos = list_first_entry(head, typeof(*pos), member); \
         &pos->member != (head); \
         pos = list_next_entry(pos, member))
```

**Why intrusive?** One allocation, no wrapper, an object can be on many lists at once, and the list operations are type-agnostic. Cost: you must not free an object still on a list, and you need `_safe` variants when deleting during iteration.

---

## 3. Stacks and queues

| Structure | Push | Pop | Notes |
|---|---|---|---|
| Array stack | $O(1)$ | $O(1)$ | trivial, cache-friendly |
| Linked stack | $O(1)$ | $O(1)$ | allocation per push |
| Ring buffer | $O(1)$ | $O(1)$ | fixed capacity, lock-free SPSC possible |
| Priority queue (heap) | $O(\log n)$ | $O(\log n)$ | scheduler run queues, timers |

Kernel: `struct kfifo` (ring buffer), `struct sk_buff_head` (packet queue), `struct swait_queue_head` (wait queues).

### Ring buffer

```c
struct ring {
    unsigned head, tail, mask;
    int buf[N];              /* N power of two */
};
static inline int push(struct ring *r, int v) {
    if (r->head - r->tail == N) return -1;   /* full */
    r->buf[r->head++ & r->mask] = v;
    return 0;
}
```

With one producer and one consumer and `smp_store_release`/`smp_load_acquire`, this is **lock-free**. See `include/linux/ring_buffer.h` and `kernel/trace/ring_buffer.c`.

---

## 4. Hash tables

Average $O(1)$, worst $O(n)$. Key questions: hash function, collision strategy, load factor, resize.

| Strategy | Description | Kernel example |
|---|---|---|
| Chaining | bucket → list | dentry cache (`fs/dcache.c`) |
| Open addressing | probe next slot | some BPF maps |
| Robin Hood | distance-based probing | — |
| Cuckoo | two hashes, relocate | — |
| Per-CPU | no locks, partitioned | network flow tables |

```c
struct hlist_node { struct hlist_node *next, **pprev; };
struct hlist_head { struct hlist_node *first; };
```

`hlist` saves one pointer per bucket vs `list_head` — used where buckets are numerous.

> [!tip] Hash DoS
> If an attacker can force collisions, lookup degrades to $O(n)$. Linux randomises hash seeds (`get_random_u32()`) for dentries, network flows, and `hash_64()`.

---

## 5. Trees

### Binary search tree
Ordered, $O(h)$. Unbalanced worst case $O(n)$.

### Red-black tree
Height $\le 2\log_2(n+1)$; insert/delete $O(\log n)$ with rotations. Kernel: `include/linux/rbtree.h`, `lib/rbtree.c` (618 lines). Used by:
- `kernel/sched/fair.c` — EEVDF eligible-tree / deadline-tree
- `fs/eventpoll.c` — epoll interest set
- `mm/interval_tree.c` — VMA interval tree
- `net/sched` — packet schedulers

### Radix tree / XArray
Compressed trie keyed by unsigned long. $O(k)$ where $k$ = key bits. Kernel: `lib/xarray.c` (2,486 lines), `include/linux/xarray.h`. Used for page cache (`mapping->i_pages`), IDR/IDA allocation, and much more. The XArray replaced the old radix tree API and supports marks, multi-index entries, and RCU reads.

### Maple tree
B-tree variant with range entries. Kernel: `lib/maple_tree.c` (7,229 lines). Stores VMAs (`mm->mm_mt`) and is designed for **lockless reads** under RCU. See [[05-Memory-Management-Source-Tour]].

### B-tree / B+tree
High fan-out, shallow, disk-friendly. Used by filesystems (btrfs, xfs) and by the maple tree.

---

## 6. Heaps and priority queues

Binary heap: complete tree in an array, parent of `i` is `(i-1)/2`.

```c
void push(int *h, int *n, int v) {
    int i = (*n)++;
    while (i && h[(i-1)/2] > v) { h[i] = h[(i-1)/2]; i = (i-1)/2; }
    h[i] = v;
}
```

Used by timers (`kernel/time/timer.c` uses a wheel + hlist, not a plain heap), `lib/prio_heap.c`, and some schedulers. The kernel often prefers **buckets/wheels** over heaps because they bound worst-case latency.

---

## 7. Bitmaps

```c
unsigned long bitmap[BITS_TO_LONGS(N)];
set_bit(n, bitmap);
clear_bit(n, bitmap);
test_bit(n, bitmap);
find_first_zero_bit(bitmap, N);
```

Kernel: CPU masks (`cpumask_t`), NUMA nodes, page allocation, `idr`, `epoll` ready lists. `lib/bitmap.c` implements `bitmap_parse`, `bitmap_scnprintf`, etc.

---

## 8. Kernel data-structure map

| Structure | Header | Used for |
|---|---|---|
| `list_head` | `include/linux/types.h:206` | everything |
| `hlist_node` | `include/linux/list.h` | hash buckets |
| `rb_node` | `include/linux/rbtree_types.h:5` | scheduler, epoll, intervals |
| `xarray` | `include/linux/xarray.h:300` | page cache, IDs |
| `maple_tree` | `include/linux/maple_tree.h` | VMAs |
| `kfifo` | `include/linux/kfifo.h` | ring buffers |
| `sk_buff_head` | `include/linux/skbuff.h` | packet queues |
| `struct llist_head` | `include/linux/llist.h` | lock-free lists |
| `struct rhashtable` | `include/linux/rhashtable.h` | resizable hash tables |
| `struct radix_tree_root` | legacy | replaced by xarray |

---

## 9. Choosing a structure

```mermaid
flowchart TD
    A[Need ordered iteration?] -->|yes| B[Need range queries?]
    A -->|no| C[Need lookup by key?]
    B -->|yes| D[Maple tree / interval tree]
    B -->|no| E[RB tree / B-tree]
    C -->|yes| F[Hash table]
    C -->|no| G[Array / ring / list]
    F --> H[Read-mostly?]
    H -->|yes| I[RCU hash table]
    H -->|no| J[Locked hash table]
```

---

## 10. Exercises

1. Implement `container_of` yourself and test it with a struct.
2. Write an intrusive doubly-linked list with `list_add`, `list_del`, `list_for_each`.
3. Build a chained hash table with resizing; measure load factor vs time.
4. Implement an RB tree insert and verify height bounds.
5. Why does the kernel use `hlist` for dentry buckets instead of `list_head`?
6. Explain why `xarray` can be read under RCU but a plain BST cannot.

**Hint (5):** half the pointer overhead per bucket. **(6):** XArray updates publish new nodes and never mutate visible nodes in place; readers use `rcu_read_lock()`.

---

Next: [[Discrete-Math-for-Systems]] · Back: [[Foundations-MOC]]
