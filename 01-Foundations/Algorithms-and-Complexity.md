---
title: Algorithms and Complexity
tags: [cs, foundations, algorithms]
status: evergreen
---

# 📐 Algorithms and Complexity

> [!abstract] The one idea
> Complexity describes **how cost grows with input size**, not how fast a particular machine runs. But the constant factors — cache misses, branch misses, syscalls — often dominate in the kernel.

---

## 1. Asymptotic notation

| Notation | Meaning | Intuition |
|---|---|---|
| $O(f)$ | upper bound | "grows no faster than" |
| $\Omega(f)$ | lower bound | "grows at least as fast as" |
| $\Theta(f)$ | tight bound | "same order" |
| $o(f)$ | strictly smaller | "grows slower than" |
| $\omega(f)$ | strictly larger | "grows faster than" |

Formally, $T(n) = O(f(n))$ if $\exists c, n_0$ such that $T(n) \le c f(n)$ for all $n \ge n_0$.

### Growth table

| $n$ | $\log n$ | $n$ | $n\log n$ | $n^2$ | $2^n$ |
|---:|---:|---:|---:|---:|---:|
| 10 | 3 | 10 | 33 | 100 | 1,024 |
| 100 | 7 | 100 | 664 | 10,000 | 10³⁰ |
| 1,000 | 10 | 1,000 | 9,966 | 10⁶ | 10³⁰¹ |
| 10⁶ | 20 | 10⁶ | 2×10⁷ | 10¹² | — |

---

## 2. Analysing code

```c
int sum(int *a, int n) {          /* O(n), Θ(n), Ω(n) */
    int s = 0;
    for (int i = 0; i < n; i++)
        s += a[i];
    return s;
}

int has_duplicate(int *a, int n) { /* O(n²) */
    for (int i = 0; i < n; i++)
        for (int j = i + 1; j < n; j++)
            if (a[i] == a[j]) return 1;
    return 0;
}
```

### Rules
- **Loops:** multiply by iteration count.
- **Nested loops:** multiply.
- **Sequential blocks:** add, keep the dominant term.
- **Recursion:** write a recurrence and solve it.
- **Amortised:** average over a sequence of operations (dynamic array push is $O(1)$ amortised).

### Master theorem

For $T(n) = aT(n/b) + f(n)$:

| Case | Condition | Result |
|---|---|---|
| 1 | $f(n) = O(n^{\log_b a - \epsilon})$ | $T(n) = \Theta(n^{\log_b a})$ |
| 2 | $f(n) = \Theta(n^{\log_b a})$ | $T(n) = \Theta(n^{\log_b a}\log n)$ |
| 3 | $f(n) = \Omega(n^{\log_b a + \epsilon})$ + regularity | $T(n) = \Theta(f(n))$ |

Merge sort: $T(n) = 2T(n/2) + O(n) \Rightarrow \Theta(n\log n)$.

---

## 3. Sorting

| Algorithm | Best | Average | Worst | Space | Stable | Notes |
|---|---|---|---|---|---|---|
| Insertion | $n$ | $n^2$ | $n^2$ | 1 | yes | great for small/nearly sorted |
| Merge | $n\log n$ | $n\log n$ | $n\log n$ | $n$ | yes | linked lists love it |
| Quicksort | $n\log n$ | $n\log n$ | $n^2$ | $\log n$ | no | cache-friendly; median-of-3 |
| Heapsort | $n\log n$ | $n\log n$ | $n\log n$ | 1 | no | bad cache locality |
| Timsort | $n$ | $n\log n$ | $n\log n$ | $n$ | yes | Python/Java; runs + merges |
| Radix | $nk$ | $nk$ | $nk$ | $n$ | yes | integers, fixed width |

> [!example] Kernel sorting
> `lib/list_sort.c` is a **bottom-up merge sort** for intrusive linked lists; `sort_r()` in `lib/sort.c` is a heapsort used for arrays. `lib/rbtree.c` gives $O(\log n)$ ordered insertion used by the scheduler and by `epoll`.

