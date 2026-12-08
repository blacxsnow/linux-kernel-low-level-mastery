---
title: Processes and Threads
tags: [os, processes, threads]
status: evergreen
---

# 🧬 Processes and Threads

> [!abstract] The one idea
> A **process** is an address space plus one or more threads. A **thread** is a schedulable execution context (registers + stack). Linux implements both with the same object: `task_struct`.

---

## 1. Definitions

| Term | Owns | Shares |
|---|---|---|
| Process | address space, fds, credentials, signal handlers | nothing by default |
| Thread | registers, stack, TLS, scheduling state | address space, fds, signals, cwd |
| Task (Linux) | `task_struct` | depends on `clone()` flags |

In Linux, a thread is just a task created with `CLONE_VM | CLONE_FS | CLONE_FILES | CLONE_SIGHAND | CLONE_THREAD`. There is no separate "thread" type.

---

## 2. Process states

```mermaid
stateDiagram-v2
    [*] --> New
    New --> Ready: admit
    Ready --> Running: dispatch
    Running --> Ready: preempt
    Running --> Blocked: wait (I/O, lock)
    Blocked --> Ready: wake
    Running --> Zombie: exit
    Zombie --> [*]: wait
```

Linux states (`task_struct.__state`):

| State | Meaning |
|---|---|
| `TASK_RUNNING` | running or runnable |
| `TASK_INTERRUPTIBLE` | sleeping, wakeable by signal |
| `TASK_UNINTERRUPTIBLE` | sleeping, not wakeable by signal (D state) |
| `__TASK_STOPPED` | stopped (SIGSTOP) |
| `EXIT_ZOMBIE` | exited, waiting for parent |
| `EXIT_DEAD` | being reaped |

---

## 3. The process control block

Linux's PCB is `struct task_struct` (`include/linux/sched.h:835`). It contains:

```c
struct task_struct {
    struct thread_info thread_info;
    unsigned int __state;
    void *stack;
    pid_t pid, tgid;
    struct mm_struct *mm, *active_mm;
    struct files_struct *files;
    struct fs_struct *fs;
    struct signal_struct *signal;
    struct sighand_struct *sighand;
    struct nsproxy *nsproxy;
    struct cred *cred;
    struct sched_entity se;     /* CFS/EEVDF */
    struct sched_rt_entity rt;
    struct sched_dl_entity dl;
    struct list_head tasks;
    struct list_head children, sibling;
    /* ... ~700 more fields ... */
};
```

It is allocated from the `task_struct` slab, with the kernel stack (`thread_info`) attached or separate depending on config.

---

## 4. `fork`, `clone`, `exec`, `exit`

```c
pid_t pid = fork();          /* duplicate process */
if (pid == 0) {
    execl("/bin/ls", "ls", NULL);   /* replace image */
    _exit(127);
}
waitpid(pid, &status, 0);
```

| Syscall | Effect |
|---|---|
| `fork` | new address space (COW), new PID |
| `vfork` | share address space until exec (deprecated) |
| `clone` | fine-grained sharing flags |
| `clone3` | extensible struct-based clone |
| `execve` | replace address space and image |
| `exit` | terminate task, leave zombie |
| `wait4` | reap child, get status |

`fork` is implemented by `copy_process()` (`kernel/fork.c:2031`), which copies/duplicates mm, files, signal handlers, namespaces, and credentials according to flags.

> [!tip] `fork` is cheap because of COW
> Pages are shared read-only; only written pages are copied. See [[05-Virtual-Memory-and-MMU]].

---

## 5. Context switch

A context switch saves the current task's registers and switches to another:

```
__schedule()
  → context_switch()
    → switch_mm()      (if address space changes)
    → switch_to()      (save/restore callee-saved regs, stack)
```

- Cost: ~1–10 µs, plus TLB/cache effects.
- Kernel threads have no `mm`; they borrow `active_mm`.
- `switch_to` is architecture-specific (`arch/x86/include/asm/switch_to.h`).

Scheduler details: [[06-Scheduler]].

---

## 6. Threads and TLS

- Each thread has its own stack and **thread-local storage**.
- x86-64 TLS uses `fs` base (user) via `arch_prctl(ARCH_SET_FS)`.
- `pthread_self()` reads from TLS.
- The kernel's per-CPU data uses `gs` base.

```c
__thread int counter;        /* GCC TLS */
_Thread_local int c2;        /* C11 */
```

---

## 7. Signals

Signals are asynchronous notifications:

```c
signal(SIGINT, handler);
kill(pid, SIGTERM);
```

| Signal | Default |
|---|---|
| `SIGKILL` | terminate (uncatchable) |
| `SIGSTOP` | stop (uncatchable) |
| `SIGSEGV` | core dump |
| `SIGCHLD` | ignore (usually) |
| `SIGALRM` | terminate |

Handlers run on the thread's stack (or an alternate `sigaltstack`), asynchronously. Only async-signal-safe functions are allowed in handlers.

---

## 8. Process groups, sessions, jobs

- **Process group** — for job control (`setpgid`, `kill(-pgid, sig)`).
- **Session** — a login session; controlling terminal.
- **Orphaned process group** — reparented to `init`/`subreaper`.

```bash
ps -eo pid,ppid,pgid,sid,stat,comm
```

---

## 9. Namespaces and containers

A container is not a kernel object; it's a process (or tree) with namespaces and cgroups:

| Namespace | Isolates |
|---|---|
| PID | process IDs |
| Mount | filesystem view |
| Network | interfaces, routes, ports |
| UTS | hostname |
| IPC | SysV IPC, POSIX MQ |
| User | UIDs/GIDs, capabilities |
| cgroup | cgroup view |
| Time | clock offsets |

See [[15-IPC-Namespaces-and-Cgroups]].

---

## 10. Exercises

1. Print PID, PPID, TID, PGID for a process and its threads.
2. Fork 3 children; print each PID and exit status.
3. Use `clone` with `CLONE_VM` and observe shared memory.
4. Measure fork+exec cost with `perf stat`.
5. Explain zombie processes and how to reap them.
6. Read `copy_process()` and list five things it copies.

---

Next: [[03-Scheduling-Theory]] · Back: [[OS-Theory-MOC]]
