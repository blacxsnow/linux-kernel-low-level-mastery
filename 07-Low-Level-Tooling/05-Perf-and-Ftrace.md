---
title: Perf and Ftrace
tags: [tooling, perf, ftrace, profiling]
status: evergreen
---

# 📈 Perf and Ftrace

> [!abstract] The one idea
> `perf` answers "where is time going?" with hardware/software counters and sampling. `ftrace` answers "what code ran?" with function and event tracing. Use both.

---

## 1. `perf stat`

```bash
perf stat ./app
perf stat -e cycles,instructions,cache-misses,branch-misses ./app
perf stat -e task-clock,context-switches,page-faults ./app
perf stat -r 5 ./app          # repeat, report variance
perf stat -a sleep 1          # system-wide
```

Key metrics:

| Metric | Meaning |
|---|---|
| `cycles` | CPU cycles |
| `instructions` | retired instructions |
| IPC | instructions/cycles |
| `cache-misses` | LLC misses |
| `branch-misses` | mispredictions |
| `context-switches` | scheduler activity |
| `page-faults` | memory faults |

---

## 2. `perf record` / `report`

```bash
perf record -g ./app
perf report
perf record -F 999 -g -- ./app
perf record -e cycles:u -g ./app
```

`-g` captures call graphs (frame pointers or DWARF). `perf report` shows a histogram; `perf annotate` shows instructions with samples.

```bash
perf annotate --stdio
perf report --stdio --sort comm,dso,symbol
```

---

## 3. `perf top`

```bash
sudo perf top
sudo perf top -e cache-misses
sudo perf top -p <pid>
```

Live system-wide profile. Great for "what is the kernel doing right now?"

---

## 4. Subcommands

| Command | Use |
|---|---|
| `perf sched latency` | scheduling latency |
| `perf sched map` | CPU timeline |
| `perf c2c` | false sharing |
| `perf mem` | memory access profile |
| `perf lock` | lock contention |
| `perf trace` | syscalls |
| `perf diff` | compare profiles |
| `perf script` | raw samples |
| `perf probe` | dynamic probes |
| `perf kmem` | slab |
| `perf stat -M` | metric groups |

---

## 5. `ftrace` setup

```bash
mount -t tracefs nodev /sys/kernel/tracing   # if needed
cd /sys/kernel/tracing
cat available_tracers
cat available_filter_functions | head
```

### Function tracer

```bash
echo function > current_tracer
echo 'do_sys_open*' > set_ftrace_filter
echo 1 > tracing_on
# ... trigger ...
echo 0 > tracing_on
cat trace
```

### Function graph

```bash
echo function_graph > current_tracer
echo do_sys_open > set_graph_function
cat trace
```

Shows call tree with durations — excellent for latency.

### Tracepoints

```bash
echo 1 > events/sched/sched_switch/enable
echo 1 > events/syscalls/sys_enter_openat/enable
cat trace_pipe
```

### Latency tracers

```bash
echo irqsoff > current_tracer
echo 1 > options/latency-format
cat trace
```

| Tracer | Measures |
|---|---|
| `irqsoff` | IRQ-disabled time |
| `preemptoff` | preemption-disabled |
| `wakeup` | wakeup latency |
| `hwlat` | hardware latency |
| `osnoise` | OS noise |

---

## 6. kprobes and uprobes

```bash
echo 'p:myopen do_sys_open path=+0(%di):string' > kprobe_events
echo 1 > events/kprobes/myopen/enable
cat trace
echo '-:myopen' > kprobe_events
```

```bash
echo 'p:myfunc /usr/bin/app:0x1234' > uprobe_events
```

---

## 7. perf + BPF

```bash
perf record -e cycles -g --call-graph dwarf ./app
bpftrace -e 'profile:hz:99 { @[kstack] = count(); }'
```

`perf` can run BPF programs for custom metrics.

---

## 8. Reading a profile

1. Look at **self** vs **children**.
2. Identify the hottest symbol.
3. Check IPC and cache misses.
4. Annotate the hot instructions.
5. Correlate with source.
6. Change one thing; re-measure.

> [!warning] Sampling bias
> `perf` samples; very short functions may be missed. Use `-F` higher, or `perf record -e cycles:u`. Skid can misattribute.

---

## 9. Flame graphs

```bash
perf script | stackcollapse-perf.pl | flamegraph.pl > out.svg
```

Or `perf report --header-only`, `speedscope`. Flame graphs show where stacks spend time; width = frequency.

---

## 10. Exercises

1. Measure IPC for a compute loop vs a pointer chase.
2. Record and annotate a hot function.
3. Use `perf sched latency` under load.
4. Trace `do_sys_open` with function_graph.
5. Write a kprobe that logs arguments.
6. Generate a flame graph.

---

Next: [[06-Sanitizers-and-Static-Analysis]] · Back: [[Tooling-MOC]]
