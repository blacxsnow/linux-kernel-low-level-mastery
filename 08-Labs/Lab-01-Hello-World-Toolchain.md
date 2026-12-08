---
title: Lab 01 — Hello World Toolchain
tags: [lab, c, tooling]
status: evergreen
difficulty: beginner
time: 45 min
---

# 🧪 Lab 01 — Hello World Toolchain

> [!abstract] Goal
> See every stage between source and running process: preprocess, compile, assemble, link, load, syscall.

**Theory:** [[01-Your-First-C-Program]], [[02-ELF-and-Linking]]

---

## Step 1 — Write

```c
/* hello.c */
#include <stdio.h>
int main(void) { printf("hello, machine\n"); return 0; }
```

## Step 2 — Four stages

```bash
gcc -E hello.c -o hello.i
gcc -S hello.c -o hello.s
gcc -c hello.c -o hello.o
gcc hello.o -o hello
```

Inspect:

```bash
wc -l hello.i hello.s
cat hello.s
file hello.o hello
readelf -h hello.o
```

**Question 1:** How many lines did preprocessing add?

## Step 3 — Compare optimisation

```bash
gcc -O0 -S hello.c -o hello-O0.s
gcc -O2 -S hello.c -o hello-O2.s
diff -u hello-O0.s hello-O2.s
```

**Question 2:** What did `-O2` remove? Why is `printf` gone?

## Step 4 — Disassemble

```bash
objdump -d -M intel hello | sed -n '/<main>:/,+15p'
```

Identify: the string load, the call to `puts@plt`, the return value, `ret`.

## Step 5 — Trace the syscalls

```bash
strace ./hello
```

Expected tail:

```
write(1, "hello, machine\n", 15) = 15
exit_group(0)                     = ?
```

**Question 3:** Why `write` and not `printf`?

## Step 6 — Debug

```bash
gcc -g -O0 hello.c -o hello
gdb ./hello
(gdb) break main
(gdb) run
(gdb) info registers rdi rsi rdx
(gdb) disassemble /m main
(gdb) next
(gdb) next
(gdb) print $rax
```

**Question 4:** What is in `rdi` at the `call puts`?

## Step 7 — Static vs dynamic

```bash
gcc -static hello.c -o hello-static
file hello-static
ldd hello hello-static
size hello hello-static
```

**Question 5:** Why is the static binary ~100× larger?

## Step 8 — Break it

Remove `#include <stdio.h>` and compile with `-std=c17 -Wall`.

**Question 6:** What warning/error do you get? Why does it still link on some systems?

---

## Deliverable

A [[Lab-Report]] containing:

- the four intermediate files and their sizes
- the annotated `main` disassembly
- the `strace` output
- answers to Q1–Q6

## Stretch

- Compile with `-O2 -fno-builtin` and compare.
- Build a PIE and non-PIE binary; compare `readelf -h`.
- Use `LD_PRELOAD` to intercept `puts`.

---

Next: [[Lab-02-Pointers-and-Memory-Layout]]
