---
title: Source Analysis MOC
aliases: [Source Tours]
tags: [moc, source, kernel]
status: evergreen
---

# 🔬 Source Analysis — Linux 7.3.8

> [!abstract] What this track is
> Not summaries — **traces**. Each note follows a concrete request through real files and line numbers in the Linux 7.3.8 tarball, with excerpts you can verify.

---

## Source identity

| Field | Value |
|---|---|
| Version | 7.3.8 (stable) |
| Released | 2026-12-06 |
| Codename | *Baby Opossum Posse* |
| Tarball | `linux-7.3.8.tar.xz` |
| SHA-256 | `92e118f37ec9971bb20f91144cc5907fac4af7899f60109681ce2462e0e22eec` |
| Extracted files | 96,006 |
| Extracted size | ~1.8 GB |
| Source path used | `~/src/linux-7.3.8` |

---

## Notes

| # | Note | Trace |
|---|---|---|
| 00 | [[00-Methodology]] | how to read the source |
| 01 | [[01-Kernel-Version-and-Metrics]] | measured anatomy |
| 02 | [[02-Boot-Path-Walkthrough]] | firmware → init |
| 03 | [[03-Syscall-Path-Walkthrough]] | `openat` / `read` |
| 04 | [[04-Scheduler-Source-Tour]] | `__schedule` → EEVDF |
| 05 | [[05-Memory-Management-Source-Tour]] | fault → page → slab |
| 06 | [[06-VFS-Source-Tour]] | path lookup → `read_iter` |
| 07 | [[07-Networking-Source-Tour]] | socket → NAPI |
| 08 | [[08-Driver-Model-Tour]] | bus → probe |
| 09 | [[09-Rust-and-BPF-in-7.3]] | 496 `.rs`, verifier |
| 10 | [[10-Source-Map]] | index of key symbols |

---

## How to verify any claim

```bash
cd linux-7.3.8
sed -n '987,1010p' init/main.c
rg -n "handle_mm_fault" mm/memory.c
```

Line numbers are from the 7.3.8 tarball; they **will drift** in other versions. Always re-grep when you upgrade.

---

## The rule

> [!important] One request, one trace
> Pick a syscall, a packet, a page fault, or a disk read. Follow it until it returns. That is how kernel knowledge sticks.

---

Back: [[Kernel-MOC]] · Next: [[00-Methodology]]
