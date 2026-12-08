---
title: Source Analysis Methodology
tags: [source, methodology]
status: evergreen
---

# 🧭 Source Analysis Methodology

> [!abstract] The protocol
> Read code the way you debug: start from an **event**, follow the **data**, note the **locks**, and stop when you can explain the return.

---

## 1. Choose an entry point

| Entry | Example |
|---|---|
| Syscall | `openat`, `read`, `mmap`, `io_uring_enter` |
| Interrupt | timer tick, NIC RX |
| Fault | page fault, divide error |
| Kernel thread | `kswapd`, `kworker`, `ksoftirqd` |
| Filesystem | `mount`, `writeback` |
| Network | packet RX/TX |
| Module | `insmod` |

A syscall is the easiest: it has a clear start and end.

---

## 2. Find the definition

```bash
# syscall number and name
grep -n "openat" arch/x86/entry/syscalls/syscall_64.tbl

# implementation
rg -n "SYSCALL_DEFINE.*openat" fs/

# any symbol
rg -n "\bdo_sys_openat2\b" fs/
```

Use `rg` (ripgrep), `cscope`, or clangd. Prefer `rg -w` for whole words.

---

## 3. Follow the call chain

For each function, record:

| Question | Why |
|---|---|
| What does it take? | types, ownership |
| What does it return? | success, error, pointer |
| Can it sleep? | locking context |
| What locks does it take? | concurrency |
| Does it copy to/from user? | security |
| Does it allocate? | memory |
| Where does it call out? | filesystem/driver boundary |

Use a scratch file:

```text
ENTRY: sys_openat
  do_sys_openat2            fs/open.c:1409
    do_filp_open
      path_openat           fs/namei.c:4985
        link_path_walk      fs/namei.c:2584
        open_last_lookups   fs/namei.c:4739
          vfs_open
            f_op->open
LOCKS: i_rwsem, rcu_read_lock (dcache)
SLEEP: yes (I/O, allocation)
COPY: getname_flags copies path from user
```

---

## 4. Identify the objects

Most subsystems revolve around one struct:

| Subsystem | Object | Header |
|---|---|---|
| Process | `task_struct` | `include/linux/sched.h:835` |
| Memory | `mm_struct`, `vm_area_struct`, `page`, `folio` | `include/linux/mm_types.h` |
| VFS | `super_block`, `inode`, `dentry`, `file` | `include/linux/fs.h` |
| Block | `bio`, `request`, `gendisk` | `include/linux/blk_types.h` |
| Net | `socket`, `sock`, `sk_buff`, `net_device` | `include/linux/netdevice.h`, `skbuff.h` |
| Driver | `device`, `device_driver`, `bus_type` | `include/linux/device.h` |
| Scheduler | `task_struct`, `rq`, `sched_entity` | `kernel/sched/sched.h` |

Ask: **who allocates it, who owns it, who frees it, what lock protects it?**

---

## 5. Note the boundaries

- **User/kernel:** `copy_from_user`, `copy_to_user`, `__user`.
- **Filesystem:** `file_operations`, `inode_operations`, `super_operations`.
- **Driver:** `platform_driver`, `pci_driver`, `file_operations`.
- **Network:** `net_device_ops`, `proto_ops`, `nf_hook_ops`.
- **Sleep:** `might_sleep()`, `GFP_KERNEL`, `mutex_lock`.

Every boundary is a place bugs hide.

---

## 6. Verify with tools

```bash
# dynamic trace
sudo bpftrace -e 'kprobe:do_sys_open { printf("%s\n", str(arg1)); }'

# static call graph
cscope -R
rg -n "do_sys_open\(|do_filp_open\(" fs/

# disassembly
objdump -d vmlinux --disassemble=do_sys_open
```

---

## 7. Write the trace

Use [[Source-Reading-Note]]. Include:

1. Entry and exit.
2. Call chain with file:line.
3. Object lifecycle.
4. Locks and sleep points.
5. Error paths.
6. A diagram.
7. What surprised you.

---

## 8. Anti-patterns

| Anti-pattern | Fix |
|---|---|
| Reading a file top-to-bottom | follow one request |
| Ignoring error paths | read the `goto err_*` labels |
| Assuming locks | check `lockdep_assert_held` |
| Trusting comments | comments drift; code wins |
| Skipping config | `#ifdef CONFIG_*` changes everything |
| Mixing versions | always note the version |

---

## 9. A 90-minute session

| Time | Activity |
|---:|---|
| 10 min | pick entry, write hypothesis |
| 20 min | find call chain |
| 20 min | read the core function |
| 15 min | note locks/errors |
| 15 min | verify with tracing |
| 10 min | draw + write summary |

---

Next: [[01-Kernel-Version-and-Metrics]]
