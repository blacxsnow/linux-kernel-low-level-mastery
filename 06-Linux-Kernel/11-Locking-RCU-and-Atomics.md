---
title: Locking, RCU and Atomics
tags: [kernel, locking, rcu, atomics]
status: evergreen
---

# 🔐 Locking, RCU and Atomics

> [!abstract] The one idea
> The kernel runs concurrently on many CPUs and against interrupts. You must choose the **cheapest primitive that guarantees the invariant**: atomic for one word, spinlock for short non-sleeping critical sections, mutex for sleepable ones, RCU for read-mostly.

---

## 1. The primitives

| Primitive | Sleeps? | Context | Contention |
|---|---|---|---|
| `atomic_t` / `refcount_t` | no | any | retry/lock |
| `spinlock_t` | no | any (incl. IRQ) | spins |
| `raw_spinlock_t` | no | any | spins, RT-safe |
| `mutex` | yes | process | sleeps |
| `rt_mutex` | yes | process | priority inheritance |
| `rwsem` | yes | process | readers/writers |
| `rwlock_t` | no | any | readers/writers |
| `seqlock_t` | no | any | optimistic readers |
| RCU | read: no; write: maybe | read any | wait for readers |
| `completion` | yes | process | wait for event |
| `wait_queue_head_t` | yes | process | condition wait |

---

## 2. Spinlocks

Short, non-sleeping critical sections. The kernel uses **qspinlock** (`kernel/locking/qspinlock.c`, 432 lines) — a queue-based MCS lock that avoids cache-line bouncing.

```c
spinlock_t lock;
spin_lock_init(&lock);

spin_lock(&lock);
/* critical section: no sleeping, no copy_to_user, no schedule */
spin_unlock(&lock);
```

IRQ variants:

```c
unsigned long flags;
spin_lock_irqsave(&lock, flags);
/* ... */
spin_unlock_irqrestore(&lock, flags);
```

> [!warning] Never sleep while holding a spinlock
> No `kmalloc(GFP_KERNEL)`, no `mutex_lock`, no `copy_to_user`, no `schedule()`. Use `might_sleep()` checks and `CONFIG_DEBUG_ATOMIC_SLEEP`.

---

## 3. Mutexes

Sleepable, ownership-based:

```c
struct mutex m;
mutex_init(&m);
mutex_lock(&m);
/* may sleep, allocate, copy to user */
mutex_unlock(&m);
```

`mutex_trylock`, `mutex_lock_interruptible`, `mutex_lock_killable`. On PREEMPT_RT, mutexes become rt-mutexes with priority inheritance.

Rules:
- Only the owner unlocks.
- Don't hold across `copy_to_user` if it can fault? Actually you can sleep, but be careful with lock ordering and long hold times.
- Don't use in IRQ context.

---

## 4. Reader-writer locks

```c
struct rw_semaphore rwsem;
down_read(&rwsem);     /* many readers */
up_read(&rwsem);
down_write(&rwsem);    /* one writer */
up_write(&rwsem);
```

`rwlock_t` is the spin variant. Writers can starve readers and vice versa; rwsem is fairer.

---

## 5. Seqlocks

Optimistic readers, cheap writes:

```c
seqlock_t lock = SEQLOCK_UNLOCKED;

/* writer */
write_seqlock(&lock);
/* update */
write_sequnlock(&lock);

/* reader */
unsigned seq;
do {
    seq = read_seqbegin(&lock);
    /* read data */
} while (read_seqretry(&lock, seq));
```

Used for timekeeping (`tk_core`), where reads vastly outnumber writes.

---

## 6. RCU

Read-copy-update gives **zero-cost readers**:

```c
rcu_read_lock();
p = rcu_dereference(ptr);
/* read p — no blocking, no atomic */
rcu_read_unlock();

/* writer */
new = kmalloc(...);
rcu_assign_pointer(ptr, new);
synchronize_rcu();       /* wait for existing readers */
kfree(old);
```

Flavours:

| API | Context |
|---|---|
| `rcu_read_lock` | process/softirq |
| `rcu_read_lock_bh` | bottom halves |
| `rcu_read_lock_sched` | scheduler |
| `srcu` | sleepable readers |
| `Tasks RCU` | trampolines |

Rules:
- Readers must not sleep (except SRCU).
- Writers publish with `rcu_assign_pointer`, readers use `rcu_dereference`.
- Free after a grace period (`kfree_rcu`, `call_rcu`, `synchronize_rcu`).

Used by dcache, routing, modules, network namespaces, BPF maps.

---

## 7. Atomics and refcounts

```c
atomic_t a = ATOMIC_INIT(0);
atomic_inc(&a);
atomic_add(5, &a);
int v = atomic_read(&a);
atomic_cmpxchg(&a, old, new);

refcount_t r = REFCOUNT_INIT(1);
refcount_inc(&r);
if (refcount_dec_and_test(&r))
    kfree(obj);
```

`refcount_t` saturates on overflow and warns on use-after-free (under `CONFIG_REFCOUNT_FULL`). Prefer it over `atomic_t` for object lifetimes.

---

## 8. Memory barriers

| Barrier | Orders |
|---|---|
| `barrier()` | compiler only |
| `smp_mb()` | all loads/stores |
| `smp_rmb()` | loads |
| `smp_wmb()` | stores |
| `smp_load_acquire()` | later ops after load |
| `smp_store_release()` | earlier ops before store |
| `READ_ONCE` / `WRITE_ONCE` | single access, no tearing |
| `dma_wmb()` / `dma_rmb()` | DMA ordering |

The classic pattern:

```c
/* producer */
data = 42;
smp_store_release(&ready, true);

/* consumer */
while (!smp_load_acquire(&ready)) ;
assert(data == 42);
```

See `Documentation/memory-barriers.txt`.

---

## 9. Per-CPU and local locks

```c
DEFINE_PER_CPU(int, counter);
this_cpu_inc(counter);
int v = this_cpu_read(counter);
```

Per-CPU data avoids coherence traffic entirely. Access must disable preemption (`get_cpu()`/`put_cpu()` or `preempt_disable()`).

`local_lock_t` protects per-CPU data without the cost of a global lock.

---

## 10. Lockdep

`CONFIG_PROVE_LOCKING` tracks lock classes and reports:

- circular dependencies (deadlock),
- inconsistent order,
- IRQ state issues,
- sleeping in atomic context.

```bash
echo 1 > /proc/sys/kernel/lock_stat
cat /proc/lockdep_stats
```

`Documentation/locking/locktypes.rst` is the canonical guide.

---

## 11. PREEMPT_RT

- Spinlocks become sleeping rt-mutexes.
- IRQ handlers are threaded.
- `local_lock` replaces some spinlocks.
- Priority inheritance is pervasive.
- Deterministic latency, at some throughput cost.

---

## 12. Choosing a primitive

```mermaid
flowchart TD
    A[Shared state?] -->|one word| B[atomic/refcount]
    A -->|structure| C[Can you sleep?]
    C -->|no| D[spinlock / seqlock]
    C -->|yes| E[Read-mostly?]
    E -->|yes| F[RCU]
    E -->|no| G[mutex / rwsem]
```

---

## 13. Exercises

1. Convert a racy counter to `atomic_t` and to a mutex; compare.
2. Implement a seqlock reader/writer.
3. Write an RCU-protected list; free with `kfree_rcu`.
4. Trigger a lockdep splat with an inverted lock order.
5. Read `qspinlock.c` and explain the queue.
6. Measure `synchronize_rcu` latency.

---

Next: [[12-Kernel-Modules]] · Back: [[Kernel-MOC]]
