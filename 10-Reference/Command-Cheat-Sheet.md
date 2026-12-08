---
title: Command Cheat Sheet
tags: [reference, commands, shell]
status: evergreen
---

# ⌨️ Command Cheat Sheet

## System info

```bash
uname -a
lscpu
lsmem
lsblk
lspci -nn
lsusb
cat /proc/cpuinfo
cat /proc/meminfo
cat /proc/version
cat /etc/os-release
```

## Processes

```bash
ps -eo pid,ppid,stat,comm
pstree -p
top -H
htop
pidstat 1
cat /proc/<pid>/status
cat /proc/<pid>/stack
cat /proc/<pid>/wchan
cat /proc/<pid>/sched
ls -l /proc/<pid>/fd
cat /proc/<pid>/maps
```

## Memory

```bash
free -h
vmstat 1
cat /proc/meminfo
cat /proc/zoneinfo
cat /proc/buddyinfo
cat /proc/slabinfo
slabtop
pmap -x <pid>
smem -tk
numastat
cat /proc/<pid>/smaps_rollup
```

## I/O

```bash
iostat -x 1
iotop
cat /proc/diskstats
cat /proc/<pid>/io
lsof -p <pid>
fuser -v /path
filefrag -v file
df -hT
mount | column -t
findmnt
```

## Network

```bash
ip addr
ip route
ip neigh
ss -tulpen
ss -ti
nstat -az
cat /proc/net/dev
cat /proc/net/softnet_stat
ethtool -S eth0
ethtool -k eth0
tcpdump -i any -nn
nft list ruleset
conntrack -L
```

## Kernel

```bash
uname -r
cat /proc/cmdline
dmesg -T
dmesg -w
cat /proc/sys/kernel/tainted
lsmod
modinfo module
cat /proc/modules
cat /proc/kallsyms | grep symbol
cat /sys/module/<mod>/parameters/*
sysctl -a
sysctl -w net.ipv4.ip_forward=1
```

## Tracing

```bash
strace -f -T -e trace=openat,read ./app
ltrace ./app
perf stat ./app
perf top
perf record -g ./app && perf report
perf sched latency
perf c2c record ./app && perf c2c report
bpftrace -e 'tracepoint:syscalls:sys_enter_openat { printf("%s\n", str(args->filename)); }'
bpftool prog list
bpftool map list
```

## ftrace

```bash
cd /sys/kernel/tracing
echo function_graph > current_tracer
echo do_sys_open > set_graph_function
echo 1 > tracing_on
cat trace
echo 0 > tracing_on
```

## Debug

```bash
gdb ./app
(gdb) b main / r / n / s / c / finish
(gdb) p x / p *p / p &x
(gdb) watch x
(gdb) bt full
(gdb) info registers
(gdb) x/16xb &buf
(gdb) disassemble /m main
(gdb) thread apply all bt
valgrind --leak-check=full ./app
rr record ./app && rr replay
coredumpctl list && coredumpctl gdb
```

## Build

```bash
gcc -std=c17 -Wall -Wextra -O2 -g app.c -o app
gcc -E app.c -o app.i
gcc -S app.c -o app.s
gcc -c app.c -o app.o
gcc -fsanitize=address,undefined -g app.c -o app
make -j$(nproc)
cmake -S . -B build && cmake --build build -j
```

## Inspect binaries

```bash
file app
size app
nm -C app
readelf -h app
readelf -S app
readelf -l app
readelf -r app
objdump -d -M intel app
objdump -S app
addr2line -e app -f -C 0x1149
pahole -C struct_name app
strings -a app
```

## Kernel build

```bash
make defconfig
make menuconfig
make -j$(nproc)
make modules_install
make install
make M=drivers/foo modules
make O=../build -j$(nproc)
make cscope tags
make htmldocs
make C=1
scripts/checkpatch.pl -f file.c
scripts/get_maintainer.pl file.c
scripts/bloat-o-meter old new
```

## QEMU

```bash
qemu-system-x86_64 -kernel bzImage -append "console=ttyS0" \
  -nographic -m 2G -smp 2
qemu-system-x86_64 -kernel bzImage -append "console=ttyS0 nokaslr" \
  -nographic -s -S
qemu-img create -f qcow2 disk.qcow2 20G
qemu-img snapshot -c snap disk.qcow2
```

## Namespaces / containers

```bash
unshare --pid --fork --mount-proc bash
unshare -Ur bash
ls -l /proc/self/ns/
nsenter -t <pid> -n ip addr
cat /proc/<pid>/cgroup
mkdir /sys/fs/cgroup/demo
echo 100M > /sys/fs/cgroup/demo/memory.max
```

## Git

```bash
git log --oneline --graph
git blame file.c
git format-patch -1
git send-email --to=... out/*.patch
git rebase -i HEAD~3
git bisect start / good / bad
```

## SysRq

```bash
echo t > /proc/sysrq-trigger   # task list
echo m > /proc/sysrq-trigger   # memory info
echo w > /proc/sysrq-trigger   # blocked tasks
echo c > /proc/sysrq-trigger   # crash (VM only)
```

> [!warning] SysRq `c` crashes the machine
> Only use in a VM or when you need a controlled crash dump.

Back: [[Reference-MOC]]
