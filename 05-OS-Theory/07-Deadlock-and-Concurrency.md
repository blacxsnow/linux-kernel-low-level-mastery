---
title: Deadlock and Concurrency
tags: [os, deadlock, concurrency]
status: evergreen
---

# 🔒 Deadlock and Concurrency

> [!abstract] The one idea
> Deadlock happens when a set of threads each wait for a resource held by another, forming a cycle. You can prevent, avoid, detect, or ignore it. Linux mostly prevents it with lock ordering and lockdep.

---

## 1. The four Coffman conditions

All four must hold simultaneously:

1. **Mutual exclusion** — a resource is held exclusively.
2. **Hold and wait** — a thread holds one resource and waits for another.
3. **No preemption** — resources cannot be forcibly taken.
4. **Circular wait** — a cycle of waiting threads.

Break any one and deadlock is impossible.

---

## 2. Prevention

| Break | Technique |
|---|---|
| Mutual exclusion | shareable resources, read-copy-update |
| Hold and wait | request all resources at once |
| No preemption | allow timeout/abort and retry |
| Circular wait | **global lock order** |

Lock ordering is the kernel's main strategy:

```c
/* always A before B */
mutex_lock(&A);
mutex_lock(&B);
...
mutex_unlock(&B);
mutex_unlock(&A);
```

`lockdep` (`kernel/locking/lockdep.c`) tracks lock classes and reports cycles at runtime in debug kernels.

---

## 3. Avoidance: Banker's algorithm

Before granting a request, check whether the system remains in a **safe state** (there exists an order in which all threads can finish). If not, wait.

```
Available = [3, 3, 2]
Max       = [[7,5,3],[3,2,2],[9,0,2],[2,2,2],[4,3,3]]
Allocated = [[0,1,0],[2,0,0],[3,0,2],[2,1,1],[0,0,2]]
Need      = Max - Allocated
```

Simulate: find a thread whose Need ≤ Available, "run" it, release its resources, repeat. If all run, the state is safe.

Rarely used in practice (needs known maximum demands), but a classic exam topic.

---

## 4. Detection and recovery

Build a **wait-for graph**: edge $T_i \to T_j$ if $T_i$ waits for a resource held by $T_j$. A cycle means deadlock.

Recovery:
- Kill a victim (OOM killer does this for memory).
- Roll back a transaction.
- Preempt resources (rare).

`sysrq-t` / `sysrq-l` shows all CPU backtraces; hung task detector (`khungtaskd`) reports tasks stuck >120 s.

---

## 5. Livelock and starvation

| Problem | Description | Fix |
|---|---|---|
| **Livelock** | threads keep changing state but make no progress | randomised backoff |
| **Starvation** | a thread never gets the resource | fairness, aging |
| **Priority inversion** | low-prio holds lock needed by high-prio; medium-prio runs | priority inheritance |

### Priority inversion (Mars Pathfinder, 1997)

```
High  ──waits for lock held by── Low
Medium runs and preempts Low
→ High waits indefinitely
```

Fix: **priority inheritance** — Low temporarily inherits High's priority. Linux: `rt_mutex` (PI mutexes), `pthread_mutexattr_setprotocol(PTHREAD_PRIO_INHERIT)`.

---

## 6. Lock-free and wait-free

| Term | Guarantee |
|---|---|
| Blocking | a stalled thread can block others |
| Obstruction-free | one thread makes progress in isolation |
| Lock-free | at least one thread makes progress |
| Wait-free | every thread makes progress in bounded steps |

Techniques: CAS loops, atomic counters, RCU, seqlocks, hazard pointers, epoch-based reclamation.

```c
/* lock-free increment */
do {
    old = atomic_load(&x);
} while (!atomic_compare_exchange_weak(&x, &old, old + 1));
```

> [!warning] Lock-free is not simple
> ABA, memory reclamation, and memory ordering make production lock-free code hard. Prefer proven libraries or RCU.

---

## 7. RCU (Read-Copy-Update)

Read-mostly data structure with **zero-cost readers**:

```c
rcu_read_lock();
p = rcu_dereference(ptr);
/* read p, no blocking */
rcu_read_unlock();

/* writer */
new = kmalloc(...);
rcu_assign_pointer(ptr, new);
synchronize_rcu();      /* wait for all readers to finish */
kfree(old);
```

Readers never block writers and vice versa. The cost is deferred freeing and memory overhead. Used everywhere in the kernel: dcache, routing tables, module lists, network namespaces.

See `Documentation/RCU/` and [[11-Locking-RCU-and-Atomics]].

---

## 8. Seqlocks

Optimistic reader:

```c
do {
    seq = read_seqbegin(&lock);
    /* read data */
} while (read_seqretry(&lock, seq));
```

Writers increment the sequence; readers retry if it changed. Great for read-mostly timekeeping data (`tk_core`).

---

## 9. Deadlock in the kernel: practical rules

1. Establish and document lock ordering (see `Documentation/locking/locktypes.rst`).
2. Never sleep while holding a spinlock.
3. Don't call `copy_to_user` under a spinlock (may fault/sleep).
4. Don't take a mutex in interrupt context.
5. Use `lockdep` and `PROVE_LOCKING` in development.
6. Use `might_sleep()`, `might_fault()` annotations.
7. Prefer `mutex` for sleepable contexts, `spinlock` for IRQ.
8. Prefer RCU for read-mostly.
9. Use `refcount_t` to catch use-after-free.
10. Keep critical sections short.

---

## 10. Exercises

1. Construct a two-lock deadlock; detect with `lockdep`.
2. Implement a lock-free stack; explain ABA.
3. Simulate Banker's algorithm on a small state.
4. Demonstrate priority inversion with three threads; fix with PI mutex.
5. Read `kernel/locking/lockdep.c` and describe how it detects cycles.
6. Explain why `synchronize_rcu()` can sleep.

---

Next: [[08-Security-and-Isolation]] · Back: [[OS-Theory-MOC]]
