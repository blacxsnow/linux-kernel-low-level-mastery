---
title: Tracing, perf and eBPF
tags: [kernel, tracing, perf, ebpf, observability]
status: evergreen
---

# 🔬 Tracing, perf and eBPF

> [!abstract] The one idea
> The kernel can observe itself. **ftrace** traces functions, **perf** samples hardware/software events, and **eBPF** runs sandboxed programs on kernel events. Together they are the modern debugging toolkit.

---

## 1. ftrace

Mounted at `/sys/kernel/tracing` (or `/sys/kernel/debug/tracing`).

```bash
cd /sys/kernel/tracing
cat available_tracers
echo function > current_tracer
echo do_sys_open > set_ftrace_filter
echo 1 > tracing_on
cat trace
echo 0 > tracing_on
```

| Tracer | Shows |
|---|---|
| `function` | function calls |
| `function_graph` | call graph with durations |
| `irqsoff` | IRQ-disabled latency |
| `preemptoff` | preemption-disabled latency |
| `wakeup` | scheduling latency |
| `hwlat` | hardware latency |
| `mmiotrace` | MMIO |

### tracepoints

```bash
echo 1 > events/sched/sched_switch/enable
cat trace
```

Tracepoints are static, low-overhead hooks defined with `TRACE_EVENT()`.

### kprobes / uprobes

```bash
echo 'p:myprobe do_sys_open' > kprobe_events
echo 1 > events/kprobes/myprobe/enable
```

Dynamic probes at kernel (kprobe) or user (uprobe) addresses.

---

## 2. perf

```bash
perf stat -e cycles,instructions,cache-misses ./prog
perf record -g ./prog
perf report
perf top
perf annotate
perf sched latency
perf trace -e openat,read ./prog
```

| Subcommand | Use |
|---|---|
| `stat` | counters |
| `record`/`report` | sampling profile |
| `top` | live profile |
| `trace` | syscalls |
| `sched` | scheduler latency |
| `c2c` | false sharing |
| `mem` | memory access |
| `lock` | lock contention |
| `script` | custom analysis |

Events come from PMU, tracepoints, kprobes, uprobes, and software counters. `perf list` enumerates them.

---

## 3. eBPF overview

eBPF programs are **verified**, **JIT-compiled** bytecode attached to hooks:

| Hook | Program type |
|---|---|
| kprobe/kretprobe | `BPF_PROG_TYPE_KPROBE` |
| tracepoint | `TRACEPOINT` |
| perf event | `PERF_EVENT` |
| XDP | `XDP` |
| tc | `SCHED_CLS`/`SCHED_ACT` |
| socket filter | `SOCKET_FILTER` |
| cgroup | `CGROUP_SKB`/`CGROUP_SOCK` |
| LSM | `LSM` |
| tracing | `TRACING` |
| struct_ops | `STRUCT_OPS` |

Programs run in a restricted VM with a **verifier** (`kernel/bpf/verifier.c`, 21,831 lines) that proves memory safety, bounded loops, and type correctness.

---

## 4. The bpf() syscall

```c
int fd = bpf(BPF_PROG_LOAD, &attr, sizeof attr);
int map = bpf(BPF_MAP_CREATE, &attr, sizeof attr);
bpf(BPF_MAP_UPDATE_ELEM, &attr, sizeof attr);
bpf(BPF_PROG_ATTACH, &attr, sizeof attr);
```

| Command | Purpose |
|---|---|
| `BPF_MAP_CREATE` | create a map |
| `BPF_PROG_LOAD` | load + verify + JIT |
| `BPF_PROG_ATTACH` | attach to hook |
| `BPF_MAP_LOOKUP_ELEM` | read map |
| `BPF_MAP_UPDATE_ELEM` | write map |
| `BPF_BTF_LOAD` | load BTF |
| `BPF_LINK_CREATE` | create link |

Requires `CAP_BPF`/`CAP_SYS_ADMIN` (or unprivileged BPF if enabled).

---

## 5. Maps

| Type | Use |
|---|---|
| `HASH` | key/value |
| `ARRAY` | indexed |
| `PERCPU_HASH`/`PERCPU_ARRAY` | no lock contention |
| `RINGBUF` | events to user space |
| `STACK_TRACE` | stack traces |
| `LRU_HASH` | bounded cache |
| `PROG_ARRAY` | tail calls |
| `DEVMAP`/`CPUMAP` | XDP redirect |
| `STRUCT_OPS` | kernel structs |

---

## 6. BTF and CO-RE

**BTF** (BPF Type Format) describes kernel types. **CO-RE** (Compile Once, Run Everywhere) relocates field accesses at load time, so a program works across kernel versions.

```bash
bpftool btf dump file /sys/kernel/btf/vmlinux format c | head
```

`vmlinux.h` is generated from BTF; libbpf handles relocations.

---

## 7. bpftrace

High-level tracing language:

```bash
# count syscalls by process
bpftrace -e 'tracepoint:syscalls:sys_enter_* { @[comm] = count(); }'

# latency of vfs_read
bpftrace -e 'kprobe:vfs_read { @start[tid] = nsecs; }
             kretprobe:vfs_read /@start[tid]/ {
                 @us = hist((nsecs - @start[tid]) / 1000); delete(@start[tid]); }'

# open paths
bpftrace -e 'tracepoint:syscalls:sys_enter_openat { printf("%s %s\n", comm, str(args->filename)); }'
```

Built on libbpf + BCC/CO-RE.

---

## 8. Writing a BPF program (libbpf)

```c
// prog.bpf.c
#include <linux/bpf.h>
#include <bpf/bpf_helpers.h>

struct { __uint(type, BPF_MAP_TYPE_HASH); __type(key, u32); __type(value, u64);
         __uint(max_entries, 1024); } counts SEC(".maps");

SEC("tracepoint/syscalls/sys_enter_openat")
int on_openat(void *ctx)
{
    u32 pid = bpf_get_current_pid_tgid() >> 32;
    u64 *v = bpf_map_lookup_elem(&counts, &pid);
    if (v) __sync_fetch_and_add(v, 1);
    else { u64 one = 1; bpf_map_update_elem(&counts, &pid, &one, BPF_ANY); }
    return 0;
}
char LICENSE[] SEC("license") = "GPL";
```

Build with `clang -target bpf`, load with libbpf.

---

## 9. Safety and limits

- Verifier rejects invalid memory access, unbounded loops (older kernels), and bad helpers.
- Instruction limit (1M verified instructions), stack 512 bytes.
- No arbitrary kernel calls; only helpers.
- Spectre mitigations for BPF.
- Unprivileged BPF is often disabled (`kernel.unprivileged_bpf_disabled`).

> [!warning] eBPF is powerful
> A privileged BPF program can read kernel memory and modify behaviour. Treat `CAP_BPF` as root-equivalent.

---

## 10. Exercises

1. Trace `do_sys_open` with ftrace and function_graph.
2. Profile a program with `perf record` and annotate the hot loop.
3. Write a bpftrace one-liner for syscall counts.
4. Build a libbpf program that counts `vfs_read` calls per PID.
5. Dump BTF and find `struct task_struct`.
6. Measure syscall latency with a kprobe/kretprobe pair.

---

Next: [[18-io_uring]] · Back: [[Kernel-MOC]]
