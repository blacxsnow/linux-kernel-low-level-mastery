---
title: Kernel Data Structures
tags: [reference, data-structures, kernel]
status: evergreen
---

# 🧱 Kernel Data Structures

> [!abstract] The objects you will meet
> Header, purpose, key fields, and the note that explains it.

---

## Process & scheduling

### `struct task_struct`
`include/linux/sched.h:835`

| Field | Meaning |
|---|---|
| `__state` | run state (`TASK_RUNNING`, …) |
| `pid`, `tgid` | thread id, thread-group id |
| `mm`, `active_mm` | address space |
| `files` | fd table |
| `fs` | cwd/root |
| `signal`, `sighand` | signal state |
| `cred` | credentials |
| `nsproxy` | namespaces |
| `se`, `rt`, `dl` | scheduler entities |
| `thread` | arch registers |
| `stack` | kernel stack |

→ [[05-Processes-Fork-Exec-Exit]], [[06-Scheduler]]

### `struct rq`
`kernel/sched/sched.h:1162`

Per-CPU run queue: `curr`, `idle`, `nr_running`, `cfs`, `rt`, `dl`, `__lock`.

→ [[06-Scheduler]]

### `struct sched_entity`
`include/linux/sched.h`

Fair-class entity: `vruntime`, `deadline`, `slice`, `load.weight`.

→ [[04-Scheduler-Source-Tour]]

---

## Memory

### `struct page`
`include/linux/mm_types.h:80`

One physical page; union of page-cache, anon, slab, buddy, page-table views.

### `struct folio`
`include/linux/mm_types.h:404`

A compound page (order ≥ 0); the modern page-cache unit.

### `struct mm_struct`
`include/linux/mm_types.h:1179`

`mm_mt` (maple tree of VMAs), `pgd`, `mm_users`, `mm_count`, `total_vm`.

### `struct vm_area_struct`
`include/linux/mm_types.h:923`

`vm_start`, `vm_end`, `vm_flags`, `vm_file`, `vm_ops`, `vm_mm`.

### `struct address_space`
`include/linux/fs.h`

Page-cache mapping: `i_pages` (XArray), `nrpages`, `a_ops`.

→ [[07-Memory-Management]], [[05-Memory-Management-Source-Tour]]

---

## VFS

### `struct super_block`
`include/linux/fs/super_types.h:142`

Mounted filesystem: `s_op`, `s_root`, `s_dev`, `s_flags`.

### `struct inode`
`include/linux/fs.h:762`

Metadata: `i_mode`, `i_uid`, `i_gid`, `i_size`, `i_ino`, `i_mapping`, `i_op`, `i_fop`.

### `struct dentry`
`include/linux/dcache.h:93`

Name → inode: `d_name`, `d_inode`, `d_parent`, `d_op`, `d_hash`.

### `struct file`
`include/linux/fs.h:1257`

Open file: `f_op`, `f_inode`, `f_path`, `f_pos`, `f_flags`, `f_cred`.

### `struct file_operations`
`include/linux/fs.h:1921`

Method table: `read`, `write`, `read_iter`, `write_iter`, `poll`, `ioctl`, `mmap`, `open`, `release`, `fsync`.

→ [[08-VFS-and-File-Objects]], [[06-VFS-Source-Tour]]

---

## Block

| Struct | Purpose |
|---|---|
| `bio` | I/O description (pages, sectors) |
| `request` | scheduled I/O |
| `gendisk` | disk |
| `block_device` | block device |
| `request_queue` | queue |
| `blk_mq_tags` | multiqueue tags |

→ [[09-Filesystems-and-Block-Layer]]

---

## Networking

### `struct socket`
`include/linux/net.h`

Socket API: `state`, `type`, `ops`, `sk`, `file`.

### `struct sock`
`include/linux/sock.h`

Protocol endpoint: `sk_receive_queue`, `sk_sndbuf`, `sk_rcvbuf`, `sk_prot`.

### `struct sk_buff`
`include/linux/skbuff.h:887`

Packet: `head`/`data`/`tail`/`end`, `len`, `protocol`, `sk`, `dev`, `cb`.

### `struct net_device`
`include/linux/netdevice.h`

Interface: `netdev_ops`, `flags`, `mtu`, `dev_addr`, `napi_list`, `qdisc`.

→ [[14-Networking-Stack]], [[07-Networking-Source-Tour]]

---

## Devices

### `struct device`
`include/linux/device.h:708`

`kobj`, `parent`, `bus`, `driver`, `of_node`, `devt`, `release`.

### `struct device_driver`
`include/linux/device/driver.h:100`

`name`, `bus`, `probe`, `remove`, `of_match_table`.

### `struct bus_type`
`include/linux/device/bus.h:81`

`name`, `match`, `probe`, `remove`, `dev_groups`.

### `struct platform_driver`
`include/linux/platform_device.h:278`

`probe`, `remove`, `driver`, `id_table`.

→ [[13-Device-Drivers]], [[08-Driver-Model-Tour]]

---

## Synchronization

| Struct | Purpose |
|---|---|
| `spinlock_t` | spin lock |
| `raw_spinlock_t` | RT-safe spin lock |
| `struct mutex` | sleepable mutex |
| `struct rw_semaphore` | reader/writer |
| `seqlock_t` | optimistic reader |
| `atomic_t` | atomic int |
| `refcount_t` | hardened refcount |
| `struct completion` | wait for event |
| `wait_queue_head_t` | condition wait |
| `struct srcu_struct` | sleepable RCU |
| `struct kref` | legacy refcount |

→ [[11-Locking-RCU-and-Atomics]]

---

## Security

| Struct | Purpose |
|---|---|
| `struct cred` | UIDs, GIDs, capabilities |
| `struct user_namespace` | UID mapping |
| `struct key` | keyring entry |
| `struct lsm_blob_sizes` | LSM per-object storage |
| `struct seccomp_filter` | BPF filter |

→ [[16-Security-Subsystems]]

---

## Filesystem-specific

| Struct | FS |
|---|---|
| `ext4_inode_info` | ext4 |
| `ext4_sb_info` | ext4 |
| `btrfs_root` | btrfs |
| `xfs_inode` | XFS |
| `f2fs_inode_info` | F2FS |
| `shmem_inode_info` | tmpfs |

→ [[09-Filesystems-and-Block-Layer]]

---

## Layout notes

- `__randomize_layout` shuffles fields (`struct file`, `task_struct`).
- `____cacheline_aligned` avoids false sharing.
- `__rcu` marks RCU-protected pointers.
- `__user` marks user pointers.
- `__iomem` marks MMIO pointers.
- `__counted_by(n)` annotates flexible arrays.

Back: [[Reference-MOC]] · [[Home]]
