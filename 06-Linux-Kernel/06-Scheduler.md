---
title: Scheduler
tags: [kernel, scheduler, eevdf, cfs]
status: evergreen
---

# ⏱️ The Linux Scheduler

> [!abstract] The one idea
> The scheduler picks the next `task_struct` from a per-CPU run queue using **scheduling classes** in priority order. Since 6.6 the fair class implements **EEVDF** (replacing CFS), giving better latency control and fairness.

---

## 1. Scheduling classes

Ordered by priority (`kernel/sched/sched.h`):

| Class | Policy | Use |
|---|---|---|
| `stop` | — | migration, hotplug (highest) |
| `dl` | `SCHED_DEADLINE` | deadline tasks |
| `rt` | `SCHED_FIFO`, `SCHED_RR` | real-time |
| `fair` | `SCHED_NORMAL`, `SCHED_BATCH` | normal tasks (EEVDF) |
| `idle` | `SCHED_IDLE` | lowest |

`DEFINE_SCHED_CLASS(fair)` is at `kernel/sched/fair.c:15910`; `rt` at `rt.c:2605`; `dl` at `deadline.c:3650`; `idle` at `idle.c:585`; `stop` at `stop_task.c:102`.

Each class implements:

```c
struct sched_class {
    void (*enqueue_task)(...);
    void (*dequeue_task)(...);
    void (*yield_task)(...);
    struct task_struct *(*pick_task)(...);
    void (*task_tick)(...);
    void (*switched_to)(...);
    /* ... */
};
```

---

## 2. The run queue

`kernel/sched/sched.h:1162`:

```c
struct rq {
    unsigned int nr_running;
    unsigned long cpu_capacity;
    struct task_struct __rcu *curr;
    struct task_struct *idle;
    u64 nr_switches ____cacheline_aligned;
    raw_spinlock_t __lock;
    struct cfs_rq cfs;
    struct rt_rq rt;
    struct dl_rq dl;
    struct sched_dl_entity fair_server;
    /* ... */
};
```

One `rq` per CPU (`cpu_rq(cpu)`); `this_rq()` for the current CPU. The first fields are cache-line aligned and read without the lock in load balancing.

---

## 3. EEVDF in one paragraph

**Earliest Eligible Virtual Deadline First**:

- Each task has a **virtual runtime** (`vruntime`) advanced by weighted execution time.
- A task is **eligible** if its lag (virtual runtime vs. fair share) is within a bound.
- Each task requests a **slice**; its **virtual deadline** is `vruntime + slice/weight`.
- The scheduler picks the eligible task with the **earliest virtual deadline**.

This gives:
- proportional fairness (weights),
- bounded latency (slice/deadline),
- better control than CFS's pure `vruntime` ordering.

See `kernel/sched/fair.c`, `Documentation/scheduler/sched-eevdf.rst`.

> [!note] CFS vs EEVDF
> CFS always picked the smallest `vruntime`. It was fair but had weak latency guarantees. EEVDF adds deadlines so a task's *requested slice* matters, not just its accumulated runtime.

---

## 4. `__schedule()`

`kernel/sched/core.c:7146`:

```c
static void __sched notrace __schedule(int sched_mode)
{
    struct task_struct *prev, *next;
    struct rq *rq = cpu_rq(smp_processor_id());
    prev = rq->curr;

    local_irq_disable();
    rcu_note_context_switch(preempt);
    rq_lock(rq, &rf);
    update_rq_clock(rq);

    next = pick_next_task(rq, &rf);     /* class order */
    if (likely(prev != next)) {
        rq->nr_switches++;
        rq->curr = next;
        context_switch(rq, prev, next);  /* kernel/sched/core.c:5488 */
    }
    rq_unlock(rq, &rf);
    local_irq_enable();
}
```

`pick_next_task()` (`core.c:6259`) walks the classes from highest to lowest priority.

`context_switch()` (`core.c:5488`) calls `switch_mm()` (address space) and `switch_to()` (registers/stack).

