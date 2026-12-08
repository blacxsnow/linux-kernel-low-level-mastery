---
title: Kernel Version and Metrics
tags: [source, metrics, version]
status: evergreen
---

# 📊 Kernel Version and Metrics (7.3.8)

> [!abstract] Measured anatomy
> Every number here was produced from the actual `linux-7.3.8` tarball. Reproduce the commands yourself.

---

## 1. Identity

```bash
head -6 Makefile
```

```
VERSION = 7
PATCHLEVEL = 3
SUBLEVEL = 8
EXTRAVERSION =
NAME = Baby Opossum Posse
```

| Field | Value |
|---|---|
| Version | 7.3.8 |
| Released | 2026-12-06 |
| Codename | Baby Opossum Posse |
| Mainline then | 7.4-rc6 (2026-12-06) |
| Tarball SHA-256 | `92e118f37ec9971bb20f91144cc5907fac4af7899f60109681ce2462e0e22eec` |
| Extracted files | 96,006 |
| Extracted size | ~1.8 GB |

---

## 2. Code volume

```bash
for ext in c h S rs py pl sh; do
  n=$(find . -name "*.$ext" -type f | wc -l)
  l=$(find . -name "*.$ext" -type f -print0 | xargs -0 cat | wc -l)
  echo "$ext files=$n lines=$l"
done
```

| Ext | Files | Lines |
|---|---:|---:|
| `.c` | 37,384 | 26,779,289 |
| `.h` | 27,171 | 10,964,181 |
| `.S` | 1,339 | 371,532 |
| `.rs` | 496 | 191,815 |
| `.py` | 432 | 125,681 |
| `.pl` | 52 | 41,391 |
| `.sh` | 1,157 | 222,733 |

C + headers ≈ **37.7 million lines**. For comparison, a novel is ~100K words.

> [!note] Counting caveat
> `cat | wc -l` counts newlines; files without a trailing newline are undercounted by one. The figures are accurate to <0.01%.

---

## 3. File types

| Extension | Count |
|---|---:|
| `.c` | 37,384 |
| `.h` | 27,171 |
| `.yaml` | 5,782 |
| `.rst` | 4,064 |
| `.dts` | 3,687 |
| `.dtsi` | 2,775 |
| `.S` | 1,339 |
| `.sh` | 1,157 |
| `.json` | 1,055 |
| `.rs` | 496 |
| `.py` | 432 |

Device-tree source (`.dts`/`.dtsi`) is a huge fraction — hardware description, not code.

---

## 4. Top-level size

```bash
du -sh */ | sort -rh | head
```

| Dir | Size |
|---|---:|
| `drivers/` | 1.2 G |
| `arch/` | 165 M |
| `tools/` | 102 M |
| `Documentation/` | 82 M |
| `include/` | 62 M |
| `sound/` | 56 M |
| `fs/` | 51 M |
| `net/` | 38 M |
| `kernel/` | 17 M |
| `lib/` | 12 M |
| `rust/` | 7.1 M |
| `mm/` | 6.6 M |
| `scripts/` | 5.2 M |
| `security/` | 4.1 M |
| `crypto/` | 3.7 M |
| `block/` | 2.2 M |
| `io_uring/` | 932 K |
| `ipc/` | 276 K |
| `init/` | 236 K |

---

## 5. Drivers dominate

```bash
du -sh drivers/*/ | sort -rh | head
```

| Driver dir | Size |
|---|---:|
| `gpu/` | 617 M |
| `net/` | 161 M |
| `media/` | 50 M |
| `scsi/` | 32 M |
| `clk/` | 28 M |
| `pinctrl/` | 20 M |
| `usb/` | 18 M |
| `accel/` | 15 M |
| `infiniband/` | 14 M |
| `iio/` | 13 M |
| `staging/` | 12 M |

`drivers/gpu/` alone is about **a third of the whole tree**. Most of it is register tables and hardware descriptions.

---

## 6. Filesystems

| FS | Size |
|---|---:|
| `xfs/` | 6.8 M |
| `btrfs/` | 5.1 M |
| `smb/` | 4.0 M |
| `ocfs2/` | 2.8 M |
| `nfs/` | 2.5 M |
| `ext4/` | 2.1 M |
| `nfsd/` | 1.6 M |
| `f2fs/` | 1.5 M |
| `ntfs/` | 1.4 M |

---

## 7. Architectures (21)

```
alpha arc arm arm64 csky hexagon loongarch m68k microblaze
mips nios2 openrisc parisc powerpc riscv s390 sh sparc um x86 xtensa
```

`arch/x86` is the largest and most relevant for this vault.

---

## 8. Build and docs

| Metric | Count |
|---|---:|
| `Kconfig*` files | 1,945 |
| `Makefile` / `Kbuild` | 3,351 |
| Documentation `.rst` | 4,042 |
| `.yaml` bindings | 5,782 |

The kernel is as much a **configuration system** and **documentation project** as a codebase.

---

## 9. Biggest single C files

```bash
find . -name '*.c' -printf '%s %p\n' | sort -rn | head
```

By lines, the largest are hardware tables (e.g. `drivers/net/wireless/realtek/rtw89/rtw8852c_table.c` at ~57K lines). They are data, not logic — a reminder to judge code by complexity, not line count.

---

## 10. Key file sizes

| File | Lines |
|---|---:|
| `kernel/sched/core.c` | 11,386 |
| `mm/memory.c` | 7,834 |
| `fs/namei.c` | 6,586 |
| `kernel/sched/sched.h` | 4,281 |
| `kernel/fork.c` | 3,463 |
| `net/socket.c` | 3,852 |
| `include/linux/fs.h` | 3,694 |
| `include/linux/sched.h` | 2,551 |
| `include/linux/mm_types.h` | 2,018 |
| `mm/mmap.c` | 1,894 |
| `fs/read_write.c` | 1,826 |
| `init/main.c` | 1,706 |
| `kernel/bpf/verifier.c` | 21,831 |
| `lib/maple_tree.c` | 7,229 |

---

## 11. Version history context

| Release | Notable |
|---|---|
| 2.6 | long-lived, modular |
| 3.x | 10 years, containers |
| 4.x | eBPF, io_uring (5.1) |
| 5.x | io_uring, BPF, folios |
| 6.x | Rust (6.1), EEVDF (6.6), maple tree |
| 7.x | current line, 7.3.8 studied here |

---

## 12. Reproduce everything

```bash
mkdir -p ~/src && cd ~/src
curl -LO https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.3.8.tar.xz
sha256sum linux-7.3.8.tar.xz
tar -xf linux-7.3.8.tar.xz
cd linux-7.3.8
head -6 Makefile
find . -type f | wc -l
du -sh .
find . -name '*.c' | wc -l
find . -name '*.rs' | wc -l
```

---

Next: [[02-Boot-Path-Walkthrough]] · Back: [[Source-Analysis-MOC]]
