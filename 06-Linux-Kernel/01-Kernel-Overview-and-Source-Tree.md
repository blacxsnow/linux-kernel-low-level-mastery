---
title: Kernel Overview and Source Tree
tags: [kernel, source, overview]
status: evergreen
---

# 🗺️ Kernel Overview and Source Tree

> [!abstract] The one idea
> The tree is organised by **subsystem**, not by layer. `kernel/` is core, `mm/` is memory, `fs/` is filesystems, `drivers/` is the world, `arch/` is the machine. Learn the top level and you can navigate anything.

---

## 1. Top level

| Dir | Size | What lives here |
|---|---:|---|
| `drivers/` | 1.2 G | device drivers (largest by far) |
| `arch/` | 165 M | per-architecture code (21 arches) |
| `tools/` | 102 M | perf, bpftool, testing, selftests |
| `Documentation/` | 82 M | reStructuredText docs |
| `include/` | 62 M | headers (uapi + kernel) |
| `sound/` | 56 M | ALSA |
| `fs/` | 51 M | filesystems + VFS |
| `net/` | 38 M | networking |
| `kernel/` | 17 M | core: sched, fork, exit, time, locking, trace |
| `lib/` | 12 M | generic algorithms |
| `rust/` | 7.1 M | Rust kernel crate |
| `mm/` | 6.6 M | memory management |
| `scripts/` | 5.2 M | build, checkpatch, coccinelle |
| `security/` | 4.1 M | LSM, keys, IMA |
| `crypto/` | 3.7 M | crypto algorithms |
| `block/` | 2.2 M | block layer |
| `io_uring/` | 932 K | async I/O |
| `ipc/` | 276 K | SysV IPC |
| `init/` | 236 K | boot, `main.c` |

---

## 2. Inside `kernel/`

| File/dir | Role |
|---|---|
| `fork.c` | `copy_process`, `kernel_clone`, `clone` |
| `exit.c` | `do_exit`, `do_wait`, reaping |
| `sched/` | scheduler core, fair, rt, deadline, idle, topology |
| `locking/` | spinlock, mutex, rwsem, lockdep |
| `time/` | clocks, timers, hrtimers, tick |
| `irq/` | IRQ descriptors, flow handlers |
| `rcu/` | RCU implementations |
| `bpf/` | eBPF verifier, maps, JIT |
| `trace/` | ftrace, tracepoints, ring buffer |
| `cgroup/` | cgroup v2 controllers |
| `printk/` | logging |
| `modules/` | module loader |
| `power/` | suspend, PM |
| `audit/`, `seccomp.c`, `capability.c` | security hooks |
| `kthread.c`, `workqueue.c` | kernel threads, deferred work |

---

## 3. Inside `mm/`

| File | Role |
|---|---|
| `memory.c` | page faults, `handle_mm_fault` |
| `mmap.c` | VMA management, `do_mmap` |
| `vma.c` | VMA internals (new split in recent kernels) |
| `page_alloc.c` | buddy allocator |
| `slub.c` | slab allocator |
| `filemap.c` | page cache |
| `vmscan.c` | reclaim |
| `swap.c`, `swapfile.c` | swap |
| `huge_memory.c`, `hugetlb.c` | huge pages |
| `mprotect.c`, `mremap.c` | protection, remap |
| `oom_kill.c` | OOM killer |
| `damon/` | data access monitoring |

---

## 4. Inside `fs/`

| Dir | Role |
|---|---|
| `fs/` root | VFS: `open.c`, `read_write.c`, `namei.c`, `dcache.c`, `inode.c`, `super.c`, `file_table.c` |
| `ext4/` | ext4 |
| `xfs/` | XFS (6.8 MB, largest fs) |
| `btrfs/` | btrfs (5.1 MB) |
| `smb/` | SMB/CIFS (4.0 MB) |
| `nfs/`, `nfsd/` | NFS client/server |
| `f2fs/` | flash-friendly |
| `proc/`, `sysfs/`, `debugfs/` | pseudo filesystems |
| `overlayfs/` | overlay |
| `fuse/` | userspace filesystems |
| `netfs/` | network fs helpers |

---

## 5. Inside `arch/x86/`

| Dir | Role |
|---|---|
| `entry/` | syscall/interrupt entry, `entry_64.S` |
| `kernel/` | CPU, APIC, traps, process, modules, kprobes |
| `mm/` | page tables, fault, TLB, NUMA |
| `include/asm/` | x86-specific headers |
| `boot/` | compressed boot, `head_64.S` |
| `crypto/` | AES-NI, SHA extensions |
| `events/` | perf |
| `virt/` | KVM |
| `xen/`, `hyperv/` | hypervisors |
| `platform/` | PC platform |

---

## 6. Include layout

| Path | Contains |
|---|---|
| `include/linux/` | kernel-internal headers |
| `include/uapi/` | user-visible ABI (syscalls, structs) |
| `include/asm-generic/` | generic arch fallbacks |
| `arch/x86/include/asm/` | x86 specifics |
| `include/net/` | networking |
| `include/trace/` | tracepoint definitions |
| `include/keys/` | keyrings |
| `include/crypto/` | crypto |

> [!warning] `uapi` is ABI
> Never break `include/uapi/`. Add new fields at the end, use padding, and keep types fixed-width.

---

## 7. The documentation

| Doc | Topic |
|---|---|
| `Documentation/process/` | submitting patches, coding style |
| `Documentation/core-api/` | kernel APIs |
| `Documentation/mm/` | memory management |
| `Documentation/filesystems/` | VFS, specific FS |
| `Documentation/networking/` | networking |
| `Documentation/driver-api/` | driver model |
| `Documentation/locking/` | locking rules |
| `Documentation/RCU/` | RCU |
| `Documentation/bpf/` | BPF |
| `Documentation/admin-guide/` | sysctl, boot params |

Build HTML: `make htmldocs`.

---

## 8. Key files to know by heart

| File | Why |
|---|---|
| `init/main.c` | boot |
| `kernel/fork.c` | processes |
| `kernel/sched/core.c` | scheduling |
| `mm/memory.c` | faults |
| `fs/read_write.c` | read/write |
| `fs/namei.c` | path lookup |
| `include/linux/sched.h` | `task_struct` |
| `include/linux/mm_types.h` | `mm_struct`, `page`, `folio` |
| `include/linux/fs.h` | VFS objects |
| `include/linux/skbuff.h` | packets |
| `arch/x86/entry/` | the boundary |

---

## 9. Navigating the source

```bash
# cscope/ctags are your friends
make cscope tags

# ripgrep is fastest
rg -n "struct task_struct" include/linux/sched.h

# find a symbol definition
rg -n "^.*\bdo_exit\(" kernel/

# find callers
rg -n "do_exit\(" --type c

# boot log
dmesg | less
```

Editor setup: clangd + compile_commands.json (`make compile_commands.json` with `bear` or `scripts/clang-tools`).

---

## 10. Exercises

1. List the 10 largest directories under `drivers/`.
2. Find every definition of `struct file_operations`.
3. Count `.c` files in `fs/`.
4. Locate `handle_mm_fault` and its callers.
5. Map one syscall from `syscall_64.tbl` to its implementation.
6. Read `Documentation/process/coding-style.rst`.

---

Next: [[02-Building-and-Configuring]] · Back: [[Kernel-MOC]]
