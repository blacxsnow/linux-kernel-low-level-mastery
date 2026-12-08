---
title: ELF and Linking
tags: [tooling, elf, linker, loader]
status: evergreen
---

# 📦 ELF and Linking

> [!abstract] The one idea
> An ELF file is a **map of sections and segments** plus **symbols and relocations**. The linker resolves symbols and lays out segments; the loader maps them and applies dynamic relocations.

---

## 1. ELF layout

```
┌─────────────────────┐
│ ELF header          │  e_ident, e_type, e_machine, e_entry
├─────────────────────┤
│ Program headers     │  segments (what the loader maps)
├─────────────────────┤
│ .text               │  code
│ .rodata             │  read-only data
│ .data               │  initialised data
│ .bss                │  zero-initialised
│ .plt / .got         │  dynamic linking
│ .dynsym / .dynstr   │  dynamic symbols
│ .symtab / .strtab   │  static symbols (stripped in release)
│ .rela.*             │  relocations
├─────────────────────┤
│ Section headers     │  sections (what the linker sees)
└─────────────────────┘
```

```bash
readelf -h ./app        # header
readelf -S ./app        # sections
readelf -l ./app        # segments
readelf -s ./app        # symbols
readelf -r ./app        # relocations
```

---

## 2. Sections vs segments

| | Section | Segment |
|---|---|---|
| Used by | linker | loader |
| Granularity | fine (.text, .data) | coarse (LOAD, INTERP) |
| Permissions | flags | R/W/X |

A `LOAD` segment usually contains several sections with the same permissions.

---

## 3. Symbols

```bash
nm ./app
nm -D ./app        # dynamic symbols
nm -u ./app        # undefined
```

| Letter | Meaning |
|---|---|
| `T`/`t` | text (global/local) |
| `D`/`d` | data |
| `B`/`b` | bss |
| `R`/`r` | rodata |
| `U` | undefined |
| `W`/`w` | weak |

Symbol names in C are plain (plus platform `_`). C++ mangles them (`_Z3addii`); use `c++filt`.

---

## 4. Relocations

When the compiler emits a call to `printf`, it doesn't know the final address. It emits a **relocation**:

```bash
readelf -r app.o
# R_X86_64_PLT32  printf - 4
```

The linker patches the instruction, or creates a PLT entry.

| Relocation | Use |
|---|---|
| `R_X86_64_PC32` | PC-relative |
| `R_X86_64_PLT32` | call via PLT |
| `R_X86_64_64` | absolute 64-bit |
| `R_X86_64_GOTPCREL` | GOT-relative |
| `R_X86_64_RELATIVE` | base + addend (PIE) |

---

## 5. PLT and GOT

Dynamic linking uses:

- **GOT** (Global Offset Table): addresses of external symbols.
- **PLT** (Procedure Linkage Table): stubs that jump through GOT.

Lazy binding: first call goes through the resolver (`_dl_runtime_resolve`), then GOT is patched. `LD_BIND_NOW=1` disables lazy binding.

```bash
objdump -d -j .plt ./app
readelf -x .got.plt ./app
```

---

## 6. Static vs dynamic

| | Static | Dynamic |
|---|---|---|
| Libraries | copied into binary | `.so` at runtime |
| Loader | none | `ld.so` |
| Symbol resolution | link time | load time / lazy |
| Size | larger | smaller |
| ASLR | still works (PIE) | works |
| `ldd` | "not a dynamic executable" | lists libs |

```bash
file app
ldd app
readelf -d app | grep NEEDED
```

---

## 7. PIE, PIC and ASLR

- **PIC** (`-fPIC`): code works at any address (uses GOT/PLT).
- **PIE** (`-pie`): executable is position-independent.
- **ASLR**: kernel randomises load base.

```bash
readelf -h app | grep Type   # DYN (PIE) vs EXEC
cat /proc/sys/kernel/randomize_va_space
```

Disable for debugging: `setarch $(uname -m) -R ./app`.

---

## 8. The loader

`ld.so` (glibc) or `ld-musl.so`:

1. Read the ELF header and `PT_INTERP`.
2. Map the executable and libraries.
3. Apply RELRO relocations.
4. Resolve symbols (eager or lazy).
5. Call `init` arrays.
6. Jump to entry (`_start`).

```bash
LD_DEBUG=libs ./app
LD_DEBUG=reloc ./app
LD_PRELOAD=./hook.so ./app
```

`LD_PRELOAD` is how `malloc` replacements (jemalloc, tcmalloc) and profilers work.

---

## 9. `_start` and libc init

The real entry is `_start`, not `main`:

```asm
_start:
    xor %ebp, %ebp
    mov %rdx, %r9          # rtld_fini
    pop %rsi               # argc
    mov %rsp, %rdx         # argv
    and $-16, %rsp
    call __libc_start_main
    hlt
```

`__libc_start_main` runs constructors, sets up TLS, then calls `main`.

---

## 10. Inspecting a binary

```bash
file app
size app                 # text/data/bss
readelf -a app
objdump -d app
objdump -s -j .rodata app
strings -a app | head
ldd app
```

`strace ./app` shows the loader and syscalls.

---

## 11. Exercises

1. Compile with `-static` and `-shared`; compare `file`, `ldd`, `size`.
2. Dump sections and map them to segments.
3. Find `main` in `nm` and disassemble it.
4. Trace lazy binding with `LD_DEBUG=bindings`.
5. Build a PIE and a non-PIE binary; compare `readelf -h`.
6. Write a `LD_PRELOAD` hook for `write`.

---

Next: [[03-GDB-and-Debugging]] · Back: [[Tooling-MOC]]
