---
title: Lab 04 — Syscalls From Scratch
tags: [lab, syscalls, assembly]
status: evergreen
difficulty: intermediate
time: 90 min
---

# 🧪 Lab 04 — Syscalls From Scratch

> [!abstract] Goal
> Call the kernel without libc: write, getpid, exit — in inline assembly and a pure `.S` file. Then trace them.

**Theory:** [[04-System-Calls-and-Entry]], [[02-x86-64-Registers-and-Instructions]]

---

## Step 1 — `syscall()` from libc

```c
#include <unistd.h>
#include <sys/syscall.h>

int main(void) {
    const char msg[] = "hello from syscall\n";
    syscall(SYS_write, 1, msg, sizeof msg - 1);
    return 0;
}
```

`strace ./a.out` shows exactly `write(1, ..., 19)`.

---

## Step 2 — Inline assembly

```c
static long my_write(int fd, const void *buf, unsigned long n)
{
    long ret;
    __asm__ volatile (
        "syscall"
        : "=a"(ret)
        : "a"(1L),          /* SYS_write */
          "D"(fd), "S"(buf), "d"(n)
        : "rcx", "r11", "memory"
    );
    return ret;
}

int main(void) {
    const char msg[] = "inline asm\n";
    my_write(1, msg, sizeof msg - 1);
    return 0;
}
```

**Question 1:** Why clobber `rcx` and `r11`?

## Step 3 — Pure assembly

```asm
.global _start
.text
_start:
    mov $1, %rax          # SYS_write
    mov $1, %rdi          # stdout
    lea msg(%rip), %rsi
    mov $len, %rdx
    syscall

    mov $39, %rax         # SYS_getpid
    syscall
    # rax = pid

    mov $60, %rax         # SYS_exit
    xor %rdi, %rdi
    syscall

.section .rodata
msg: .ascii "raw asm\n"
.equ len, . - msg
```

```bash
as -o raw.o raw.s
ld -o raw raw.o
strace ./raw
```

**Question 2:** What are the three syscalls in order?

## Step 4 — Negative errno

```c
long r = syscall(SYS_openat, AT_FDCWD, "/does/not/exist", O_RDONLY);
printf("ret=%ld errno=%d\n", r, errno);
```

**Question 3:** What does the raw syscall return? What does glibc do with it?

## Step 5 — Bad pointer

```c
syscall(SYS_write, 1, (void *)0xdeadbeef, 10);
```

**Question 4:** What does the kernel return? Why not crash?

## Step 6 — Trace and count

```bash
strace -c ./raw
perf trace -e write,getpid ./raw
```

**Question 5:** How many syscalls does your program make? Any from the loader?

## Step 7 — seccomp (bonus)

Write a filter that allows only `write`, `exit`, `exit_group`.

```c
struct sock_filter f[] = { /* see 16-Security-Subsystems */ };
prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0);
prctl(PR_SET_SECCOMP, SECCOMP_MODE_FILTER, &(struct sock_fprog){4, f});
syscall(SYS_getpid);   /* should fail with EPERM */
```

---

## Deliverable

Both versions (inline asm + `.S`), `strace` output, and answers.

## Stretch

- Implement `read` and echo stdin to stdout.
- Use `clone` syscall directly.
- Inspect `pt_regs` with gdb at `do_syscall_64` in QEMU.

---

Next: [[Lab-05-Fork-and-Exec]]
