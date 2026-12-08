---
title: Scheduling Theory
tags: [os, scheduling]
status: evergreen
---

# ⏱️ Scheduling Theory

> [!abstract] The one idea
> A scheduler is an **online algorithm** that picks which runnable task gets the CPU. Every policy optimises some metrics at the expense of others; Linux's EEVDF is a latency-fair compromise.

---

## 1. Metrics

| Metric | Definition | Optimise |
|---|---|---|
| CPU utilisation | busy time / total | max |
| Throughput | tasks completed / time | max |
| Turnaround | completion − arrival | min |
| Waiting time | time in ready queue | min |
| Response time | first run − arrival | min |
| Fairness | equal share for equal weight | max |
| Predictability | variance of latency | min |
| Energy | joules per task | min |

> [!warning] You can't optimise everything
> Minimising response time (run short jobs first) can starve long jobs. Minimising turnaround conflicts with interactivity. The workload decides.

---

## 2. Workload models

| Model | Assumes | Used for |
|---|---|---|
| Batch | no interaction, throughput matters | HPC, build farms |
| Interactive | short bursts, response matters | desktops |
| Real-time | deadlines | audio, control, robotics |
| Mixed | both | general-purpose Linux |

---

## 3. Classic algorithms

### FCFS (First Come, First Served)
Run to completion in arrival order. Simple, **convoy effect**: one long job delays everyone.

### SJF (Shortest Job First)
Pick the shortest job. Optimal average waiting time, but requires knowing burst length and can starve long jobs.

### SRTF (Shortest Remaining Time First)
Preemptive SJF. Optimal average turnaround; still starves.

### Round Robin (RR)
Each task gets a quantum $q$. Good response time; overhead from context switches. $q$ too small → overhead; too large → FCFS.

### Priority
Highest priority runs. Starvation → **aging** (increase priority over time).

### Multilevel Feedback Queue (MLFQ)
Multiple queues with different quanta; tasks move between them based on behaviour. Approximates SJF for short jobs while keeping interactivity. Used by Windows/macOS historically.

### Lottery / stride
Random or deterministic proportional-share. Simple fairness; probabilistic.

### Completely Fair Scheduler (CFS)
Linux's scheduler from 2.6.23 to 6.5. Tracks **virtual runtime** `vruntime`; always picks the smallest. Weighted by nice value.

$$vruntime_i \mathrel{+}= \Delta \cdot \frac{N \cdot \text{weight}_0}{\text{weight}_i}$$

### EEVDF (Earliest Eligible Virtual Deadline First)
Linux 6.6+ (replacing CFS). Adds a **virtual deadline**: each task requests a slice; the scheduler picks the eligible task with the earliest deadline. Better latency control and fairness.

```
virtual time = weighted fair clock
eligibility  = lag within bounds
pick         = min virtual deadline among eligible
```

See [[06-Scheduler]] and [[04-Scheduler-Source-Tour]].

---

## 4. Real-time scheduling

| Policy | Idea | Linux |
|---|---|---|
| Rate Monotonic (RM) | shorter period → higher priority | `SCHED_FIFO`/`SCHED_RR` with priorities |
| Earliest Deadline First (EDF) | earliest deadline first | `SCHED_DEADLINE` |
| Slack stealing | use idle time for soft RT | — |

**Utilisation bound** for RM: $U = \sum C_i/T_i \le n(2^{1/n}-1)$, which → $\ln 2 \approx 0.693$ as $n \to \infty$. EDF can reach $U \le 1$ for periodic tasks.

Linux `SCHED_DEADLINE` uses a CBS (constant bandwidth server): runtime/period/deadline.

---

## 5. Multiprocessor scheduling

- **Per-CPU run queues** for scalability (no global lock).
- **Load balancing** via periodic/dynamic balancing.
- **Affinity** — keep tasks on the same CPU for cache warmth (`sched_setaffinity`).
- **NUMA** — prefer local memory; migrate pages (`NUMA balancing`).
- **SMT** — sibling threads share execution units.
- **big.LITTLE / P/E cores** — capacity-aware placement (`schedutil`, `EAS`).
- **Work stealing** — idle CPUs pull tasks.

See `kernel/sched/topology.c`, `kernel/sched/fair.c`.

---

## 6. Preemption models

| Config | Behaviour |
|---|---|
| `PREEMPT_NONE` | no kernel preemption (throughput) |
| `PREEMPT_VOLUNTARY` | explicit preemption points |
| `PREEMPT` | full kernel preemption (low latency) |
| `PREEMPT_RT` | real-time, threaded IRQs, sleeping spinlocks |

`PREEMPT_DYNAMIC` (default in many distros) chooses at boot via `preempt=`.

---

## 7. Scheduling and the rest of the kernel

| Interaction | Effect |
|---|---|
| Scheduler tick | `CONFIG_HZ`, tickless idle |
| `sched_yield()` | give up CPU (often a mistake) |
| nice values | −20 (high) … 19 (low) |
| cgroups | per-group CPU shares (`cpu.weight`) |
| `SCHED_IDLE` | only when nothing else runs |
| priority inversion | RT task waits on lock held by low-prio task |

---

## 8. Worked example

Three tasks, all arrive at 0, quantum 4:

| Task | Burst | Priority |
|---|---:|---:|
| A | 10 | 2 |
| B | 4 | 1 |
| C | 2 | 3 |

**FCFS:** A(0–10), B(10–14), C(14–16) → avg turnaround 10.
**SJF:** C(0–2), B(2–6), A(6–16) → avg turnaround 7.3.
**RR q=4:** A(0–4), B(4–8 done), C(8–10 done), A(10–16) → avg turnaround 8.

> [!example] The point
> SJF wins on average but requires foresight. RR gives better response. Real schedulers approximate both.

---

## 9. Exercises

1. Compute average waiting time for FCFS/SJF/RR on a given set.
2. Simulate MLFQ with three queues.
3. Derive the RM utilisation bound for $n=2,3,\infty$.
4. Explain why `sched_yield()` is usually wrong.
5. Read `kernel/sched/fair.c` and find the EEVDF deadline calculation.
6. Measure scheduling latency with `cyclictest`.

---

Next: [[04-Memory-Management-Theory]] · Back: [[OS-Theory-MOC]]
