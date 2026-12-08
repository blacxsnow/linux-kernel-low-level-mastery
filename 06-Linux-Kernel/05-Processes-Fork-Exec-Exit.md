---
title: Processes, Fork, Exec and Exit
tags: [kernel, process, fork, exec]
status: evergreen
---

# 🧬 Processes: Fork, Exec, Exit

> [!abstract] The one idea
> Linux creates processes by **cloning** a task (`copy_process`), replaces their image with **exec**, and tears them down with **exit**. Every field in `task_struct` has a copy/clear policy.

---

## 1. `task_struct`

`include/linux/sched.h:835`. Selected fields:

```c
struct task_struct {
    struct thread_info thread_info;
    unsigned int __state;
    void *stack;
    refcount_t usage;
    unsigned int flags;
    pid_t pid, tgid;
    struct task_struct __rcu *parent;
    struct list_head children, sibling;
    struct list_head tasks;              /* global task list */
    struct mm_struct *mm, *active_mm;
    struct files_struct *files;
    struct fs_struct *fs;
    struct signal_struct *signal;
    struct sighand_struct *sighand;
    struct nsproxy *nsproxy;
    const struct cred *cred;
    struct sched_entity se;              /* fair class */
    struct sched_rt_entity rt;           /* RT class */
    struct sched_dl_entity dl;           /* deadline class */
    struct thread_struct thread;         /* arch-specific (registers) */
    /* ... ~700 fields ... */
};
```

`pid` is the thread ID; `tgid` is the thread-group ID (what userspace calls the PID). For the main thread, `pid == tgid`.

---

## 2. `clone` flags decide what is shared

| Flag | Shares |
|---|---|
| `CLONE_VM` | address space |
| `CLONE_FS` | cwd, root, umask |
| `CLONE_FILES` | file descriptor table |
| `CLONE_SIGHAND` | signal handlers |
| `CLONE_THREAD` | thread group (same tgid) |
| `CLONE_NEWPID` | new PID namespace |
| `CLONE_NEWNET` | new network namespace |
| `CLONE_NEWNS` | new mount namespace |
| `CLONE_NEWUSER` | new user namespace |

`fork()` = `clone(SIGCHLD)` (copy everything).
`pthread_create()` = `clone(CLONE_VM|CLONE_FS|CLONE_FILES|CLONE_SIGHAND|CLONE_THREAD|...)`.
A container = `clone` with several `CLONE_NEW*`.

---

## 3. `copy_process()`

`kernel/fork.c:2031`:

```c
__latent_entropy struct task_struct *copy_process(
        struct pid *pid, int trace, int node,
        struct kernel_clone_args *args)
{
    const u64 clone_flags = args->flags;
    struct task_struct *p;
    ...
    p = dup_task_struct(current, node);       /* copy task_struct + stack */
    ...
    retval = copy_creds(p, clone_flags);
    retval = copy_mm(clone_flags, p);         /* mm or shared */
    retval = copy_files(clone_flags, p);
    retval = copy_fs(clone_flags, p);
    retval = copy_sighand(clone_flags, p);
    retval = copy_signal(clone_flags, p);
    retval = copy_namespaces(clone_flags, p);
    ...
    wake_up_new_task(p);
    return p;
}
```

Order matters (error unwinding). `dup_task_struct` copies the parent's `task_struct` and allocates a new kernel stack.

---

## 4. `kernel_clone()` and syscalls

`kernel/fork.c:2749`:

```c
pid_t kernel_clone(struct kernel_clone_args *args)
{
    u64 clone_flags = args->flags;
    struct task_struct *p;
    ...
    p = copy_process(NULL, 0, NUMA_NO_NODE, args);
    ...
    wake_up_new_task(p);
    return pid_vnr(task_pid(p));
}
```

Syscalls:
- `sys_fork` → `kernel_clone` with `SIGCHLD`
- `sys_vfork` → `CLONE_VM | CLONE_VFORK | SIGCHLD`
- `sys_clone` / `sys_clone3` → flags from user
- `kernel_thread` → `CLONE_FS | CLONE_FILES`

---

## 5. `execve`

`do_execveat_common()` (`fs/exec.c:1900`) → `bprm_execve()` → `exec_binprm()` → format handler.

For ELF: `load_elf_binary()` (`fs/binfmt_elf.c:829`):

1. Validate the ELF header.
2. Read program headers.
3. Create a new `mm_struct` (`begin_new_exec`, `fs/exec.c:1136`).
4. Map PT_LOAD segments (`elf_map`).
5. Set up the stack with `argc`, `argv`, `envp`, auxv.
6. Set the entry point in `regs->ip`.
7. Flush old mm, install new credentials, close CLOEXEC fds.

After exec, the old image is gone; the PID stays the same.

> [!warning] exec can fail after partial setup
> `begin_new_exec` is the point of no return. Before it, failures return to the old image; after it, the process is committed.

---

## 6. The ELF loader

```
ELF header → e_entry (entry point)
PT_INTERP → dynamic linker (/lib64/ld-linux-x86-64.so.2)
PT_LOAD  → text/data segments
PT_GNU_STACK → NX stack
PT_NOTE  → build-id, ABI tag
```

`readelf -h -l ./prog` shows all of this. See [[02-ELF-and-Linking]].

---

## 7. Exit

`do_exit()` (`kernel/exit.c:906`):

1. Set `PF_EXITING`.
2. Release `mm`, files, fs, semaphores, timers.
3. Send `SIGCHLD` to parent.
4. Reparent children to `init`/subreaper.
5. Set state `EXIT_ZOMBIE`.
6. Call `schedule()` — never returns.

The task remains a **zombie** until the parent calls `wait*()`, which reaps it and frees the `task_struct`.

```c
pid_t w = waitpid(pid, &status, 0);
if (WIFEXITED(status)) printf("exit %d\n", WEXITSTATUS(status));
if (WIFSIGNALED(status)) printf("signal %d\n", WTERMSIG(status));
```

`do_wait()` is at `kernel/exit.c:1722`.

---

## 8. Orphans and subreapers

If the parent dies first, children are reparented to `init` (PID 1) or to a **subreaper** (`prctl(PR_SET_CHILD_SUBREAPER)`). Container runtimes use subreapers to reap orphans.

---

## 9. Namespaces at clone time

`copy_namespaces()` creates or shares `nsproxy` objects: PID, mount, net, IPC, UTS, user, cgroup, time. This is the foundation of containers ([[15-IPC-Namespaces-and-Cgroups]]).

---

## 10. Exercises

1. Trace `fork` + `execve` + `exit_group` with `strace -f`.
2. Print `pid`, `tgid`, `ppid` from `/proc/self/status`.
3. Create a thread with raw `clone(CLONE_VM|CLONE_THREAD|...)`.
4. Read `copy_process` and list the copy functions in order.
5. Explain why `vfork` is dangerous.
6. Create a zombie and reap it.

---

Next: [[06-Scheduler]] · Back: [[Kernel-MOC]]
