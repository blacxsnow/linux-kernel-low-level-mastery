---
title: Concurrency in C
tags: [c, concurrency, pthreads, atomics]
status: evergreen
---

# 🧵 Concurrency in C

> [!abstract] The one idea
> Threads share memory, so every access to shared mutable state must be **synchronised** or **atomic**. The hard part is not the API; it's the memory model and the bugs that only appear on Tuesdays.

---

## 1. Threads

```c
#include <pthread.h>

void *worker(void *arg)
{
    int id = *(int *)arg;
    printf("thread %d\n", id);
    return NULL;
}

int main(void)
{
    pthread_t t[4];
    int ids[4];
    for (int i = 0; i < 4; i++) {
        ids[i] = i;
        pthread_create(&t[i], NULL, worker, &ids[i]);
    }
    for (int i = 0; i < 4; i++)
        pthread_join(t[i], NULL);
}
```

Compile with `-pthread`. Threads share the address space, file descriptors, and globals; each has its own stack, registers, and `errno`.

Kernel: each thread is a `task_struct`; `clone()` decides what is shared ([[05-Processes-Fork-Exec-Exit]]).

---

## 2. Data races

A data race is two threads accessing the same location, at least one writing, without synchronisation.

```c
int counter = 0;
void *inc(void *arg) {
    for (int i = 0; i < 100000; i++) counter++;   /* RACE */
    return NULL;
}
```

Expected 200,000; often less. `counter++` is load-add-store, not atomic. The C standard says a data race is **undefined behaviour**.

Detect with ThreadSanitizer:

```bash
gcc -fsanitize=thread -g race.c -o race -pthread
```

---

## 3. Mutex

```c
pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;

pthread_mutex_lock(&lock);
counter++;
pthread_mutex_unlock(&lock);
```

Rules:
- Lock/unlock in the same thread (unless recursive mutex).
- Keep critical sections short.
- Never return or `longjmp` while holding a lock.
- Establish a **lock order** to avoid deadlock.

```c
pthread_mutex_lock(&a); pthread_mutex_lock(&b);   /* order a → b */
...
pthread_mutex_lock(&b); pthread_mutex_lock(&a);   /* DEADLOCK with above */
```

---

## 4. Condition variables

```c
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
pthread_cond_t  cv = PTHREAD_COND_INITIALIZER;
int ready = 0;

/* waiter */
pthread_mutex_lock(&m);
while (!ready)
    pthread_cond_wait(&cv, &m);   /* atomically unlocks and sleeps */
pthread_mutex_unlock(&m);

/* signaller */
pthread_mutex_lock(&m);
ready = 1;
pthread_cond_signal(&cv);
pthread_mutex_unlock(&m);
```

> [!warning] Always wait in a `while`, never `if`
> Spurious wakeups are allowed, and multiple waiters can race. The predicate must be re-checked.

### Producer–consumer

```c
#define N 16
int buf[N], head, tail, count;

void put(int v) {
    pthread_mutex_lock(&m);
    while (count == N) pthread_cond_wait(&not_full, &m);
    buf[head++ % N] = v; count++;
    pthread_cond_signal(&not_empty);
    pthread_mutex_unlock(&m);
}

int get(void) {
    pthread_mutex_lock(&m);
    while (count == 0) pthread_cond_wait(&not_empty, &m);
    int v = buf[tail++ % N]; count--;
    pthread_cond_signal(&not_full);
    pthread_mutex_unlock(&m);
    return v;
}
```

This is the same pattern as kernel wait queues (`wait_event_interruptible`).

---

## 5. Semaphores

```c
#include <semaphore.h>
sem_t s;
sem_init(&s, 0, 1);
sem_wait(&s);
/* critical section */
sem_post(&s);
```

A semaphore is a counter: `wait` decrements (blocking at 0), `post` increments. A mutex is a binary semaphore with ownership. Kernel `struct semaphore` is similar but can sleep.

---

## 6. Atomics (C11)

```c
#include <stdatomic.h>

atomic_int counter = 0;
atomic_fetch_add(&counter, 1);

atomic_bool flag = false;
atomic_store(&flag, true);
bool v = atomic_load(&flag);
```

### Memory orders

| Order | Guarantees | Use |
|---|---|---|
| `memory_order_relaxed` | atomicity only, no ordering | counters, statistics |
| `memory_order_acquire` | no later reads/writes move before | consumer |
| `memory_order_release` | no earlier reads/writes move after | producer |
| `memory_order_acq_rel` | both | RMW |
| `memory_order_seq_cst` | total order | default, simplest |

```c
/* publish data */
data = 42;
atomic_store_explicit(&ready, true, memory_order_release);

/* consume */
while (!atomic_load_explicit(&ready, memory_order_acquire))
    ;
assert(data == 42);
```

Without `release`/`acquire`, the CPU or compiler may reorder `data = 42` after the flag store.

> [!tip] If unsure, use `seq_cst`
> It's the default and easiest to reason about. Optimise only after measuring.

Kernel equivalents: `smp_store_release()`, `smp_load_acquire()`, `READ_ONCE`, `WRITE_ONCE`, `atomic_t`, `refcount_t`.

---

## 7. False sharing

Two threads writing different variables on the **same cache line** ping-pong the line:

```c
struct counters {
    long a;    /* same 64-byte line as b */
    long b;
};
```

Fix with padding/alignment:

```c
struct counters {
    _Alignas(64) long a;
    _Alignas(64) long b;
};
```

Kernel: `____cacheline_aligned`, per-CPU variables.

---

## 8. Deadlock

Four Coffman conditions: mutual exclusion, hold-and-wait, no preemption, circular wait. Break one:

- **Lock ordering** (break circular wait).
- **Try-lock + backoff**.
- **Single lock**.
- **Lock-free** algorithms.

```c
/* classic deadlock */
T1: lock(A); lock(B);
T2: lock(B); lock(A);
```

Run `valgrind --tool=helgrind` or TSan to catch some.

---

## 9. Thread pool sketch

```c
struct task { void (*fn)(void *); void *arg; struct task *next; };
struct pool { pthread_mutex_t m; pthread_cond_t cv;
              struct task *head, *tail; int stop; pthread_t *ths; int n; };

void *worker(void *p) {
    struct pool *pool = p;
    for (;;) {
        pthread_mutex_lock(&pool->m);
        while (!pool->head && !pool->stop)
            pthread_cond_wait(&pool->cv, &pool->m);
        if (pool->stop && !pool->head) { pthread_mutex_unlock(&pool->m); break; }
        struct task *t = pool->head;
        pool->head = t->next;
        if (!pool->head) pool->tail = NULL;
        pthread_mutex_unlock(&pool->m);
        t->fn(t->arg);
        free(t);
    }
    return NULL;
}
```

This is the userspace analogue of `kthread_worker`.

---

## 10. Exercises

1. Reproduce the `counter++` race; fix with a mutex and with `atomic_int`.
2. Implement a bounded producer–consumer queue.
3. Cause a deadlock with two mutexes; fix with lock ordering.
4. Benchmark false sharing with and without `_Alignas(64)`.
5. Write a lock-free SPSC ring buffer with acquire/release.
6. Explain why `volatile` does not fix races.

---

Next: [[12-Modern-C-and-Style]] · Back: [[C-MOC]]