---

## 5. `schedule()`

`kernel/sched/core.c:7403`:

```c
asmlinkage __visible void __sched schedule(void)
{
    struct task_struct *tsk = current;
    if (!task_is_running(tsk))
        sched_submit_work(tsk);
    __schedule_loop(SM_NONE);
    sched_update_worker(tsk);
}
```

Callers: blocking syscalls, mutex/semaphore waits, `cond_resched()`, preemption points, explicit `schedule()`.

> [!warning] Never call `schedule()` while holding a spinlock or with preemption disabled
> It will trigger `BUG: scheduling while atomic`. Use `might_sleep()` annotations to catch this.

---

## 6. Preemption

| Config | Kernel preemption |
|---|---|
| `PREEMPT_NONE` | only at explicit points |
| `PREEMPT_VOLUNTARY` | `cond_resched()` points |
| `PREEMPT` | almost anywhere |
| `PREEMPT_RT` | threaded IRQs, sleeping spinlocks, full RT |
| `PREEMPT_DYNAMIC` | choose at boot (`preempt=`) |

Preemption points: `preempt_enable()`, return from IRQ, `cond_resched()`. `need_resched()` is checked on return to user space and on preempt enable.

---

## 7. Load balancing

- **Periodic** (`sched_balance_trigger`) and **idle** balancing.
- **Domains**: SMT → MC → package → NUMA (`sched_domains`).
- **Misfit tasks** migrate to bigger cores on asymmetric systems.
- **NUMA balancing** migrates pages/tasks for locality.
- **Work stealing** by idle CPUs.

Tunables: `/proc/sys/kernel/sched_*`, cgroup `cpu.weight`, `cpu.max`.

---

## 8. Real-time and deadline

### `SCHED_FIFO` / `SCHED_RR`
Priorities 1–99 (higher wins). FIFO runs until it blocks or yields; RR has a timeslice. Can starve everything else — use with care.

```c
struct sched_param sp = { .sched_priority = 50 };
sched_setscheduler(0, SCHED_FIFO, &sp);
```

### `SCHED_DEADLINE`
Runtime/period/deadline per task, using a CBS server.

```c
struct sched_attr attr = {
    .size = sizeof attr,
    .sched_policy = SCHED_DEADLINE,
    .sched_runtime  = 10 * 1000 * 1000,   /* 10 ms */
    .sched_deadline = 30 * 1000 * 1000,   /* 30 ms */
    .sched_period   = 30 * 1000 * 1000,
};
syscall(SYS_sched_setattr, 0, &attr, 0);
```

RT throttling (`/proc/sys/kernel/sched_rt_runtime_us`) prevents RT from using 100% CPU.

---

## 9. Nice, affinity and cgroups

```bash
nice -n 10 ./prog
taskset -c 0-3 ./prog
chrt -f 50 ./prog
```

| Interface | Effect |
|---|---|
| `nice` (−20…19) | fair-class weight |
| `sched_setaffinity` | CPU mask |
| `sched_setattr` | policy, priority, deadline |
| cgroup `cpu.weight` | proportional share |
| cgroup `cpu.max` | bandwidth cap |
| `SCHED_IDLE` | only when idle |

---

## 10. Measuring

```bash
perf sched record -- sleep 2
perf sched latency
perf sched map
cyclictest -m -p 90 -i 1000
cat /proc/schedstat
cat /proc/<pid>/sched
```

`/proc/<pid>/sched` exposes `se.sum_exec_runtime`, `se.vruntime`, `nr_switches`, etc.

---

## 11. Exercises

1. Read `__schedule` and list the steps from `rq_lock` to `context_switch`.
2. Explain the class priority order.
3. Trace `pick_next_task_fair` in `fair.c`.
4. Measure wakeup latency with `cyclictest` under load.
5. Create an RT task and observe throttling.
6. Compare `nice` vs cgroup `cpu.weight`.

---

Next: [[07-Memory-Management]] · Back: [[Kernel-MOC]]
