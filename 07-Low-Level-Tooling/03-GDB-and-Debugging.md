---
title: GDB and Debugging
tags: [tooling, gdb, debugging]
status: evergreen
---

# 🐛 GDB and Debugging

> [!abstract] The one idea
> A debugger lets you **stop time**: inspect state, step, change values, and watch memory. GDB is the standard for C/C++ and the kernel.

---

## 1. Basics

```bash
gcc -g -O0 app.c -o app
gdb ./app
```

```gdb
(gdb) run
(gdb) break main
(gdb) next          # step over
(gdb) step          # step into
(gdb) finish        # run to return
(gdb) continue
(gdb) print x
(gdb) print *p
(gdb) info locals
(gdb) backtrace
(gdb) frame 1
(gdb) list
(gdb) quit
```

---

## 2. Breakpoints

```gdb
break main
break file.c:42
break function if x > 10       # conditional
tbreak file.c:42               # temporary
rbreak regex                   # regex on functions
info breakpoints
delete 2
disable 2
```

Hardware breakpoints (limited, no code modification):

```gdb
hbreak *0x4005a0
```

---

## 3. Watchpoints

```gdb
watch x              # write to x
rwatch x             # read x
awatch x             # read/write
watch -l *(int*)0x... 
```

Watchpoints are invaluable for "who changed this?" bugs.

---

## 4. Inspecting memory and types

```gdb
x/16xb &buf          # 16 hex bytes
x/4dw &arr           # 4 decimal words
x/s str              # string
p sizeof(struct foo)
p &((struct foo*)0)->member    # offsetof
ptype struct foo
info registers
info frame
```

---

## 5. Core dumps

```bash
ulimit -c unlimited
echo '/tmp/core.%p' | sudo tee /proc/sys/kernel/core_pattern
./crash
gdb ./crash /tmp/core.1234
(gdb) bt full
```

`coredumpctl` (systemd) manages dumps:

```bash
coredumpctl list
coredumpctl gdb <pid>
```

---

## 6. Multi-thread debugging

```gdb
info threads
thread 2
thread apply all bt
set scheduler-locking on
```

---

## 7. Reverse debugging

`rr` records execution and replays:

```bash
rr record ./app
rr replay
(gdb) reverse-continue
(gdb) reverse-step
```

GDB also supports `record`/`reverse-continue` natively (slow).

---

## 8. Pretty printers

- **pwndbg**, **gef**, **peda** add heap inspection, registers, and exploit helpers.
- `libstdc++` printers for STL containers.
- `pahole` for struct layout.

```bash
gdb -ex "set pagination off" -ex "run" --args ./app arg1
```

---

## 9. Kernel debugging

### QEMU + gdb

```bash
qemu-system-x86_64 -kernel bzImage -append "console=ttyS0 nokaslr" \
  -nographic -s -S
gdb vmlinux
(gdb) target remote :1234
(gdb) b start_kernel
(gdb) c
```

Load kernel gdb helpers:

```gdb
source vmlinux-gdb.py
lx-symbols
lx-lsmod
lx-dmesg
```

### KGDB

```bash
# kernel cmdline: kgdboc=ttyS0,115200 kgdbwait
gdb vmlinux
(gdb) target remote /dev/ttyS0
```

### Crash utility

```bash
crash vmlinux /proc/kcore
crash> bt
crash> ps
crash> struct task_struct ffff...
```

---

## 10. Debugging techniques

| Bug | Technique |
|---|---|
| Segfault | core dump + `bt full` |
| Memory corruption | watchpoint, ASan, valgrind |
| Race | TSan, `rr`, KCSAN |
| Leak | valgrind, ASan LSan |
| Hang | `gdb -p`, `thread apply all bt` |
| Wrong value | conditional breakpoint, watchpoint |
| Heisenbug | `rr`, logging, sanitizers |

> [!tip] Compile with `-g3` for macros
> `-g3` includes macro definitions, so `p MACRO` works in gdb.

---

## 11. Exercises

1. Debug a segfault from a core dump.
2. Set a watchpoint on a corrupted variable.
3. Debug a deadlock with `thread apply all bt`.
4. Use `rr` to reverse a crash.
5. Boot a kernel in QEMU and break at `do_sys_open`.
6. Inspect a `struct task_struct` in a crash dump.

---

Next: [[04-Objdump-NM-Readelf]] · Back: [[Tooling-MOC]]
