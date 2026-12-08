---
title: Cheat Sheet
tags: [tooling, reference, cheatsheet]
status: evergreen
---

# 📋 Low-Level Cheat Sheet

## Compile & inspect

```bash
gcc -std=c17 -Wall -Wextra -Wpedantic -O2 -g -o app app.c
gcc -E app.c -o app.i            # preprocess
gcc -S app.c -o app.s            # assembly
gcc -c app.c -o app.o            # object
gcc app.o -o app                 # link
objdump -d -M intel app
readelf -a app
nm -C app
size app
addr2line -e app -f -C 0x1149
pahole -C struct_name app
```

## Debug

```bash
gdb ./app
(gdb) b main
(gdb) run
(gdb) n / s / c / finish
(gdb) p x / p *p
(gdb) watch x
(gdb) bt full
(gdb) info registers
(gdb) x/16xb &buf
(gdb) disassemble /m main
```

## Sanitizers

```bash
gcc -fsanitize=address,undefined -fno-sanitize-recover=all -g app.c
gcc -fsanitize=thread -g app.c -pthread
valgrind --leak-check=full ./app
clang-tidy app.c -- -std=c17
cppcheck --enable=all app.c
```

## Trace

```bash
strace -f -T ./app
ltrace ./app
perf stat ./app
perf record -g ./app && perf report
perf top
bpftrace -e 'tracepoint:syscalls:sys_enter_openat { printf("%s\n", str(args->filename)); }'
```

## Ftrace

```bash
cd /sys/kernel/tracing
echo function_graph > current_tracer
echo do_sys_open > set_graph_function
cat trace
echo 0 > tracing_on
```

## Kernel build

```bash
make defconfig
make menuconfig
make -j$(nproc)
make modules_install
make install
make M=drivers/foo modules
make O=../build defconfig
```

## QEMU

```bash
qemu-system-x86_64 -kernel bzImage -append "console=ttyS0" \
  -nographic -m 2G -smp 2
qemu-system-x86_64 -kernel bzImage -append "console=ttyS0 nokaslr" \
  -nographic -s -S
qemu-img create -f qcow2 disk.qcow2 20G
```

## Kernel source

```bash
rg -n "symbol" path/
make cscope tags
scripts/get_maintainer.pl file.c
scripts/checkpatch.pl --no-tree -f file.c
scripts/bloat-o-meter old new
```

## Syscalls

```bash
strace -e trace=openat,read,write ./app
ausyscall --dump | head
cat /usr/include/asm/unistd_64.h
```

## Performance

```bash
perf stat -e cycles,instructions,cache-misses,branch-misses ./app
perf c2c record ./app && perf c2c report
perf sched latency
cyclictest -m -p 90 -i 1000
```

## Memory

```bash
cat /proc/meminfo
cat /proc/self/maps
cat /proc/self/smaps
pmap -x <pid>
smem -tk
valgrind --tool=massif ./app
```

## Processes

```bash
ps -eo pid,ppid,stat,comm
pstree -p
cat /proc/<pid>/status
cat /proc/<pid>/stack
ls -l /proc/<pid>/ns/
cat /proc/<pid>/sched
```

## ELF

```bash
file app
readelf -h app
readelf -S app
readelf -l app
readelf -s app
readelf -r app
objdump -d -M intel app
LD_DEBUG=libs ./app
LD_PRELOAD=./hook.so ./app
```

## Git (kernel)

```bash
git format-patch -1
git send-email --to=... out/*.patch
git rebase -i HEAD~3
git log --oneline --graph
git blame file.c
```

## Useful files

| Path | Contents |
|---|---|
| `/proc/cpuinfo` | CPU |
| `/proc/meminfo` | memory |
| `/proc/interrupts` | IRQs |
| `/proc/schedstat` | scheduler |
| `/proc/slabinfo` | slab |
| `/proc/zoneinfo` | zones |
| `/proc/vmstat` | VM counters |
| `/proc/net/dev` | net stats |
| `/sys/kernel/tracing` | ftrace |
| `/sys/kernel/debug` | debugfs |

Back: [[Tooling-MOC]]
