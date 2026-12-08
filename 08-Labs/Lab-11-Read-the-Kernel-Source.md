---
title: Lab 11 — Read the Kernel Source
tags: [lab, kernel, source, reading]
status: evergreen
difficulty: intermediate
time: 2 h
---

# 🧪 Lab 11 — Read the Kernel Source

> [!abstract] Goal
> Trace one syscall from entry to return in Linux 7.3.8, and produce a source map you can reuse.

**Theory:** [[Study-Method]], [[03-Syscall-Path-Walkthrough]], [[04-System-Calls-and-Entry]]

---

## Step 1 — Set up

```bash
cd ~/src/linux-7.3.8
head -5 Makefile          # 7.3.8
rg --version
```

Optional navigation:

```bash
make cscope tags
# or: bear -- make defconfig && bear -- make -j$(nproc)
```

## Step 2 — Pick a syscall

Start with `openat` (rich path) or `getpid` (short). We'll do `openat`.

```bash
grep -n "openat" arch/x86/entry/syscalls/syscall_64.tbl
```

Expected: `257 common openat sys_openat`.

## Step 3 — Find the definition

```bash
rg -n "SYSCALL_DEFINE.*openat" fs/
```

Follow:

```
sys_openat
  → do_sys_openat2 (fs/open.c:1409)
    → do_filp_open
      → path_openat (fs/namei.c:4985)
        → link_path_walk (fs/namei.c:2584)
          → walk_component (fs/namei.c:2271)
        → open_last_lookups (fs/namei.c:4739)
          → vfs_open
            → file->f_op->open()
```

## Step 4 — Record the trace

For each function, note:

| Field | Example |
|---|---|
| File:line | `fs/namei.c:4985` |
| Purpose | build a `struct file` for a path |
| Locks | `inode->i_rwsem`, RCU for dcache |
| Can sleep? | yes |
| Returns | `struct file *` or `ERR_PTR` |

## Step 5 — Find the object

```bash
rg -n "struct file \{" include/linux/fs.h
rg -n "struct file_operations \{" include/linux/fs.h
```

Explain how `file->f_op` is used in `vfs_open`.

## Step 6 — Follow the error path

```bash
sed -n '1409,1470p' fs/open.c
```

**Question 1:** What happens on `-ENOENT`? On `-EACCES`?

## Step 7 — Verify with tracing

```bash
sudo bpftrace -e 'kprobe:do_sys_open { printf("%s\n", str(arg1)); }'
# or ftrace function_graph
```

**Question 2:** Does the trace match your call chain?

## Step 8 — Write the map

Produce a one-page diagram (Mermaid or Excalidraw) of the path, with locks and sleep points.

**Question 3:** Where can the syscall block? Where does it copy to/from user?

---

## Deliverable

A `Source-Reading-Note` with:

- call chain (file:line)
- object lifetime
- locking
- error paths
- verification trace
- one diagram

## Stretch

- Trace `read` through ext4 to `submit_bio`.
- Trace a page fault through `handle_mm_fault`.
- Trace a TCP packet through `tcp_v4_rcv`.

---

Back: [[Labs-MOC]] · Next: [[Source-Analysis-MOC]]
