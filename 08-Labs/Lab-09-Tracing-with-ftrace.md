---
title: Lab 09 — Tracing with ftrace
tags: [lab, ftrace, tracing, kernel]
status: evergreen
difficulty: intermediate
time: 90 min
---

# 🧪 Lab 09 — Tracing with ftrace

> [!abstract] Goal
> Use ftrace to see what the kernel actually does during a syscall, measure latency, and probe arguments.

**Theory:** [[17-Tracing-Perf-and-eBPF]], [[05-Perf-and-Ftrace]]

---

## Step 1 — Mount tracefs

```bash
sudo mount -t tracefs nodev /sys/kernel/tracing 2>/dev/null || true
cd /sys/kernel/tracing
ls
cat available_tracers
```

## Step 2 — Function tracer

```bash
echo 0 > tracing_on
echo function > current_tracer
echo 'do_sys_open*' > set_ftrace_filter
echo 1 > tracing_on
cat /etc/hostname > /dev/null
echo 0 > tracing_on
cat trace
```

**Question 1:** Which functions appear? In what order?

## Step 3 — Function graph

```bash
echo function_graph > current_tracer
echo do_sys_open > set_graph_function
echo 1 > tracing_on
cat /etc/hostname > /dev/null
echo 0 > tracing_on
cat trace
```

**Question 2:** What is the total duration? Which child dominates?

## Step 4 — Tracepoints

```bash
echo nop > current_tracer
echo 1 > events/sched/sched_switch/enable
echo 1 > events/syscalls/sys_enter_openat/enable
echo 1 > tracing_on
cat /etc/hostname > /dev/null
echo 0 > tracing_on
cat trace | head -40
```

**Question 3:** Which fields does `sched_switch` record?

## Step 5 — kprobe with arguments

```bash
echo 'p:myopen do_sys_open path=+0(%di):string flags=%si' > kprobe_events
echo 1 > events/kprobes/myopen/enable
echo 1 > tracing_on
cat /etc/hostname > /dev/null
echo 0 > tracing_on
cat trace
echo '-:myopen' > kprobe_events
```

**Question 4:** What is the first argument of `do_sys_open`? Why the `+0()` syntax?

## Step 6 — Latency tracer

```bash
echo irqsoff > current_tracer
echo 1 > options/latency-format
cat trace
```

**Question 5:** What is the maximum IRQ-off latency? Which function caused it?

## Step 7 — perf integration

```bash
perf record -g -e cycles -- sleep 1
perf report --stdio | head -30
```

**Question 6:** Which kernel functions appear in the profile?

## Step 8 — trace-cmd / kernelshark (optional)

```bash
sudo trace-cmd record -p function_graph -l do_sys_open cat /etc/hostname
trace-cmd report | head
```

---

## Deliverable

Trace excerpts, latency numbers, and answers.

## Stretch

- Trace `kmalloc` and `kfree` during a `cat`.
- Measure wakeup latency with the `wakeup` tracer.
- Use `perf probe` to add a dynamic probe without tracefs.

---

Next: [[Lab-10-eBPF-Observer]]
