---
title: Filesystems and the Block Layer
tags: [kernel, filesystem, block, bio, ext4, btrfs]
status: evergreen
---

# 💾 Filesystems and the Block Layer

> [!abstract] The one idea
> A filesystem turns files into **blocks**; the block layer turns blocks into **requests**; the driver turns requests into **device commands**. Caching and scheduling decide how fast that pipeline feels.

---

## 1. The I/O path

```mermaid
flowchart TD
    A[read/write] --> B[VFS]
    B --> C[Page cache]
    C -->|hit| D[copy to user]
    C -->|miss| E[Filesystem]
    E --> F[Block layer]
    F --> G[I/O scheduler]
    G --> H[Device driver]
    H --> I[Disk / NVMe]
    I --> J[Interrupt / completion]
    J --> C
```

---

## 2. The block layer

| Object | Meaning |
|---|---|
| `struct block_device` | a block device |
| `struct gendisk` | a disk |
| `struct request_queue` | queue of requests |
| `struct bio` | a description of I/O (pages, sectors) |
| `struct request` | a bio (or merged bios) scheduled to a device |
| `struct blk_mq_tags` | multiqueue tags |

`submit_bio()` sends I/O. **blk-mq** provides per-CPU software queues and hardware queues, scaling to NVMe.

```c
struct bio *bio = bio_alloc(bdev, nr_pages, op, GFP_KERNEL);
bio->bi_iter.bi_sector = sector;
bio_add_page(bio, page, len, offset);
submit_bio(bio);
```

---

## 3. I/O schedulers

| Scheduler | Idea | Use |
|---|---|---|
| `none` | no reordering (FIFO) | NVMe, fast devices |
| `mq-deadline` | deadline + merge | general |
| `kyber` | token-based latency control | fast devices |
| `bfq` | budget fair queueing | interactivity, desktops |

```bash
cat /sys/block/nvme0n1/queue/scheduler
echo mq-deadline | sudo tee /sys/block/sda/queue/scheduler
```

For NVMe, `none` is usually best; for spinning disks, `mq-deadline`/`bfq` reduce seek.

---

## 4. ext4

- Journaled, extent-based, backward-compatible with ext2/3.
- **Extents** map logical to physical runs.
- **Delayed allocation** improves layout.
- **Multi-block allocator**, flex groups.
- **HTree** indexed directories.
- Journal modes: `journal`, `ordered` (default), `writeback`.

Key files: `fs/ext4/inode.c` (extent mapping), `fs/ext4/extents.c`, `fs/ext4/balloc.c`, `fs/ext4/journal.c`.

```bash
tune2fs -l /dev/sda1
debugfs -R "stat /etc/passwd" /dev/sda1
filefrag -v /etc/passwd
```

---

## 5. btrfs

- **Copy-on-write** B-tree filesystem.
- Snapshots, subvolumes, checksums, compression, RAID.
- No journal; atomic root pointer update.
- `btrfs balance`, `scrub`, `send/receive`.

```bash
btrfs subvolume snapshot /home /home/snap
btrfs filesystem df /
btrfs scrub start /
```

Trade-off: metadata overhead and fragmentation under some workloads.

---

## 6. XFS

- Journaled, B-tree, extent-based; excellent for large files and parallel I/O.
- Allocation groups (AGs) for scalability.
- Online growth, reflink (COW) support.
- No built-in snapshots (until recent reflink-based tooling).

Key files: `fs/xfs/libxfs/`, `fs/xfs/xfs_iomap.c`.

---

## 7. Other filesystems

| FS | Niche |
|---|---|
| F2FS | flash / mobile |
| NILFS2 | log-structured |
| OCFS2 | cluster |
| GFS2 | cluster |
| NFS | network |
| CIFS/SMB | Windows shares |
| FUSE | user-space FS |
| overlayfs | containers |
| erofs | read-only, compressed (Android) |
| squashfs | read-only embedded |
| tmpfs | RAM |

---

## 8. Page cache and writeback

- Reads populate the page cache; writes dirty folios.
- `bdflush`/`kworker` writeback threads flush dirty pages.
- Tunables: `vm.dirty_ratio`, `vm.dirty_background_ratio`, `vm.dirty_expire_centisecs`.
- `sync`, `fsync`, `fdatasync`, `sync_file_range`.

```bash
vmstat 1
iostat -x 1
cat /proc/meminfo | grep -E 'Dirty|Writeback'
```

> [!warning] `write()` does not mean durable
> Data is in the page cache until writeback. Use `fsync()` for durability; even then, the disk's write cache may lie unless barriers/FUA are honoured.

---

## 9. Direct I/O and io_uring

- **Buffered I/O** goes through the page cache (default).
- **Direct I/O** (`O_DIRECT`) bypasses the cache, requires alignment.
- **io_uring** submits many async I/Os with minimal syscalls; supports buffered and direct.

```c
int fd = open(path, O_RDONLY | O_DIRECT);
void *buf; posix_memalign(&buf, 4096, 4096);
```

See [[18-io_uring]].

---

## 10. Crash consistency

| Mechanism | How |
|---|---|
| Journaling | write intent log, replay on crash |
| COW | never overwrite live blocks; atomic root |
| Checksums | detect corruption (btrfs, ZFS) |
| Barriers/FUA | order writes to stable media |
| `fsync` | force durability |

Test with a VM: write, `fsync`, kill power, remount. See `xfstests`, `dm-flakey`, `scsi_debug`.

---

## 11. Exercises

1. `filefrag -v` a file; explain extents.
2. Compare `none` vs `mq-deadline` with `fio`.
3. Create a btrfs snapshot and roll back.
4. Trace `submit_bio` with `bpftrace`.
5. Measure buffered vs `O_DIRECT` throughput.
6. Crash-test ext4 with `dm-flakey`.

---

Next: [[10-Interrupts-and-Timers]] · Back: [[Kernel-MOC]]