---

## 4. Searching

| Structure | Search | Insert | Delete |
|---|---|---|---|
| Unsorted array | $O(n)$ | $O(1)$ | $O(n)$ |
| Sorted array | $O(\log n)$ | $O(n)$ | $O(n)$ |
| Hash table | $O(1)$ avg, $O(n)$ worst | $O(1)$ avg | $O(1)$ avg |
| Balanced BST | $O(\log n)$ | $O(\log n)$ | $O(\log n)$ |
| Trie / radix | $O(k)$ | $O(k)$ | $O(k)$ |
| Bloom filter | $O(k)$, false positives | $O(k)$ | n/a |

Binary search, written correctly:

```c
int bsearch(const int *a, int n, int key) {
    int lo = 0, hi = n - 1;
    while (lo <= hi) {
        int mid = lo + (hi - lo) / 2;   /* avoids overflow */
        if (a[mid] == key) return mid;
        if (a[mid] < key) lo = mid + 1;
        else              hi = mid - 1;
    }
    return -1;
}
```

> [!warning] The overflow bug
> `(lo + hi) / 2` overflows for large arrays. Use `lo + (hi - lo) / 2`. This bug lived in Java's JDK for nine years.

---

## 5. The real cost model

On modern hardware, an $O(1)$ hash lookup can be slower than an $O(\log n)$ tree lookup if the hash misses cache and the tree is hot. Order-of-growth ignores:

- **Cache misses** (~100 cycles each)
- **Branch mispredictions** (~15–20 cycles)
- **TLB misses** (page walks)
- **Syscalls** (~hundreds of ns plus Spectre mitigations)
- **Lock contention** (can be unbounded)
- **NUMA distance**

```c
/* O(n) but cache-friendly: ~n/16 cache lines */
for (i = 0; i < n; i++) sum += a[i];

/* O(n) but pointer-chasing: potentially n cache misses */
for (p = head; p; p = p->next) sum += p->val;
```

This is why the kernel uses **arrays, per-CPU data, and intrusive structures** wherever the hot path matters.

---

## 6. Algorithmic patterns in the kernel

| Pattern | Example | File |
|---|---|---|
| Red-black tree | EEVDF virtual deadlines, `epoll` | `lib/rbtree.c`, `kernel/sched/fair.c` |
| Radix tree / xarray | page cache, ID allocation | `lib/xarray.c` |
| Maple tree | VMA lookup | `lib/maple_tree.c` |
| Hash table | dentry cache, inode cache | `fs/dcache.c`, `fs/inode.c` |
| Bitmap | CPU masks, page allocation | `lib/bitmap.c` |
| Ring buffer | tracing, network queues | `kernel/trace/ring_buffer.c` |
| RCU | lock-free read-mostly lists | `kernel/rcu/` |
| LRU list | page reclaim | `mm/swap.c`, `mm/vmscan.c` |
| Binary search | `bsearch()` | `lib/bsearch.c` |

---

## 7. Amortised analysis

A dynamic array doubles when full:

- Push $n$ times: $1 + 2 + 4 + \dots + n < 2n$ copies total.
- Total cost $O(n)$, so **$O(1)$ amortised** per push.

The kernel's `kfifo` and the tracing ring buffer use similar reasoning. But beware: amortised latency can still cause a **tail-latency spike** — the resize is $O(n)$ at the worst moment.

---

## 8. Exercises

1. Prove that $n! = O(n^n)$ and $n! = \Omega(2^n)$.
2. Solve $T(n) = 2T(n/2) + n^2$.
3. Why is quicksort usually faster than merge sort despite the same average complexity?
4. Design an $O(1)$-amortised queue using two stacks.
5. When is an $O(n)$ scan better than an $O(\log n)$ tree?

**Hints:** 2) Case 3 → $\Theta(n^2)$. 3) Locality and in-place swaps. 5) Small $n$, contiguous data, or when the tree is cold.

---

Next: [[Data-Structures]] · Back: [[Foundations-MOC]]
