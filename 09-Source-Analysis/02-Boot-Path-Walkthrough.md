---
title: Boot Path Walkthrough
tags: [source, boot, start_kernel]
status: evergreen
---

# 🚀 Boot Path Walkthrough — 7.3.8

> [!abstract] Trace
> `head_64.S` → `start_kernel()` → `rest_init()` → `kernel_init()` → `execve("/sbin/init")`.

All line numbers are from Linux 7.3.8.

---

## 1. Early assembly

`arch/x86/kernel/head_64.S` sets up:

- initial page tables (`early_top_pgt`)
- long mode
- stack
- jump to `x86_64_start_kernel()`

`arch/x86/kernel/head64.c:310` calls `start_kernel()`.

At this point:
- paging is on
- only the boot CPU runs
- interrupts are disabled
- `init_task` is the current task

---

## 2. `start_kernel()`

`init/main.c:987`:

```c
void start_kernel(void)
{
    char *command_line;
    char *after_dashes;

    set_task_stack_end_magic(&init_task);
    smp_setup_processor_id();
    debug_objects_early_init();
    init_vmlinux_build_id();

    cgroup_init_early();

    local_irq_disable();
    early_boot_irqs_disabled = true;

    boot_cpu_init();
    page_address_init();
    pr_notice("%s", linux_banner);
    setup_arch(&command_line);
    mm_core_init_early();
    jump_label_init();
    static_call_init();
    early_security_init();
    setup_boot_config();
    ...
```

Later in the function (abridged):

```c
    trap_init();
    mm_core_init();
    poking_init();
    ftrace_init();
    early_irq_init();
    init_IRQ();
    tick_init();
    rcu_init();
    init_numa_topology_type();
    ...
    sched_init();
    ...
    rcu_init_tasks_generic();
    time_init();
    ...
    softirq_init();
    ...
    vfs_caches_init();
    ...
    cred_init();
    fork_init();
    ...
    cgroup_init();
    ...
    rest_init();          /* never returns */
```

| Call | Purpose |
|---|---|
| `setup_arch` | parse boot params, memory map, ACPI |
| `mm_core_init` | zones, page allocator, kmem |
| `trap_init` | IDT |
| `sched_init` | run queues, init_task |
| `rcu_init` | RCU |
| `vfs_caches_init` | dentry/inode caches |
| `fork_init` | task_struct cache |
| `cgroup_init` | cgroups |
| `rest_init` | first tasks |

> [!important] `__init` memory
> Functions marked `__init` are freed after boot. `free_initmem()` in `kernel_init` reclaims them.

---

## 3. `rest_init()`

`init/main.c:681`:

```c
static noinline void __ref __noreturn rest_init(void)
{
    struct kernel_clone_args init_args = {
        .flags = (CLONE_VM | CLONE_UNTRACED),
        .fn    = kernel_init,
        .fn_arg = NULL,
    };
    struct task_struct *tsk;
    int pid;

    rcu_scheduler_starting();

    pid = kernel_clone(&init_args);        /* PID 1 */
    rcu_read_lock();
    tsk = find_task_by_pid_ns(pid, &init_pid_ns);
    tsk->flags |= PF_NO_SETAFFINITY;
    set_cpus_allowed_ptr(tsk, cpumask_of(smp_processor_id()));
    rcu_read_unlock();

    numa_default_policy();
    pid = kernel_thread(kthreadd, NULL, NULL, CLONE_FS | CLONE_FILES);
    rcu_read_lock();
    kthreadd_task = find_task_by_pid_ns(pid, &init_pid_ns);
    rcu_read_unlock();

    system_state = SYSTEM_SCHEDULING;
    complete(&kthreadd_done);

    schedule_preempt_disabled();
    cpu_startup_entry(CPUHP_ONLINE);       /* idle loop */
}
```

Three tasks now exist:

| PID | Task | Role |
|---:|---|---|
| 0 | `swapper` | idle task (this context) |
| 1 | `init` | `kernel_init` |
| 2 | `kthreadd` | parent of kernel threads |

---

## 4. `kernel_init()`

`init/main.c:1554`:

```c
static int __ref kernel_init(void *unused)
{
    int ret;

    init_userspace_fs();
    wait_for_completion(&kthreadd_done);

    kernel_init_freeable();
    async_synchronize_full();

    system_state = SYSTEM_FREEING_INITMEM;
    kprobe_free_init_mem();
    ftrace_free_init_mem();
    kgdb_free_init_mem();
    exit_boot_config();
    free_initmem();
    mark_readonly();

    pti_finalize();
    system_state = SYSTEM_RUNNING;
    numa_default_policy();
    rcu_end_inkernel_boot();
    do_sysctl_args();

    if (ramdisk_execute_command) {
        ret = run_init_process(ramdisk_execute_command);
        ...
    }
    ...
```

Then it tries, in order:

```c
    if (execute_command) run_init_process(execute_command);
    run_init_process("/sbin/init");
    run_init_process("/etc/init");
    run_init_process("/bin/init");
    run_init_process("/bin/sh");
    panic("No init found.");
```

`kernel_init_freeable()` (`init/main.c:1646`) brings up SMP, initialises drivers, mounts root, and runs `do_basic_setup()` → `do_initcalls()`.

---

## 5. Initcall levels

`include/linux/init.h`:

```c
#define core_initcall(fn)          __define_initcall(fn, 1)
#define postcore_initcall(fn)      __define_initcall(fn, 2)
#define arch_initcall(fn)          __define_initcall(fn, 3)
#define subsys_initcall(fn)        __define_initcall(fn, 4)
#define fs_initcall(fn)            __define_initcall(fn, 5)
#define device_initcall(fn)        __define_initcall(fn, 6)
#define late_initcall(fn)          __define_initcall(fn, 7)
```

Ordering is dependency-driven. `initcall_debug` prints each call and its duration.

---

## 6. Where it can fail

| Failure | Symptom |
|---|---|
| No console | silence; add `earlyprintk` |
| Bad `root=` | "VFS: Cannot open root device" |
| Missing driver | same; need initramfs module |
| No init | panic "No working init found" |
| Init segfault | panic after exec |
| initramfs broken | `rdinit` not found |

Debug:

```bash
qemu ... -append "console=ttyS0 earlyprintk=serial ignore_loglevel initcall_debug"
```

---

## 7. Verify in gdb

```bash
qemu-system-x86_64 -kernel bzImage -append "console=ttyS0 nokaslr" \
  -nographic -s -S
gdb vmlinux
(gdb) target remote :1234
(gdb) b start_kernel
(gdb) c
(gdb) b rest_init
(gdb) c
(gdb) b kernel_init
(gdb) c
```

Watch the boot CPU become idle and PID 1 run.

---

## 8. What to notice

1. **One CPU** until `smp_init()`.
2. **Interrupts off** at entry, enabled later.
3. **`init_task`** is statically allocated; everything else is cloned.
4. **`__init` sections** are freed — code you wrote can disappear.
5. **Userspace is an exec** — the kernel does not "call" init; it execs it.

---

Next: [[03-Syscall-Path-Walkthrough]] · Back: [[Source-Analysis-MOC]]
