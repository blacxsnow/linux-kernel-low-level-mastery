---
title: Interrupts and Timers
tags: [kernel, irq, timers, softirq, workqueue]
status: evergreen
---

# ⏰ Interrupts and Timers

> [!abstract] The one idea
> Interrupts are **hardware events** handled in a strict top-half/bottom-half split. Timers are software events driven by the clock. Both feed the scheduler and RCU, so latency and locking rules are critical.

---

## 1. IRQ descriptors

Each IRQ line has a `struct irq_desc`:

```c
struct irq_desc {
    struct irq_common_data irq_common_data;
    struct irq_data irq_data;
    irq_flow_handler_t handle_irq;
    struct irqaction *action;       /* handlers */
    unsigned int status_use_accessors;
    /* ... */
};
```

`request_irq()` registers an `irqaction`:

```c
int request_irq(unsigned int irq, irq_handler_t handler,
                unsigned long flags, const char *name, void *dev);
```

Flags: `IRQF_SHARED`, `IRQF_ONESHOT`, `IRQF_TRIGGER_*`, `IRQF_NO_THREAD`.

`/proc/interrupts` lists IRQs, counts, and controllers.

---

## 2. Flow handlers

Generic IRQ layer (`kernel/irq/`) handles controller differences:

| Flow | Use |
|---|---|
| `handle_level_irq` | level-triggered |
| `handle_edge_irq` | edge-triggered |
| `handle_fasteoi_irq` | modern (GIC, MSI) |
| `handle_simple_irq` | no controller (virtual) |
| `handle_percpu_irq` | per-CPU |

The handler acknowledges the controller, calls the action, and may mask/unmask.

---

## 3. Top half vs bottom half

| Context | Can sleep? | Typical work |
|---|---|---|
| Hard IRQ (top half) | no | ack device, read status, queue work |
| Softirq | no | network RX/TX, timers, RCU |
| Tasklet | no | legacy deferred work |
| Workqueue | yes | blocking work, file I/O |
| Threaded IRQ | yes | most modern drivers |

```c
static irqreturn_t hard(int irq, void *dev)
{
    /* ack, capture timestamp, disable device IRQ */
    return IRQ_WAKE_THREAD;
}
static irqreturn_t thread(int irq, void *dev)
{
    /* process data, may sleep */
    return IRQ_HANDLED;
}
request_threaded_irq(irq, hard, thread, IRQF_ONESHOT, "mydev", dev);
```

---

## 4. Softirqs

Ten static softirqs (`include/linux/interrupt.h`):

```
HI_SOFTIRQ, TIMER_SOFTIRQ, NET_TX_SOFTIRQ, NET_RX_SOFTIRQ,
BLOCK_SOFTIRQ, IRQ_POLL_SOFTIRQ, TASKLET_SOFTIRQ,
SCHED_SOFTIRQ, HRTIMER_SOFTIRQ, RCU_SOFTIRQ
```

- Raised by `raise_softirq()`.
- Run on IRQ exit or by `ksoftirqd`.
- Cannot sleep; can starve user space; `MAX_SOFTIRQ_TIME` bounds a pass.

---

## 5. Workqueues

```c
struct work_struct work;
INIT_WORK(&work, fn);
schedule_work(&work);              /* system_wq */

struct workqueue_struct *wq = alloc_workqueue("mywq", WQ_UNBOUND, 0);
queue_work(wq, &work);
flush_workqueue(wq);
destroy_workqueue(wq);
```

Runs in process context (kworker), can sleep, is schedulable. `WQ_HIGHPRI`, `WQ_MEM_RECLAIM`, `WQ_UNBOUND` control behaviour.

---

## 6. Timers

### Legacy timers
`struct timer_list`, `timer_setup()`, `add_timer()`, `mod_timer()`. Run in softirq context; cannot sleep.

```c
struct timer_list t;
timer_setup(&t, callback, 0);
mod_timer(&t, jiffies + HZ);
```

### hrtimers
High-resolution timers, nanosecond granularity, red-black tree per CPU.

```c
struct hrtimer hr;
hrtimer_init(&hr, CLOCK_MONOTONIC, HRTIMER_MODE_REL);
hr.function = cb;
hrtimer_start(&hr, ns_to_ktime(1000000), HRTIMER_MODE_REL);
```

Used by `nanosleep`, `timerfd`, POSIX timers, scheduler tick.

### Tickless
`CONFIG_NO_HZ_IDLE` / `CONFIG_NO_HZ_FULL` stop the periodic tick when idle or when a CPU runs a single task, saving power.

---

## 7. Clocks

| Clock | Meaning |
|---|---|
| `CLOCK_REALTIME` | wall clock (can jump) |
| `CLOCK_MONOTONIC` | monotonic since boot |
| `CLOCK_BOOTTIME` | includes suspend |
| `CLOCK_PROCESS_CPUTIME_ID` | per-process CPU |
| `CLOCK_THREAD_CPUTIME_ID` | per-thread CPU |
| `CLOCK_TAI` | atomic time |

Sources: TSC (x86), HPET, ACPI PM, ARM arch timer. `clocksource` picks the best; `timekeeping` maintains the base.

---

## 8. Jiffies and HZ

`HZ` is the tick frequency (100, 250, 1000, or 100/250/300/1000 depending on arch). `jiffies` counts ticks; wraps after ~497 days at 1000 Hz (use `time_after`, `time_before`).

```c
if (time_after(jiffies, deadline)) { ... }
msleep(100);
usleep_range(1000, 2000);
```

> [!warning] Don't use `jiffies` for long durations
> Use `ktime_t`/`hrtimer` for precision and to avoid wrap bugs.

---

## 9. Interrupt affinity and isolation

```bash
cat /proc/interrupts
echo 2 > /proc/irq/42/smp_affinity
```

- Pin IRQs to CPUs to keep cache locality.
- `isolcpus=` and `nohz_full=` isolate CPUs for RT.
- `irqbalance` distributes IRQs (disable for RT).

---

## 10. RCU and interrupts

- `rcu_read_lock()` disables preemption (in non-preemptible RCU), not IRQs.
- `rcu_read_lock_bh()` disables bottom halves.
- `synchronize_rcu()` waits for grace periods; it can sleep.
- Softirq context can use `rcu_read_lock()`.

See [[11-Locking-RCU-and-Atomics]].

---

## 11. Debugging

| Tool | Use |
|---|---|
| `/proc/interrupts` | counts, affinity |
| `perf top` | IRQ hotspots |
| `ftrace` `irq:*` | latency, handlers |
| `bpftrace` | per-IRQ timing |
| `CONFIG_DEBUG_IRQFLAGS` | IRQ state bugs |
| `CONFIG_PROVE_LOCKING` | lock ordering with IRQs |

```bash
bpftrace -e 'tracepoint:irq:softirq_entry { @[args->vec] = count(); }'
```

---

## 12. Exercises

1. Read `/proc/interrupts`; map IRQs to devices.
2. Write a module with a threaded IRQ handler.
3. Measure softirq time with `perf`.
4. Explain why hard IRQ handlers can't sleep.
5. Create an hrtimer and measure jitter.
6. Pin an IRQ and measure latency.

---

Next: [[11-Locking-RCU-and-Atomics]] · Back: [[Kernel-MOC]]
