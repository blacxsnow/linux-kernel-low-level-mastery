---
title: VFS and File Objects
tags: [kernel, vfs, files, dentry, inode]
status: evergreen
---

# 📂 VFS and File Objects

> [!abstract] The one idea
> The Virtual File System is an **interface**, not a filesystem. It defines `super_block`, `inode`, `dentry`, and `file`, and lets ext4, btrfs, procfs, and sockets all look like files.

---

## 1. The four objects

| Object | Header | Represents | Lifetime |
|---|---|---|---|
| `struct super_block` | `include/linux/fs/super_types.h:142` | a mounted filesystem | mount → unmount |
| `struct inode` | `include/linux/fs.h:762` | file metadata | cached, refcounted |
| `struct dentry` | `include/linux/dcache.h:93` | name → inode | cached (dcache) |
| `struct file` | `include/linux/fs.h:1257` | an open file description | open → close |

```c
struct file {
    spinlock_t f_lock;
    fmode_t f_mode;
    const struct file_operations *f_op;
    struct address_space *f_mapping;
    void *private_data;
    struct inode *f_inode;
    unsigned int f_flags;
    const struct cred *f_cred;
    loff_t f_pos;
    /* ... */
} __randomize_layout;
```

Multiple fds can share one `struct file` (`dup`, `fork`); each fd has its own file descriptor entry but the same offset.

---

## 2. `file_operations`

`include/linux/fs.h:1921`:

```c
struct file_operations {
    struct module *owner;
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

A driver or filesystem fills this struct; `file->f_op->read(...)` is the virtual dispatch. See [[13-Device-Drivers]].

---

## 3. Path lookup

`open("/home/user/file")`:

```
sys_openat
  → do_sys_openat2 (fs/open.c:1409)
    → getname_flags
    → do_filp_open
      → path_openat (fs/namei.c:4985)
        → link_path_walk (fs/namei.c:2584)
          → walk_component (fs/namei.c:2271)
            → lookup_fast / lookup_slow
              → dentry cache hit or ->lookup()
        → open_last_lookups (fs/namei.c:4739)
          → vfs_open → file->f_op->open()
```

Components:
- **RCU-walk** for fast cached lookups (no locks).
- **Ref-walk** fallback (locks, may sleep).
- **dentry cache** (dcache) stores name→inode.
- **mount points** are handled by `follow_managed`.

---

## 4. Read and write

`fs/read_write.c`:

```c
ssize_t vfs_read(struct file *file, char __user *buf, size_t count, loff_t *pos)   /* :556 */
{
    if (!(file->f_mode & FMODE_READ)) return -EBADF;
    if (!access_ok(buf, count)) return -EFAULT;
    if (file->f_op->read)
        return file->f_op->read(file, buf, count, pos);
    if (file->f_op->read_iter)
        return new_sync_read(file, buf, count, pos);
    return -EINVAL;
}

ssize_t vfs_write(...)   /* :669 */
```

Regalar files go through `read_iter`/`write_iter` → `generic_file_read_iter`/`generic_file_write_iter` → page cache → block layer.

---

## 5. The page cache and writeback

`struct address_space` connects an inode to its cached pages:

```c
struct address_space {
    struct inode *host;
    struct xarray i_pages;
    unsigned long nrpages;
    const struct address_space_operations *a_ops;
    /* ... */
};
```

- `read_folio` loads a page from storage.
- `writepages` flushes dirty pages.
- `dirty_folio` marks a page dirty.
- Writeback is done by `kworker` threads and throttled by `dirty_ratio`.

`fsync()` forces data + metadata to stable storage.

---

## 6. Mounting

```c
struct super_block *s = sget(fs_type, ...);
s->s_op->alloc_inode(s);
d_make_root(inode);
```

Mount points are `vfsmount` structures in a mount namespace. `mount(2)`, `umount(2)`, `open_tree`, `move_mount` (new mount API).

```bash
findmnt
cat /proc/self/mountinfo
```

---

## 7. Special filesystems

| FS | Purpose |
|---|---|
| `procfs` | process info (`/proc/[pid]`) |
| `sysfs` | devices, drivers, kernel objects |
| `debugfs` | kernel debugging |
| `tracefs` | ftrace |
| `tmpfs` | RAM-backed files |
| `devpts` | pseudo-terminals |
| `cgroup2` | cgroup interface |
| `bpf` | BPF filesystem |
| `configfs` | kernel object configuration |

They implement the same VFS objects with custom `file_operations`.

---

## 8. epoll

`fs/eventpoll.c`:

- `epoll_create1` creates an `eventpoll` object.
- `epoll_ctl(ADD)` registers a file + callback (`ep_poll_callback`).
- `epoll_wait` sleeps on a wait queue until ready.
- Readiness comes from `file->f_op->poll`.

This is how high-performance servers handle thousands of fds.

---

## 9. File descriptors

Per-process `files_struct`:

```c
struct files_struct {
    atomic_t count;
    struct fdtable *fdt;
    struct file __rcu **fd;      /* fd → struct file * */
    /* ... */
};
```

- `open` allocates the lowest free fd.
- `dup`/`dup2` share the `struct file`.
- `fork` copies the table (same `struct file` references).
- `close` drops the reference; the file is released when the last ref goes.

```bash
ls -l /proc/self/fd
```

---

## 10. Exercises

1. Trace `openat` with `bpftrace` and print the path.
2. Read `path_openat` and list the steps.
3. Write a tiny filesystem with `libfuse`; compare with VFS.
4. Inspect `/proc/self/mountinfo` and explain each field.
5. Use `epoll` to wait on a pipe and a socket.
6. Read `vfs_read` and follow the call to `read_iter`.

---

Next: [[09-Filesystems-and-Block-Layer]] · Back: [[Kernel-MOC]]
