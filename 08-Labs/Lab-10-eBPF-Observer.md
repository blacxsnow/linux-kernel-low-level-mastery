---
title: Lab 10 — eBPF Observer
tags: [lab, ebpf, bpftrace, tracing]
status: evergreen
difficulty: advanced
time: 2–3 h
---

# 🧪 Lab 10 — eBPF Observer

> [!abstract] Goal
> Write eBPF observability tools with bpftrace and libbpf: syscall counts, file paths, latency histograms, and a small C loader.

**Theory:** [[17-Tracing-Perf-and-eBPF]]

---

## Step 1 — Check support

```bash
uname -r
bpftool version
bpftrace --version
cat /proc/sys/kernel/unprivileged_bpf_disabled
```

If bpftrace is missing: `sudo dnf install bpftrace` / `sudo apt install bpftrace`.

## Step 2 — Syscall counts by process

```bash
sudo bpftrace -e 'tracepoint:syscalls:sys_enter_* { @[comm] = count(); }'
```

Run for 5 seconds, Ctrl-C. **Question 1:** Which process makes the most syscalls? Why?

## Step 3 — Open paths

```bash
sudo bpftrace -e '
tracepoint:syscalls:sys_enter_openat {
    printf("%-16s %s\n", comm, str(args->filename));
}'
```

**Question 2:** Which function does `openat` use internally? (Check with ftrace.)

## Step 4 — Latency histogram

```bash
sudo bpftrace -e '
kprobe:vfs_read { @start[tid] = nsecs; }
kretprobe:vfs_read /@start[tid]/ {
    @us = hist((nsecs - @start[tid]) / 1000);
    delete(@start[tid]);
}'
```

Run `cat` of a large file in another shell. **Question 3:** What is the p99 latency?

## Step 5 — Per-process bytes

```bash
sudo bpftrace -e '
kretprobe:vfs_read /retval > 0/ {
    @bytes[comm] = sum(retval);
}'
```

**Question 4:** Which process reads the most? Does it match `iotop`?

## Step 6 — libbpf program

```c
// open_count.bpf.c
#include <linux/bpf.h>
#include <bpf/bpf_helpers.h>

struct { __uint(type, BPF_MAP_TYPE_HASH); __type(key, u32);
         __type(value, u64); __uint(max_entries, 1024);
} counts SEC(".maps");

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

Build with the libbpf skeleton (see `tools/testing/selftests/bpf/` for examples).

**Question 5:** Why is `bpf_get_current_pid_tgid() >> 32` the PID?

## Step 7 — Map inspection

```bash
sudo bpftool prog list
sudo bpftool map list
sudo bpftool map dump id <id>
sudo bpftool prog tracelog
```

**Question 6:** What does the verifier reject if you remove the bounds check?

## Step 8 — XDP (optional)

```c
SEC("xdp")
int drop_udp(struct xdp_md *ctx) {
    void *data = (void *)(long)ctx->data;
    void *end  = (void *)(long)ctx->data_end;
    struct ethhdr *eth = data;
    if ((void *)(eth + 1) > end) return XDP_PASS;
    if (eth->h_proto != __constant_htons(ETH_P_IP)) return XDP_PASS;
    struct iphdr *ip = (void *)(eth + 1);
    if ((void *)(ip + 1) > end) return XDP_PASS;
    if (ip->protocol == IPPROTO_UDP) return XDP_DROP;
    return XDP_PASS;
}
```

```bash
sudo ip link set dev eth0 xdp obj drop.o sec xdp
sudo ip link set dev eth0 xdp off
```

> [!warning] XDP on a VM NIC
> Some virtual NICs don't support native XDP; use `xdpgeneric` for testing.

---

## Deliverable

Scripts, output, and answers. Compare bpftrace vs ftrace overhead.

## Stretch

- Build a latency flame graph from BPF stacks.
- Write a `sock_ops` or `cgroup` BPF program.
- Port the BPF program to Rust with `aya`.

---

Next: [[Lab-11-Read-the-Kernel-Source]]
