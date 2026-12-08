---
title: Filesystems Theory
tags: [os, filesystems, storage]
status: evergreen
---

# 🗄️ Filesystems Theory

> [!abstract] The one idea
> A filesystem maps a **hierarchical namespace** (paths) to **persistent blocks** on a device. It must handle allocation, metadata, crash consistency, and performance.

---

## 1. The file abstraction

A file is a named, ordered sequence of bytes with metadata (owner, permissions, timestamps, size). A directory maps names to files.

| Concept | Unix | Windows |
|---|---|---|
| File metadata | inode | MFT record |
| Name | directory entry | directory entry |
| Path separator | `/` | `\` |
| Everything is a file | yes | partially |

---

## 2. Inodes

An **inode** stores metadata and block pointers, not the name.

```c
struct inode {
    umode_t i_mode;          /* type + permissions */
    uid_t i_uid; gid_t i_gid;
    loff_t i_size;
    struct timespec64 i_atime, i_mtime, i_ctime;
    unsigned long i_ino;
    struct super_block *i_sb;
    /* block mapping */
    /* ... */
};
```

Names live in directories; a file can have multiple names (**hard links**). Deleting a name decrements `i_nlink`; data is freed at zero (and no open fds).

**Soft link:** a file containing a path.

---

## 3. Allocation methods

| Method | Idea | Pros | Cons |
|---|---|---|---|
| Contiguous | file in consecutive blocks | fast sequential | external fragmentation |
| Linked | each block points to next | no fragmentation | random access O(n) |
| FAT | linked list of cluster numbers | simple | poor random access |
| Indexed | inode points to block list | random access | metadata overhead |
| Extent-based | (start, length) runs | compact, fast | fragmentation |
| B-tree | tree of extents | scalable | complex |

Modern Linux filesystems (ext4, XFS, btrfs) use **extents** and **B-trees**.

---

## 4. Free space management

- **Bitmap:** one bit per block; simple, cache-friendly.
- **Free list:** linked list of free blocks.
- **B-tree:** free extents (XFS).
- **Space maps:** btrfs.

---

## 5. Directory structures

- Linear list (simple, O(n) lookup).
- Hash table (ext4 with `dir_index`).
- B-tree (XFS, btrfs).
- **Dentry cache** in the kernel caches path→inode mappings.

---

## 6. Crash consistency

A crash between metadata updates can corrupt the filesystem. Solutions:

### Journaling (ext4, XFS)
Write metadata (and optionally data) to a **journal** first, then commit. On crash, replay the journal.

| Mode | Journals | Guarantee |
|---|---|---|
| `data=journal` | data + metadata | strongest, slowest |
| `data=ordered` (default) | metadata; data before commit | data not stale |
| `data=writeback` | metadata only | fastest, weak |

### Copy-on-write (btrfs, ZFS)
Never overwrite live data; write new blocks, then atomically update the root pointer. Crash consistency without a journal; snapshots are free.

### Log-structured (F2FS, NILFS)
Write everything sequentially to a log; garbage-collect later. Great for flash.

### fsync
`fsync(fd)` forces data + metadata to stable storage. `fdatasync` skips metadata not needed for retrieval. **Without fsync, "written" does not mean "durable".**

---

## 7. The VFS abstraction

Linux supports many filesystems through the **Virtual File System**:

```
user: open("/etc/passwd")
  → VFS: path lookup → dentry → inode
    → file->f_op->open()
      → ext4_file_open()
```

Core objects:

| Object | Represents |
|---|---|
| `super_block` | mounted filesystem |
| `inode` | file metadata |
| `dentry` | directory entry (name → inode) |
| `file` | open file description (offset, flags) |
| `file_operations` | per-file methods |
| `inode_operations` | per-inode methods |
| `super_operations` | per-fs methods |
| `address_space` | page cache mapping |

See [[08-VFS-and-File-Objects]] and `include/linux/fs.h`.

---

## 8. Caching

- **Page cache:** file data in RAM, indexed by `(inode, offset)` via XArray.
- **Dentry cache:** path components.
- **Inode cache:** inodes.
- **Writeback:** dirty pages flushed by `kworker` threads.
- **Readahead:** prefetch sequential reads.

```bash
free -h                 # buff/cache
cat /proc/meminfo | grep -E 'Cached|Dirty|Writeback'
sync                    # flush dirty pages
```

---

## 9. Filesystem comparison

| FS | Type | Strengths | Weaknesses |
|---|---|---|---|
| ext4 | journaled | mature, fast, simple | no snapshots/checksums |
| XFS | journaled, B-tree | scalable, parallel | no snapshots (until recently) |
| btrfs | COW, B-tree | snapshots, checksums, compression | complex, slower in some cases |
| ZFS | COW, pooled | integrity, snapshots, RAID | license, memory |
| F2FS | log-structured | flash-optimised | newer |
| tmpfs | RAM | fast, no disk | volatile |
| NFS | network | shared | latency, semantics |
| FAT | simple | universal | no permissions, fragile |

---

## 10. Exercises

1. Create a file, find its inode with `stat`, list its blocks with `filefrag`.
2. Make a hard link and a soft link; compare `ls -li`.
3. Fill a small filesystem; observe ENOSPC.
4. Compare `data=ordered` vs `data=journal` with `mount -o remount`.
5. Crash-test: write, `fsync`, kill power (VM), check.
6. Read `fs/ext4/inode.c` and find the extent mapping.

---

Next: [[06-IPC-and-Synchronization]] · Back: [[OS-Theory-MOC]]
