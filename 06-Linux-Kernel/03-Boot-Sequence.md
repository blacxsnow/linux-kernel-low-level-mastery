---
title: Boot Sequence
tags: [kernel, boot, init]
status: evergreen
---

# 🚀 Boot Sequence

> [!abstract] The one idea
> Boot is a relay race: **firmware → bootloader → decompressor → `start_kernel()` → `rest_init()` → `kernel_init` → userspace init**. Each hand-off sets up more of the machine.

---

## 1. The whole path

```mermaid
sequenceDiagram
    participant FW as Firmware (UEFI/BIOS)
    participant BL as Bootloader (GRUB)
    participant K as Kernel
    participant I as init (PID 1)
    FW->>FW: POST, init RAM, enumerate devices
    FW->>BL: load and execute
    BL->>K: load bzImage + initrd, set boot params
    K->>K: decompress, head_64.S, start_kernel()
    K->>K: initcalls (subsystems)
    K->>I: exec /sbin/init
    I->>I: mount root, start services
```

---

## 2. Firmware

- **BIOS/UEFI** initialises DRAM, PCIe, and finds a boot device.
- **UEFI** loads an EFI application (GRUB, systemd-boot, or the kernel's EFI stub).
- The kernel can be built as an **EFI stub** (`CONFIG_EFI_STUB`) and booted directly.
- **Secure Boot** verifies signatures.

---

## 3. Bootloader

GRUB/systemd-boot:

- Loads `bzImage` and `initrd` into memory.
- Passes a **boot protocol** structure (`boot_params`) with memory map, command line, initrd address.
- Sets up a basic video mode.

```bash
cat /proc/cmdline
```

Common parameters: `root=`, `ro`, `rw`, `console=`, `quiet`, `systemd.unit=`, `init=`, `rdinit=`, `nokaslr`, `nosmp`, `maxcpus=`, `mem=`.

---

## 4. Decompression and early entry

`arch/x86/boot/compressed/` decompresses `vmlinux` and jumps to `arch/x86/kernel/head_64.S`.

Early assembly:

1. Build initial page tables (identity map + kernel map).
2. Enable paging (`CR0.PG`, `CR4.PAE`, `EFER.LME`).
3. Set up a stack.
4. Jump to `x86_64_start_kernel()` → `x86_64_start_reservations()` → `start_kernel()`.

`head64.c:310` calls `start_kernel()`. At this point the kernel runs on a bootstrap page table and a tiny stack.

---

## 5. `start_kernel()`

`init/main.c:987`:

```c
void start_kernel(void)
{
    char *command_line;
    set_task_stack_end_magic(&init_task);
    smp_setup_processor_id();
    debug_objects_early_init();
    cgroup_init_early();
    local_irq_disable();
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

It initialises, in order:

| Area | Examples |
|---|---|
| CPU & memory | `setup_arch`, `mm_core_init` |
| Locking/debug | `jump_label_init`, `static_call_init` |
| Security | `early_security_init`, `security_init` |
| Timers | `tick_init`, `time_init`, `hrtimer_init` |
| IRQs | `init_IRQ`, `softirq_init` |
| Scheduler | `sched_init` |
| RCU | `rcu_init` |
| Namespaces | `nsfs_init`, `pidfs_init` |
| VFS | `vfs_caches_init`, `pagecache_init` |
| Networking | `net_ns_init`, `sock_init` |
| cgroups | `cgroup_init` |
| Forking | `fork_init`, `proc_caches_init` |
| Rest | `rest_init()` |

> [!note] `start_kernel` never returns
> It ends by calling `rest_init()`, which becomes the idle task. The banner you see in `dmesg` is printed here.

---

## 6. `rest_init()` and the first tasks

`init/main.c:681`:

```c
static noinline void __ref __noreturn rest_init(void)
{
    struct kernel_clone_args init_args = {
        .flags = (CLONE_VM | CLONE_UNTRACED),
        .fn    = kernel_init,
    };
    rcu_scheduler_starting();
    pid = kernel_clone(&init_args);          /* PID 1 */
    pid = kernel_thread(kthreadd, ...);      /* PID 2 */
    complete(&kthreadd_done);
    schedule_preempt_disabled();
    cpu_startup_entry(CPUHP_ONLINE);         /* idle loop */
}
```

- **PID 1** runs `kernel_init`.
- **PID 2** is `kthreadd`, the parent of all kernel threads.
- The boot CPU becomes the **idle task**.

---

## 7. `kernel_init()` → userspace

`init/main.c:1554`:

1. Wait for `kthreadd`.
2. `kernel_init_freeable()` — brings up SMP, initialises drivers, mounts root.
3. Run **initcalls** (`do_basic_setup` → `do_initcalls`).
4. Free `__init` memory, mark rodata read-only, finalise KPTI.
5. Try `rdinit=` (initramfs), then `/sbin/init`, `/etc/init`, `/bin/init`, `/bin/sh`.

```c
if (ramdisk_execute_command) { run_init_process(...); }
if (execute_command) { run_init_process(...); }
run_init_process("/sbin/init");
run_init_process("/etc/init");
run_init_process("/bin/init");
run_init_process("/bin/sh");
panic("No init found.");
```

If none work: **kernel panic — "No working init found"**.

---

## 8. Initcall levels

Initcalls are functions run at boot in priority order:

```c
core_initcall(fn);        /* level 1 */
postcore_initcall(fn);    /* 2 */
arch_initcall(fn);        /* 3 */
subsys_initcall(fn);      /* 4 */
fs_initcall(fn);          /* 5 */
device_initcall(fn);      /* 6 (module_init) */
late_initcall(fn);        /* 7 */
```

Defined in `include/linux/init.h`, executed by `do_initcalls()` in `init/main.c`. Ordering matters: dependencies must initialise first.

---

## 9. Userspace

- **initramfs** (early userspace) mounts the real root and `switch_root`s.
- **systemd** (or OpenRC/sysvinit) mounts filesystems, starts services, spawns a login.
- `systemd-analyze blame` shows boot time by unit.

```bash
dmesg -T | head -50
systemd-analyze
systemd-analyze critical-chain
```

---

## 10. Shutdown and reboot

```c
kernel_power_off();   /* ACPI S5 */
kernel_restart(cmd);  /* reboot */
kernel_halt();
```

`reboot(2)` with `LINUX_REBOOT_CMD_*`. Systemd unmounts, sends SIGTERM, then calls reboot. `sync()` first.

---

## 11. Debugging boot

| Problem | Tool |
|---|---|
| No output | `earlyprintk=serial,ttyS0,115200`, `console=ttyS0` |
| Panic before init | `panic=-1`, `initcall_debug`, `ignore_loglevel` |
| Root not found | check `root=`, initramfs, drivers |
| Slow boot | `systemd-analyze`, `initcall_debug` |
| Hang | `nmi_watchdog=1`, SysRq, QEMU `-s -S` + gdb |

```bash
qemu-system-x86_64 -kernel bzImage -append "console=ttyS0 earlyprintk=serial" \
  -nographic -s -S
gdb vmlinux
(gdb) target remote :1234
(gdb) b start_kernel
(gdb) c
```

---

## 12. Exercises

1. Read `start_kernel` and list five subsystems initialised.
2. Add `initcall_debug` to the kernel command line and inspect ordering.
3. Boot with a busybox initramfs; find PID 1 and `kthreadd`.
4. Break `init=` and observe the panic.
5. Trace `kernel_init` in gdb under QEMU.
6. Compare boot time with `quiet` vs `ignore_loglevel`.

---

Next: [[04-System-Calls-and-Entry]] · Back: [[Kernel-MOC]]
