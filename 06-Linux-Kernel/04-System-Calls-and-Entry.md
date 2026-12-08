---
title: System Calls and Entry
tags: [kernel, syscalls, entry, x86]
status: evergreen
---

# 🚪 System Calls and Entry

> [!abstract] The one idea
> A syscall is a **controlled privilege transition**. The CPU jumps to a fixed entry point, the kernel saves user state, validates arguments, dispatches through a table, and returns a result or negative errno.

---

## 1. The contract

| Item | x86-64 |
|---|---|
| Instruction | `syscall` |
| Syscall number | `rax` |
| Args | `rdi`, `rsi`, `rdx`, `r10`, `r8`, `r9` |
| Return | `rax` (negative errno on error) |
| Clobbered by CPU | `rcx` (return RIP), `r11` (RFLAGS) |
| Entry point | `entry_SYSCALL_64` |
| Table | `sys_call_table[]` |

Linux 7.3 has roughly **450 syscalls** on x86-64. The authoritative list is `arch/x86/entry/syscalls/syscall_64.tbl`.

```
0   common  read            sys_read
1   common  write           sys_write
2   common  open            sys_open
59  64      execve          sys_execve
60  common  exit            sys_exit
257 common  openat          sys_openat
322 64      execveat        sys_execveat
435 common  clone3          sys_clone3
```

---

## 2. Entry in assembly

`arch/x86/entry/entry_64.S:87`:

```asm
SYM_CODE_START(entry_SYSCALL_64)
    swapgs
    mov    %rsp, PER_CPU_VAR(cpu_tss_rw + TSS_sp2)
    SWITCH_TO_KERNEL_CR3 scratch_reg=%rsp
    mov    PER_CPU_VAR(cpu_current_top_of_stack), %rsp
    pushq  $__USER_DS
    pushq  PER_CPU_VAR(cpu_tss_rw + TSS_sp2)
    pushq  %r11                 # RFLAGS
    pushq  $__USER_CS
    pushq  %rcx                 # return RIP
    pushq  %rax                 # syscall number
    ...
    call   do_syscall_64
    ...
    sysretq
SYM_CODE_END(entry_SYSCALL_64)
```

What happens:
1. `swapgs` swaps the `gs` base to kernel per-CPU data.
2. Switch to the kernel page table (KPTI).
3. Switch to the kernel stack.
4. Push user `SS`, `RSP`, `RFLAGS`, `CS`, `RIP`.
5. Save general registers into `pt_regs`.
6. Call `do_syscall_64(regs, nr)`.
7. On return, restore and `sysretq` (or `iretq` if slow path).

---

## 3. C dispatch

`arch/x86/entry/syscall_64.c:84`:

```c
__visible noinstr bool do_syscall_64(struct pt_regs *regs, long nr)
{
    if (likely(syscall_enter_from_user_mode_randomize_stack(regs, &nr))) {
        instrumentation_begin();
        if (unlikely(!do_syscall_x64(regs, nr))) {
            if (!do_syscall_x32(regs, nr) && nr != -1L)
                regs->ax = -ENOSYS;
        }
        instrumentation_end();
    }
    syscall_exit_to_user_mode(regs);
    ...
}
```

`do_syscall_x64()` indexes `sys_call_table[]` and calls the function with the `pt_regs`-decoded arguments. The table is generated from the `.tbl` file at build time.

---

## 4. Defining a syscall

```c
SYSCALL_DEFINE3(my_syscall, int, a, unsigned long, b, void __user *, ptr)
{
    if (a < 0)
        return -EINVAL;
    if (!access_ok(ptr, b))
        return -EFAULT;

    void *kbuf = kmalloc(b, GFP_KERNEL);
    if (!kbuf)
        return -ENOMEM;

    if (copy_from_user(kbuf, ptr, b)) {
        kfree(kbuf);
        return -EFAULT;
    }
    /* ... */
    kfree(kbuf);
    return 0;
}
```

Macros: `SYSCALL_DEFINE0` … `SYSCALL_DEFINE6` (`include/linux/syscalls.h`).

