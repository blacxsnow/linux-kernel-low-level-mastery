---
title: Source Map
tags: [source, reference, index]
status: evergreen
---

# 🗺️ Source Map — Linux 7.3.8

> [!abstract] Index
> Subsystem → key files → key symbols. Use this as a lookup table when tracing.

---

## Boot & init

| File | Symbols |
|---|---|
| `init/main.c` | `start_kernel` (987), `rest_init` (681), `kernel_init` (1554), `kernel_init_freeable` (1646) |
| `arch/x86/kernel/head64.c` | `x86_64_start_kernel` |
| `arch/x86/kernel/head_64.S` | early entry |
| `include/linux/init.h` | initcall levels |
| `init/initramfs.c` | unpack initramfs |

## Syscalls & entry

| File | Symbols |
|---|---|
| `arch/x86/entry/entry_64.S` | `entry_SYSCALL_64` (87) |
| `arch/x86/entry/syscall_64.c` | `do_syscall_64` (84), `sys_call_table` (29) |
| `arch/x86/entry/syscalls/syscall_64.tbl` | syscall table |
| `include/linux/syscalls.h` | `SYSCALL_DEFINE*` |
| `kernel/seccomp.c` | seccomp |
| `arch/x86/entry/vdso/` | vDSO |

## Processes

| File | Symbols |
|---|---|
| `kernel/fork.c` | `copy_process` (2031), `kernel_clone` (2749), `dup_task_struct` |
| `kernel/exit.c` | `do_exit` (906), `do_wait` (1722) |
| `fs/exec.c` | `do_execveat_common` (1900), `begin_new_exec` (1136) |
| `fs/binfmt_elf.c` | `load_elf_binary` (829) |
| `include/linux/sched.h` | `struct task_struct` (835) |
| `kernel/signal.c` | signals |

## Scheduler

| File | Symbols |
|---|---|
| `kernel/sched/core.c` | `__schedule` (7146), `schedule` (7403), `context_switch` (5488), `pick_next_task` (6259) |
| `kernel/sched/sched.h` | `struct rq` (1162) |
| `kernel/sched/fair.c` | `DEFINE_SCHED_CLASS(fair)` (15910), EEVDF |
| `kernel/sched/rt.c` | RT class (2605) |
| `kernel/sched/deadline.c` | DL class (3650) |
| `kernel/sched/idle.c` | idle class (585) |
| `kernel/sched/topology.c` | domains |

## Memory

| File | Symbols |
|---|---|
| `include/linux/mm_types.h` | `page` (80), `folio` (404), `vm_area_struct` (923), `mm_struct` (1179) |
| `mm/memory.c` | `handle_mm_fault` (6906) |
| `mm/mmap.c` | `do_mmap` (338) |
| `mm/util.c` | `vm_mmap_pgoff` (565) |
| `mm/page_alloc.c` | buddy |
| `mm/slub.c` | SLUB |
| `mm/filemap.c` | page cache |
| `mm/vmscan.c` | reclaim |
| `mm/huge_memory.c` | THP |
| `lib/maple_tree.c` | VMA tree |
| `lib/xarray.c` | page cache index |

## VFS & filesystems

| File | Symbols |
|---|---|
| `include/linux/fs.h` | `inode` (762), `file` (1257), `file_operations` (1921) |
| `include/linux/dcache.h` | `dentry` (93) |
| `include/linux/fs/super_types.h` | `super_block` (142) |
| `fs/open.c` | `do_sys_openat2` (1409) |
| `fs/namei.c` | `path_openat` (4985), `link_path_walk` (2584), `walk_component` (2271) |
| `fs/read_write.c` | `vfs_read` (556), `vfs_write` (669) |
| `fs/dcache.c` | dentry cache |
| `fs/inode.c` | inode cache |
| `fs/eventpoll.c` | epoll |
| `fs/ext4/` | ext4 |
| `fs/btrfs/`, `fs/xfs/` | btrfs, XFS |
| `block/blk-core.c` | block layer |
| `block/blk-mq.c` | multiqueue |

## Interrupts, timers, locking

| File | Symbols |
|---|---|
| `arch/x86/kernel/idt.c` | IDT |
| `kernel/irq/` | IRQ descriptors, flow |
| `kernel/softirq.c` | softirqs |
| `kernel/workqueue.c` | workqueues |
| `kernel/time/timer.c` | timers |
| `kernel/time/hrtimer.c` | hrtimers |
| `kernel/locking/qspinlock.c` | qspinlock |
| `kernel/locking/mutex.c` | mutex |
| `kernel/locking/rwsem.c` | rwsem |
| `kernel/locking/lockdep.c` | lockdep |
| `kernel/rcu/` | RCU |

## Networking

| File | Symbols |
|---|---|
| `net/socket.c` | `__sys_socket` (1813), `SYSCALL_DEFINE3(socket)` (1830) |
| `include/linux/skbuff.h` | `struct sk_buff` (887) |
| `net/core/dev.c` | `netif_receive_skb` (6597), `netif_receive_skb_core` (6365), `napi_poll` (7948), `netif_napi_add_weight_locked` (7717) |
| `net/ipv4/tcp*.c` | TCP |
| `net/ipv4/udp.c` | UDP |
| `net/netfilter/` | netfilter |
| `net/netlink/` | netlink |
| `net/sched/` | qdisc |

## Drivers

| File | Symbols |
|---|---|
| `include/linux/device.h` | `struct device` (708) |
| `include/linux/device/driver.h` | `struct device_driver` (100) |
| `include/linux/device/bus.h` | `struct bus_type` (81) |
| `include/linux/platform_device.h` | `struct platform_driver` (278) |
| `drivers/base/dd.c` | `call_driver_probe` (622), `really_probe` (653) |
| `drivers/base/devres.c` | devres |
| `drivers/pci/` | PCI |
| `drivers/usb/` | USB |
| `drivers/gpu/` | DRM/GPU |

## Modules

| File | Symbols |
|---|---|
| `kernel/module/main.c` | `load_module` (3433) |
| `kernel/module/kallsyms.c` | symbol lookup |
| `include/linux/module.h` | module macros |
| `scripts/mod/` | modpost, vermagic |

## Security

| File | Symbols |
|---|---|
| `kernel/cred.c` | credentials |
| `security/security.c` | LSM hooks |
| `security/selinux/` | SELinux |
| `security/apparmor/` | AppArmor |
| `kernel/seccomp.c` | seccomp |
| `security/keys/` | keyrings |
| `security/integrity/` | IMA/EVM |

## Tracing & BPF

| File | Symbols |
|---|---|
| `kernel/trace/ftrace.c` | ftrace |
| `kernel/trace/trace_events.c` | tracepoints |
| `kernel/trace/ring_buffer.c` | ring buffer |
| `kernel/bpf/syscall.c` | `bpf_prog_load` (2940), `__sys_bpf` (6373) |
| `kernel/bpf/verifier.c` | `bpf_check` (21,486) |
| `kernel/bpf/core.c` | interpreter/JIT |
| `kernel/events/core.c` | perf |

## io_uring & Rust

| File | Symbols |
|---|---|
| `io_uring/io_uring.c` | rings, submit |
| `io_uring/io-wq.c` | worker pool |
| `rust/kernel/lib.rs` | kernel crate |
| `rust/kernel/sync/` | Arc, Mutex, SpinLock |
| `drivers/gpu/nova-core/` | Rust GPU driver |

---

Back: [[Source-Analysis-MOC]]
