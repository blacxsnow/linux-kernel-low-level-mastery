---
title: Labs MOC
tags: [moc, labs]
status: evergreen
---

# 🧪 Labs

> [!warning] Safety
> Labs 01–07 and 09–11 are safe user-space exercises (09/10 observe the kernel). **Lab 08 loads a kernel module** — do it in a VM or disposable machine only.

---

## Lab index

| # | Lab | Skills |
|---|---|---|
| 01 | [[Lab-01-Hello-World-Toolchain]] | compile, link, inspect, debug |
| 02 | [[Lab-02-Pointers-and-Memory-Layout]] | pointers, structs, maps |
| 03 | [[Lab-03-Build-a-Malloc]] | allocators, free lists |
| 04 | [[Lab-04-Syscalls-From-Scratch]] | asm, syscall ABI |
| 05 | [[Lab-05-Fork-and-Exec]] | processes, pipes, wait |
| 06 | [[Lab-06-Threads-and-Races]] | pthreads, atomics, TSan |
| 07 | [[Lab-07-Mmap-and-Page-Faults]] | VM, COW, faults |
| 08 | [[Lab-08-Kernel-Module-Hello]] | modules, Kbuild, dmesg |
| 09 | [[Lab-09-Tracing-with-ftrace]] | ftrace, tracepoints |
| 10 | [[Lab-10-eBPF-Observer]] | BPF, bpftrace, libbpf |
| 11 | [[Lab-11-Read-the-Kernel-Source]] | source navigation |

---

## How to do a lab

1. Read the goal and the theory links.
2. **Predict** the result before running.
3. Type the code (don't copy-paste).
4. Run, measure, break it.
5. Answer the questions.
6. Fill in [[Lab-Report]].

> [!tip] Keep a lab journal
> One note per lab, linked from [[Progress-Tracker]]. Future-you will thank present-you.

---

## Environment

- Linux VM (Fedora/Ubuntu) with `gcc`, `make`, `gdb`, `strace`, `perf`, `bpftrace`, `qemu`.
- Kernel source at `~/src/linux-7.3.8`.
- A snapshot you can roll back.

---

Back: [[Home]]
