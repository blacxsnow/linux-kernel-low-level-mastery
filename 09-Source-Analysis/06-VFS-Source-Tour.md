---
title: VFS Source Tour
tags: [source, vfs, inode, dentry, file]
status: evergreen
---

# 📂 VFS Source Tour — 7.3.8

> [!abstract] Trace
> `openat` → path walk → dentry/inode → `struct file`; then `read` → `read_iter` → page cache.

All line numbers from Linux 7.3.8.

---

## 1. The objects

| Object | Header:line |
|---|---|
| `struct inode` | `include/linux/fs.h:762` |
| `struct file` | `include/linux/fs.h:1257` |
| `struct file_operations` | `include/linux/fs.h:1921` |
| `struct dentry` | `include/linux/dcache.h:93` |
| `struct super_block` | `include/linux/fs/super_types.h:142` |

### `struct file`

```c
struct file {
    spinlock_t f_lock;
    fmode_t f_mode;
    const struct file_operations *f_op;
    struct address_space *f_mapping;
    void *private_data;
    struct inode *f_inode;
    unsigned int f_flags;
    unsigned int f_iocb_flags;
    const struct cred *f_cred;
    struct fown_struct *f_owner;
    union {
        const struct path f_path;
        struct path __f_path;
    };
    union {
        struct mutex f_pos_lock;
        u64 f_pipe;
    };
    loff_t f_pos;
    /* ... */
} __randomize_layout;
```

`__randomize_layout` shuffles fields at build time for security. That's why you should not rely on `struct file` layout across builds.

---

## 2. `file_operations`

`include/linux/fs.h:1921`:

```c
struct file_operations {
    struct module *owner;
    fop_flags_t fop_flags;
    loff_t (*llseek)(struct file *, loff_t, int);
    ssize_t (*read)(struct file *, char __user *, size_t, loff_t *);
    ssize_t (*write)(struct file *, const char __user *, size_t, loff_t *);
    ssize_t (*read_iter)(struct kiocb *, struct iov_iter *);
    ssize_t (*write_iter)(struct kiocb *, struct iov_iter *);
    __poll_t (*poll)(struct file *, struct poll_table_struct *);
    long (*unlocked_ioctl)(struct file *, unsigned int, unsigned long);
    int (*mmap)(struct file *, struct vm_area_struct *);
    int (*open)(struct inode *, struct file *);
    int (*release)(struct inode *, struct file *);
    int (*fsync)(struct file *, loff_t, loff_t, int);
    /* ... */
} __randomize_layout;
```

`file->f_op->read_iter(...)` is the dispatch point for regular files.

---

## 3. Path lookup

```
do_sys_openat2          fs/open.c:1409
  → do_filp_open
    → path_openat       fs/namei.c:4985
      → link_path_walk  fs/namei.c:2584
        → walk_component fs/namei.c:2271
          → lookup_fast / lookup_slow
      → open_last_lookups fs/namei.c:4739
        → vfs_open
```

`path_openat` allocates a `struct file`, resolves the path into a `struct path` (dentry + vfsmount), applies flags, and calls `vfs_open`.

### Dcache

- `dentry` caches name → inode.
- Hash table buckets are `hlist_bl_head`.
- `d_lookup` under RCU; `d_alloc` on miss.
- Negative dentries cache "not found".

---

## 4. Mount

- `struct super_block` is one mounted filesystem.
- `struct vfsmount` is a mount point.
- `struct mount` links them in the mount namespace.
- `follow_managed()` crosses mount points during lookup.

```bash
cat /proc/self/mountinfo
findmnt -T /path
```

---

## 5. Read/write

```
read
  → vfs_read               fs/read_write.c:556
    → file->f_op->read_iter
      → ext4_file_read_iter
        → generic_file_read_iter
          → filemap_read
            → page cache
```

`write` mirrors this; `write_iter` marks folios dirty and may start writeback.

---

## 6. Page cache and writeback

`struct address_space`:

```c
struct address_space {
    struct inode *host;
    struct xarray i_pages;
    unsigned long nrpages;
    const struct address_space_operations *a_ops;
    /* ... */
};
```

`address_space_operations`:

```c
struct address_space_operations {
    int (*read_folio)(struct file *, struct folio *);
    int (*writepages)(struct address_space *, struct writeback_control *);
    bool (*dirty_folio)(struct address_space *, struct folio *);
    void (*invalidate_folio)(struct folio *, size_t, size_t);
    /* ... */
};
```

Writeback: `wakeup_flusher_threads()` → `do_writepages()` → filesystem → block layer.

---

## 7. epoll

`fs/eventpoll.c`:

- `epoll_create1` allocates `eventpoll`.
- `epoll_ctl(ADD)` calls `vfs_poll` and registers `ep_poll_callback`.
- `epoll_wait` sleeps on `wq` until ready.
- Readiness comes from `file->f_op->poll`.

This is the VFS's event mechanism, reused by `io_uring`, `eventfd`, and drivers.

---

## 8. Special filesystems

| FS | `file_operations` |
|---|---|
| procfs | `proc_reg_file_ops` |
| sysfs | `sysfs_file_ops` |
| debugfs | `debugfs_file_operations` |
| tracefs | `tracefs_file_operations` |
| tmpfs | `shmem_file_operations` |

They all plug into the same VFS.

---

## 9. Verify

```bash
strace -e openat,read,write cat /etc/hostname
sudo bpftrace -e 'kprobe:path_openat { @[comm]=count(); }'
cat /proc/self/mountinfo
ls -li /etc/hostname
```

---

## 10. What to notice

1. **Dentry cache** makes path lookup fast.
2. **RCU-walk** avoids locks for cached components.
3. `file_operations` is the **only** interface a driver must implement.
4. The **page cache** is shared by all filesystems.
5. `__randomize_layout` makes struct layout non-ABI.

---

Next: [[07-Networking-Source-Tour]] · Back: [[Source-Analysis-MOC]]
