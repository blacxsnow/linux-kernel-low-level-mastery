---
title: Atomics and the Memory Model
tags: [cpp, atomics, concurrency, memory-model]
status: evergreen
---

# ⚛️ Atomics and the Memory Model

> [!abstract] The one idea
> C++11 introduced a **formal memory model**: data races are UB, atomics are well-defined, and `memory_order` tells the compiler and CPU how much reordering is allowed. This is the same model the kernel implements with `smp_*` primitives.

---

## 1. `std::atomic`

```cpp
#include <atomic>

std::atomic<int> counter{0};
counter.fetch_add(1, std::memory_order_relaxed);
counter.store(0);
int v = counter.load();
```

Guarantees:
- **Atomicity** — no torn reads/writes.
- **Ordering** — as specified by the memory order.
- **No data race** — concurrent access is defined.

`std::atomic<T>` is usually lock-free for integral and pointer types; check `is_lock_free()`.

---

## 2. Memory orders

| Order | Reordering allowed | Typical use |
|---|---|---|
| `relaxed` | any, atomicity only | counters, stats |
| `consume` | data-dependent only (deprecated) | — |
| `acquire` | later ops can't move before | load side of publish |
| `release` | earlier ops can't move after | store side of publish |
| `acq_rel` | both | RMW |
| `seq_cst` | total order | simplest, default |

### Publish / subscribe

```cpp
int data;
std::atomic<bool> ready{false};

// producer
data = 42;
ready.store(true, std::memory_order_release);

// consumer
while (!ready.load(std::memory_order_acquire)) {}
assert(data == 42);
```

Without `release`/`acquire`, the consumer could see `ready == true` but `data == 0`.

### Message passing ring

```cpp
struct Msg { int value; };
Msg slots[8];
std::atomic<unsigned> head{0}, tail{0};

// producer
slots[head % 8] = msg;
head.store(head.load(std::memory_order_relaxed) + 1, std::memory_order_release);

// consumer
while (tail.load(std::memory_order_acquire) == head.load(std::memory_order_relaxed)) {}
Msg m = slots[tail % 8];
tail.store(tail.load(std::memory_order_relaxed) + 1, std::memory_order_relaxed);
```

---

## 3. Compare-and-swap

```cpp
std::atomic<int> x{0};
int expected = 0;
while (!x.compare_exchange_weak(expected, expected + 1,
                                std::memory_order_acq_rel,
                                std::memory_order_relaxed)) {
    // expected updated with current value; retry
}
```

- `weak` may fail spuriously; use in a loop.
- `strong` never fails spuriously; use when a loop is inconvenient.
- On failure, `expected` is updated.

### Lock-free stack (Treiber)

```cpp
struct Node { int v; Node *next; };
std::atomic<Node *> top{nullptr};

void push(Node *n) {
    n->next = top.load(std::memory_order_relaxed);
    while (!top.compare_exchange_weak(n->next, n,
             std::memory_order_release, std::memory_order_relaxed)) {}
}

Node *pop() {
    Node *n = top.load(std::memory_order_acquire);
    while (n && !top.compare_exchange_weak(n, n->next,
             std::memory_order_acquire, std::memory_order_relaxed)) {}
    return n;
}
```

> [!warning] ABA problem
> A node can be popped, freed, reallocated, and pushed back; the CAS sees the same pointer and succeeds incorrectly. Solutions: tagged pointers, hazard pointers, RCU, epochs.

---

## 4. Fences

```cpp
std::atomic_thread_fence(std::memory_order_release);
std::atomic_thread_fence(std::memory_order_acquire);
```

A fence orders memory operations without being tied to a specific atomic. Kernel: `smp_mb()`, `smp_rmb()`, `smp_wmb()`.

---

## 5. Mapping to hardware

| C++ | x86-64 | ARM64 | Kernel |
|---|---|---|---|
| relaxed load/store | plain `mov` | plain `ldr`/`str` | `READ_ONCE`/`WRITE_ONCE` |
| acquire | `mov` (loads not reordered with loads) | `ldar` | `smp_load_acquire` |
| release | `mov` (stores not reordered with stores) | `stlr` | `smp_store_release` |
| seq_cst store | `xchg` / `mfence` | `stlr` + `dmb` | `smp_mb` |
| CAS | `lock cmpxchg` | `ldaxr/stlxr` | `cmpxchg` |

x86 has a **strong** memory model (TSO): acquire/release are free for most operations. ARM is **weak**: you need real barrier instructions.

> [!important] Why this matters
> Code that works on x86 can break on ARM if it relies on implicit ordering. Always use the C++/kernel primitives, never plain loads/stores, for shared state.

---

## 6. Atomics vs mutexes

| | Atomic | Mutex |
|---|---|---|
| Scope | single variable | critical section |
| Blocking | no | yes |
| Contention | retries / cache ping-pong | sleep |
| Complexity | high (ABA, ordering) | lower |
| Use | counters, flags, queues | compound invariants |

> [!tip] Default to a mutex
> Use atomics for simple counters and flags, or when a mutex is too slow. Measure contention first. The kernel's `refcount_t` is an atomic with overflow/underflow checks.

---

## 7. Kernel equivalents

| C++ | Kernel |
|---|---|
| `std::atomic<int>` | `atomic_t` |
| `std::atomic<long>` | `atomic_long_t` |
| `std::atomic<T*>` | `atomicptr_t`, `rcu_assign_pointer` |
| `fetch_add` | `atomic_add_return` |
| `compare_exchange` | `atomic_cmpxchg` |
| `memory_order_acquire` | `smp_load_acquire` |
| `memory_order_release` | `smp_store_release` |
| `seq_cst` | `smp_mb` |
| `refcount` | `refcount_t` |

See `Documentation/atomic_t.txt`, `Documentation/memory-barriers.txt`, and [[11-Locking-RCU-and-Atomics]].

---

## 8. Exercises

1. Write a lock-free counter; verify with 8 threads and TSan.
2. Implement a spinlock with `atomic_flag`.
3. Implement a bounded MPMC queue with atomics; test under contention.
4. Demonstrate a store-buffer reordering on ARM (or explain why x86 hides it).
5. Explain the ABA problem and one fix.
6. Convert a mutex-protected counter to atomics; measure.

---

Next: [[06-Cpp-in-Kernel-and-Embedded]] · Back: [[Cpp-MOC]]
