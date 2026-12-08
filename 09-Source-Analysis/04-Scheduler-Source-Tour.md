---
title: Scheduler Source Tour
tags: [source, scheduler, eevdf]
status: evergreen
---

# ⏱️ Scheduler Source Tour — 7.3.8

> [!abstract] Trace
> `schedule()` → `__schedule()` → `pick_next_task()` → `context_switch()` → `switch_to()`.

All line numbers from Linux 7.3.8.

---

## 1. The run queue

`kernel/sched/sched.h:1162`:

```c
struct rq {
    unsigned int nr_running;
#ifdef CONFIG_NUMA_BALANCING
    unsigned int nr_numa_running;
    unsigned int nr_preferred_running;
#endif
    unsigned int ttwu_pending;
    unsigned long cpu_capacity;
    union {
        struct task_struct __rcu *donor;
        struct task_struct __rcu *curr;
    };
    struct task_struct *idle;
    u64 nr_switches ____cacheline_aligned;
    raw_spinlock_t __lock;
#ifdef CONFIG_NO_HZ_COMMON
    ...
#endif
    struct cfs_rq cfs;
    struct rt_rq rt;
    struct dl_rq dl;
    struct sched_dl_entity fair_server;
    /* ... */
};
```

One `rq` per CPU. The first cache line is read without the lock in load balancing (`update_sg_lb_stats`).

---

## 2. Classes

`kernel/sched/sched.h` declares the class order. Registrations:

| Class | File:line |
|---|---|
| stop | `stop_task.c:102` |
| deadline | `deadline.c:3650` |
| rt | `rt.c:2605` |
| fair | `fair.c:15910` |
| idle | `idle.c:585` |

`DEFINE_SCHED_CLASS(fair)`:

```c
DEFINE_SCHED_CLASS(fair) = {
    .enqueue_task       = enqueue_task_fair,
    .dequeue_task       = dequeue_task_fair,
    .yield_task         = yield_task_fair,
    .wakeup_preempt     = wakeup_preempt_fair,
    .pick_task          = pick_task_fair,
    .put_prev_task      = put_prev_task_fair,
    .set_next_task      = set_next_task_fair,
    .select_task_rq     = select_task_rq_fair,
    .migrate_task_rq    = migrate_task_rq_fair,
    .task_tick          = task_tick_fair,
    .task_fork          = task_fork_fair,
    .update_curr        = update_curr_fair,
    /* ... */
};
```

`pick_next_task()` walks from the highest class to the lowest and calls `pick_task`.

---

## 3. `__schedule()`

`kernel/sched/core.c:7146` (abridged):

```c
static void __sched notrace __schedule(int sched_mode)
{
    struct task_struct *prev, *next;
    bool preempt = sched_mode > SM_NONE;
    struct rq_flags rf;
    struct rq *rq;
    int cpu;

    trace_sched_entry_tp(sched_mode == SM_PREEMPT);
    cpu = smp_processor_id();
    rq = cpu_rq(cpu);
    prev = rq->curr;

    schedule_debug(prev, preempt);
    klp_sched_try_switch(prev);

    local_irq_disable();
    rcu_note_context_switch(preempt);
    migrate_disable_switch(rq, prev);

    rq_lock(rq, &rf);
    smp_mb__after_spinlock();
    hrtick_schedule_enter(rq);
    rq->clock_update_flags <<= 1;
    update_rq_clock(rq);

    /* ... deactivate, pick, switch ... */

    if (likely(prev != next)) {
        rq->nr_switches++;
        rq->curr = next;
        context_switch(rq, prev, next);   /* core.c:5488 */
    }
    rq_unlock(rq, &rf);
    local_irq_enable();
}
```

Key steps:

1. Disable IRQs.
2. Note the context switch to RCU.
3. Lock the run queue.
4. Update the clock.
5. Pick the next task.
6. Switch mm and registers.
7. Unlock, enable IRQs.