Rules:
- Validate **everything** from user space.
- Use `copy_from_user`/`copy_to_user`; never dereference `__user` pointers.
- Check lengths and multiplication overflow (`array_size`, `struct_size`).
- Return `0` or positive on success, negative errno on failure.
- Don't expose kernel pointers.

---

## 5. `pt_regs`

```c
struct pt_regs {
    unsigned long r15, r14, r13, r12, rbp, rbx;
    unsigned long r11, r10, r9, r8, rax, rcx, rdx, rsi, rdi;
    unsigned long orig_ax;
    unsigned long rip, cs, eflags, rsp, ss;
};
```

`orig_ax` holds the original syscall number (useful for tracing/restart). `regs->ax` is the return value.

---

## 6. `copy_from_user` and SMAP

```c
unsigned long copy_from_user(void *to, const void __user *from, unsigned long n);
unsigned long copy_to_user(void __user *to, const void *from, unsigned long n);
```

- Return the number of bytes **not** copied (0 = success).
- Internally: `access_ok()`, then `stac`/`clac` around the copy for SMAP.
- May fault; handle gracefully.
- On failure, zero the destination to avoid leaking kernel data.

> [!warning] TOCTOU
> User memory can change between check and use. Copy into kernel memory once, then validate the copy. Never `access_ok` then dereference later.

---

## 7. Error convention

| Layer | Success | Failure |
|---|---|---|
| Kernel internal | `0` or pointer | negative `-errno` |
| Syscall wrapper | `rax` = result | `rax` = `-errno` |
| libc | result | `-1`, `errno` set |

Example: `open()` returns `-ENOENT` (`-2`) in `rax`; glibc converts to `-1` and sets `errno = ENOENT`.

---

## 8. vDSO

Some syscalls are fast-pathed in user space via the **vDSO**:

- `clock_gettime`, `gettimeofday`, `getcpu`, `time`
- Mapped read-only into every process.
- Reads a kernel-maintained time page; no privilege transition.

```bash
ldd /bin/ls | grep vdso
cat /proc/self/maps | grep vdso
```

Kernel: `arch/x86/entry/vdso/`.

---

## 9. seccomp and tracing hooks

Before dispatch, the syscall passes through:

1. **seccomp** filter (if installed).
2. **ptrace** stops (if traced).
3. **audit** hooks.
4. **LSM** hooks.
5. **ftrace/perf** tracepoints (`sys_enter`, `sys_exit`).

This is why syscall overhead is higher than a function call and why filters can reject calls before they run.

---

## 10. 32-bit compat and x32

- `CONFIG_IA32_EMULATION` handles 32-bit binaries via `entry_INT80_compat` / `do_int80_emulation`.
- `CONFIG_X86_X32` supports the x32 ABI (32-bit pointers, 64-bit registers).
- Different tables: `syscall_32.tbl`, x32 entries marked `x32`.

---

## 11. Restart and `-ERESTARTSYS`

If a signal arrives during a blocking syscall:

- The kernel may return `-ERESTARTSYS` (internal), and the syscall is restarted after the handler if `SA_RESTART`.
- User space sees `EINTR` when restart is not possible.

```c
while (read(...) < 0 && errno == EINTR) ;
```

---

## 12. Tracing a syscall

```bash
strace -T -e trace=openat,read,write ./prog
perf trace -e syscalls:sys_enter_openat ./prog
bpftrace -e 'tracepoint:syscalls:sys_enter_openat { printf("%s\n", str(args->filename)); }'
```

---

## 13. Exercises

1. Add a `SYSCALL_DEFINE0(hello)` that prints and returns 42; wire it into the table.
2. Trace `openat` end-to-end with `bpftrace`.
3. Write a program that calls `syscall(SYS_write, ...)` directly.
4. Read `entry_SYSCALL_64` and list every saved register.
5. Explain why `r10` is used instead of `rcx`.
6. Find the vDSO mapping and time a `clock_gettime` call.

---

Next: [[05-Processes-Fork-Exec-Exit]] · Back: [[Kernel-MOC]]
