---
title: Syscall Path Walkthrough
tags: [source, syscalls, entry, openat, read]
status: evergreen
---

# 🚪 Syscall Path Walkthrough — 7.3.8

> [!abstract] Two traces
> `openat("/etc/hostname")` and `read(fd, buf, n)`, from the `syscall` instruction to the return value.

All line numbers from Linux 7.3.8.

---

## 1. Entry

`arch/x86/entry/entry_64.S:87`:

```asm
SYM_CODE_START(entry_SYSCALL_64)
    swapgs
    mov    %rsp, PER_CPU_VAR(cpu_tss_rw + TSS_sp2)
    SWITCH_TO_KERNEL_CR3 scratch_reg=%rsp
    mov    PER_CPU_VAR(cpu_current_top_of_stack), %rsp
    pushq  $__USER_DS
    pushq  PER_CPU_VAR(cpu_tss_rw + TSS_sp2)
    pushq  %r11
    pushq  $__USER_CS
    pushq  %rcx
    pushq  %rax
    ...
    call   do_syscall_64
    ...
    sysretq
SYM_CODE_END(entry_SYSCALL_64)
```

`do_syscall_64()` (`arch/x86/entry/syscall_64.c:84`):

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

`do_syscall_x64()` indexes `sys_call_table[]` (generated from `arch/x86/entry/syscalls/syscall_64.tbl`).

---

## 2. `openat`

### Table

```
257 common openat sys_openat
```

### Chain

```
sys_openat
  → do_sys_openat2              fs/open.c:1409
    → getname_flags             copy path from user
    → do_filp_open
      → path_openat             fs/namei.c:4985
        → link_path_walk        fs/namei.c:2584
          → walk_component      fs/namei.c:2271
            → lookup_fast (RCU) or lookup_slow
              → dentry cache or inode->i_op->lookup
        → open_last_lookups     fs/namei.c:4739
          → vfs_open
            → file->f_op->open
    → fd_install                install fd in files_struct
```

### Key excerpt

`fs/open.c:1409` (abridged):

```c
static int do_sys_openat2(int dfd, const char __user *filename,
                          struct open_how *how)
{
    struct open_flags op;
    int fd = build_open_flags(how, &op);
    struct filename *tmp;

    if (fd)
        return fd;

    tmp = getname(filename);
    if (IS_ERR(tmp))
        return PTR_ERR(tmp);

    fd = do_filp_open(dfd, tmp, &op);
    if (fd >= 0)
        fd_install(fd, ...);
    putname(tmp);
    return fd;
}
```

### Notes

| Aspect | Detail |
|---|---|
| Copy from user | `getname_flags()` copies the path into kernel memory |
| Locks | `inode->i_rwsem` (shared), RCU for dcache fast path |
| Can sleep | yes (I/O, allocation) |
| Error | `ERR_PTR(-ENOENT)`, `-EACCES`, `-ELOOP`, `-ENAMETOOLONG` |
| Return | fd (≥0) or negative errno |

> [!tip] RCU-walk vs ref-walk
> Cached components are resolved under `rcu_read_lock()` without taking `i_rwsem`. If a lookup needs to sleep or create a dentry, it falls back to ref-walk.

---

## 3. `read`

### Chain

```
sys_read
  → ksys_read
    → vfs_read                    fs/read_write.c:556
      → file->f_op->read_iter
        → ext4_file_read_iter
          → generic_file_read_iter
            → filemap_read
              → page cache hit: copy to user
              → miss: readahead → submit_bio
      → copy_to_user
```

### Excerpt

`fs/read_write.c:556` (abridged):

```c
ssize_t vfs_read(struct file *file, char __user *buf, size_t count, loff_t *pos)
{
    ssize_t ret;

    if (!(file->f_mode & FMODE_READ))
        return -EBADF;
    if (!(file->f_mode & FMODE_CAN_READ))
        return -EINVAL;
    if (unlikely(!access_ok(buf, count)))
        return -EFAULT;

    ret = rw_verify_area(READ, file, pos, count);
    if (ret)
        return ret;

    if (file->f_op->read)
        ret = file->f_op->read(file, buf, count, pos);
    else if (file->f_op->read_iter)
        ret = new_sync_read(file, buf, count, pos);
    else
        ret = -EINVAL;
    return ret;
}
```

`vfs_write` is at `fs/read_write.c:669`.

### Notes

| Aspect | Detail |
|---|---|
| Copy to user | `copy_to_user()` at the end |
| Locks | inode `i_rwsem` (for some paths), folio lock |
| Can sleep | yes |
| Partial read | possible; loop in user space |
| Return | bytes read (0 = EOF) or negative errno |

---

## 4. Return to user

`syscall_exit_to_user_mode()` runs:

1. `exit_to_user_mode_prepare()` — handle signals, resched.
2. `syscall_exit_work()` — tracing, seccomp.
3. Restore registers.
4. `sysretq` (fast) or `iretq` (slow path).

The return value is in `regs->ax`.

---

## 5. vDSO shortcut

`clock_gettime`, `gettimeofday`, `getcpu`, and `time` are served by the **vDSO** without a syscall:

```bash
cat /proc/self/maps | grep vdso
```

Kernel: `arch/x86/entry/vdso/`. This is why `clock_gettime` is ~20 ns while `read` is ~1 µs.

---

## 6. Verify

```bash
strace -T -e trace=openat,read,write cat /etc/hostname
sudo bpftrace -e 'kprobe:do_sys_open { printf("%s\n", str(arg1)); }'
sudo bpftrace -e 'kprobe:vfs_read { @start[tid]=nsecs; }
                  kretprobe:vfs_read /@start[tid]/ {
                      @us = hist((nsecs-@start[tid])/1000); delete(@start[tid]); }'
```

---

## 7. What to notice

1. The **entry is assembly**; everything after is C.
2. User pointers are **never dereferenced**; they are copied.
3. `file->f_op` is the **polymorphism** point.
4. The syscall can **sleep** at many points.
5. Errors are **negative errno** in the kernel; libc maps to `-1` + `errno`.

---

Next: [[04-Scheduler-Source-Tour]] · Back: [[Source-Analysis-MOC]]