---

## 4. `context_switch()`

`kernel/sched/core.c:5488`:

```c
static __always_inline struct rq *
context_switch(struct rq *rq, struct task_struct *prev,
               struct task_struct *next, struct rq_flags *rf)
{
    prepare_task_switch(rq, prev, next);
    arch_start_context_switch(prev);

    if (!next->mm) {
        next->active_mm = prev->active_mm;
        ...
    } else {
        switch_mm_irqs_off(prev->active_mm, next->mm, next);
    }

    switch_to(prev, next, prev);      /* arch-specific */
    ...
}
```

`switch_to` saves callee-saved registers and the stack pointer, restores the next task's, and returns in the new context.

---

## 5. EEVDF

The fair class implements **Earliest Eligible Virtual Deadline First**. Key concepts in `kernel/sched/fair.c`:

- `sched_entity` has `vruntime`, `deadline`, `slice`.
- `update_curr_fair()` advances `vruntime` by weighted runtime.
- `pick_task_fair()` picks the eligible entity with the earliest virtual deadline.
- `check_preempt_wakeup_fair()` decides whether a waking task should preempt.

```c
/* conceptual */
vruntime += delta * (NICE_0_LOAD / weight);
deadline  = vruntime + slice / weight;
eligible  = |lag| <= bound;
pick      = min(deadline) among eligible;
```

Tunables: `/proc/sys/kernel/sched_base_slice_ns`, `sched_min_granularity_ns`, `sched_wakeup_granularity_ns`.

> [!note] EEVDF replaced CFS
> CFS picked the minimum `vruntime`; EEVDF adds deadlines so a task's requested slice matters. See `Documentation/scheduler/sched-eevdf.rst`.

---

## 6. `schedule()`

`kernel/sched/core.c:7403`:

```c
asmlinkage __visible void __sched schedule(void)
{
    struct task_struct *tsk = current;

#ifdef CONFIG_RT_MUTEXES
    lockdep_assert(!tsk->sched_rt_mutex);
#endif

    if (!task_is_running(tsk))
        sched_submit_work(tsk);
    __schedule_loop(SM_NONE);
    sched_update_worker(tsk);
}
```

Callers: blocking waits, `cond_resched()`, preemption, explicit yields.

---

## 7. Preemption and tick

- `scheduler_tick()` → `curr->sched_class->task_tick()`.
- `resched_curr(rq)` sets `TIF_NEED_RESCHED`.
- On return to user or `preempt_enable()`, `__schedule()` runs.
- `CONFIG_PREEMPT_DYNAMIC` chooses the model at boot.

---

## 8. Load balancing

- `sched_balance_trigger()` → `rebalance_domains()`.
- Domains: SMT → MC → package → NUMA.
- `find_busiest_group`, `load_balance`, `active_load_balance`.
- `nohz` idle balancing via `nohz_balancer_kick`.

---

## 9. RT and deadline

- RT: `rt.c`, priority 1–99, `rt_rq` per CPU, push/pull for migration.
- Deadline: `deadline.c`, CBS server, `dl_rq` red-black tree by deadline.
- RT throttling: `/proc/sys/kernel/sched_rt_runtime_us`.

---

## 10. Verify

```bash
cat /proc/<pid>/sched
perf sched record -- sleep 1
perf sched latency
bpftrace -e 'tracepoint:sched:sched_switch { printf("%s -> %s\n", args->prev_comm, args->next_comm); }'
```

---

## 11. What to notice

1. The **run queue lock** is per CPU — scalability.
2. `curr` is RCU-annotated for lockless reads.
3. `switch_mm` is separate from `switch_to`.
4. The scheduler is **class-based**; fair is just one policy.
5. EEVDF is a small change in `fair.c` with large behavioural effects.

---

Next: [[05-Memory-Management-Source-Tour]] · Back: [[Source-Analysis-MOC]]
