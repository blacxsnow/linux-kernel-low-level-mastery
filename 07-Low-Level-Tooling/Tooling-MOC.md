---
title: Tooling MOC
aliases: [Tooling Track, Low-Level Tools]
tags: [moc, tooling]
status: evergreen
---

# 🧰 Low-Level Tooling

> [!abstract] Why tools
> You cannot debug what you cannot see. Compilers, linkers, debuggers, disassemblers, tracers, and sanitizers are the microscope and scalpel of systems work.

---

## Syllabus

| # | Note | Tool |
|---|---|---|
| 01 | [[01-Toolchain-and-Build]] | gcc/clang, ld, make |
| 02 | [[02-ELF-and-Linking]] | ELF, symbols, PLT/GOT, loader |
| 03 | [[03-GDB-and-Debugging]] | gdb, core dumps, kgdb |
| 04 | [[04-Objdump-NM-Readelf]] | binary inspection |
| 05 | [[05-Perf-and-Ftrace]] | profiling, tracing |
| 06 | [[06-Sanitizers-and-Static-Analysis]] | ASan/UBSan/TSan, clang-tidy |
| 07 | [[07-QEMU-and-Virtualization]] | VMs, KVM, virtio |
| 08 | [[08-Cheat-Sheet]] | one-page reference |

---

## The toolbox

```mermaid
flowchart LR
    SRC[Source] --> CC[Compiler]
    CC --> AS[Assembler]
    AS --> OBJ[Object .o]
    OBJ --> LD[Linker]
    LD --> EXE[ELF]
    EXE --> LOAD[Loader]
    EXE --> DBG[gdb]
    OBJ --> INSPECT[objdump/readelf/nm]
    EXE --> PERF[perf/ftrace/BPF]
```

| Task | Tool |
|---|---|
| Compile | `gcc`, `clang`, `ccache` |
| Link | `ld`, `ld.lld`, `gold`, `mold` |
| Inspect object | `objdump`, `readelf`, `nm`, `size`, `strings` |
| Debug | `gdb`, `lldb`, `valgrind`, `rr` |
| Trace | `strace`, `ltrace`, `perf`, `ftrace`, `bpftrace` |
| Memory | `valgrind`, ASan, `heaptrack`, `massif` |
| Race | TSan, `helgrind`, KCSAN |
| Static | `clang-tidy`, `cppcheck`, `sparse`, `smatch`, `coverity` |
| Virtualise | `qemu`, KVM, `firecracker` |
| Package | `pkg-config`, CMake, Meson |

---

## Learning by breaking

1. Compile with every warning; fix them.
2. Read the assembly.
3. Inspect the ELF.
4. Step through in gdb.
5. Run sanitizers.
6. Profile.
7. Compare before/after.

---

Next: [[01-Toolchain-and-Build]]
