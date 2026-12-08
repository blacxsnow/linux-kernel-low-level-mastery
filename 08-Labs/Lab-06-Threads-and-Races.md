---
title: Lab 06 — Threads and Races
tags: [lab, threads, concurrency, race]
status: evergreen
difficulty: intermediate
time: 2 h
---

# 🧪 Lab 06 — Threads and Races

> [!abstract] Goal
> Reproduce a data race, fix it three ways (mutex, atomic, per-thread), and build a bounded queue.

**Theory:** [[11-Concurrency-in-C]], [[05-Atomics-and-Memory-Model]]

---

## Step 1 — The race

```c
#include <pthread.h>
#include <stdio.h>
long counter = 0;
void *inc(void *arg) {
    for (long i = 0; i < 1000000; i++) counter++;
    return NULL;
}
int main(void) {
    pthread_t t[4];
    for (int i = 0; i < 4; i++) pthread_create(&t[i], 0, inc, 0);
    for (int i = 0; i < 4; i++) pthread_join(t[i], 0);
    printf("%ld\n", counter);
}
```

```bash
gcc -O2 race.c -o race -pthread && ./race
gcc -fsanitize=thread -g race.c -o race-tsan -pthread && ./race-tsan
```

**Question 1:** Why is the result < 4,000,000? What does TSan report?

## Step 2 — Fix with a mutex

```c
pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
void *inc(void *arg) {
    for (long i = 0; i < 1000000; i++) {
        pthread_mutex_lock(&m);
        counter++;
        pthread_mutex_unlock(&m);
    }
    return NULL;
}
```

**Question 2:** How much slower? Measure.

## Step 3 — Fix with atomics

```c
#include <stdatomic.h>
atomic_long counter = 0;
void *inc(void *arg) {
    for (long i = 0; i < 1000000; i++)
        atomic_fetch_add_explicit(&counter, 1, memory_order_relaxed);
    return NULL;
}
```

**Question 3:** Why is `relaxed` enough here?

## Step 4 — Fix with per-thread counters

```c
struct arg { long local; };
void *inc(void *a) {
    struct arg *x = a;
    for (long i = 0; i < 1000000; i++) x->local++;
    return NULL;
}
/* sum after join */
```

**Question 4:** Which is fastest? Why does false sharing matter?

## Step 5 — Bounded queue

Implement:

```c
struct queue { int buf[16]; int head, tail, count;
               pthread_mutex_t m; pthread_cond_t not_full, not_empty; };
void put(struct queue *, int);
int  get(struct queue *);
```

Producer/consumer with 2 producers and 2 consumers. Verify every value is seen exactly once.

**Question 5:** Why must the wait be in a `while` loop?

## Step 6 — Deadlock

```c
/* T1: lock(a); lock(b);  T2: lock(b); lock(a); */
```

Reproduce, then fix with lock ordering. Run `valgrind --tool=helgrind`.

**Question 7:** Which Coffman condition did you break?

## Step 7 — SPSC ring (bonus)

Implement a lock-free single-producer/single-consumer ring with `atomic_store_explicit(..., release)` and `atomic_load_explicit(..., acquire)`. Test with 10M items.

---

## Deliverable

All four versions, timing table, TSan output, and answers.

## Stretch

- Add `pthread_rwlock` for a read-mostly cache.
- Implement a thread pool.
- Port the queue to C11 `<threads.h>`.

---

Next: [[Lab-07-Mmap-and-Page-Faults]]
