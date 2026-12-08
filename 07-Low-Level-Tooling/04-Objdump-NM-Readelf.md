---
title: Objdump, NM and Readelf
tags: [tooling, binutils, elf]
status: evergreen
---

# 🔍 Objdump, NM and Readelf

> [!abstract] The one idea
> These tools read the **object file** directly. They answer: what sections exist, what symbols, what relocations, what instructions, and how big is everything.

---

## 1. `objdump`

```bash
objdump -d app                 # disassemble .text
objdump -d -M intel app        # Intel syntax
objdump -D app                 # all sections
objdump -S app                 # interleave source (with -g)
objdump -t app                 # symbol table
objdump -r app                 # relocations
objdump -s -j .rodata app      # hex dump a section
objdump -h app                 # section headers
objdump -p app                 # private headers (dynamic)
objdump -R app                 # dynamic relocations
objdump -T app                 # dynamic symbols
```

### Reading disassembly

```asm
0000000000001149 <main>:
    1149: f3 0f 1e fa          endbr64
    114d: 48 8d 05 b0 0e 00 00 lea    0xeb0(%rip),%rax   # 2004 <_IO_stdin_used+0x4>
    1154: 48 89 c7             mov    %rax,%rdi
    1157: e8 f4 fe ff ff       call   1050 <puts@plt>
    115c: b8 00 00 00 00       mov    $0x0,%eax
    1161: c3                   ret
```

- Address, bytes, mnemonic, operands.
- `#` comments show resolved addresses.
- `@plt` marks a PLT call.

---

## 2. `nm`

```bash
nm app
nm -C app            # demangle C++
nm -D app            # dynamic
nm -u app            # undefined
nm -S app            # size
nm --size-sort app   # biggest symbols
```

```
0000000000004010 B buf
0000000000001149 T main
                 U printf@GLIBC_2.2.5
```

- `T` text, `D` data, `B` bss, `R` rodata, `U` undefined.
- Lowercase = local, uppercase = global.

---

## 3. `readelf`

```bash
readelf -h app          # ELF header
readelf -S app          # sections
readelf -l app          # segments
readelf -s app          # symbols
readelf -r app          # relocations
readelf -d app          # dynamic section
readelf -n app          # notes (build-id, ABI)
readelf -x .data app    # hex dump
readelf -p .comment app # comments
```

`readelf` is generally more detailed than `objdump -p`.

---

## 4. `size`

```bash
size app
#    text    data     bss     dec     hex filename
#    1234     567      89    1890     762 app
```

`text` + `data` + `bss` (bss is not in the file). Use `size -A` for per-section.

---

## 5. `strings`

```bash
strings -a app | grep -i version
strings -n 8 app
```

Finds readable text, versions, paths, error messages. Useful for malware triage and quick inspection.

---

## 6. `addr2line` and `c++filt`

```bash
addr2line -e app -f -C 0x1149
c++filt _Z3addii
```

Maps an address to file:line and demangles C++.

---

## 7. `pahole`

Shows struct layout, padding, and holes:

```bash
pahole -C task_struct vmlinux
pahole -C file vmlinux
```

```
struct file {
    spinlock_t f_lock;        /* 0 4 */
    ...
    /* XXX 4 bytes hole, try to pack */
    ...
};
```

Also generates BTF (`pahole --btf_encode_detached`).

---

## 8. `bloat-o-meter`

Compares two kernels/objects and reports size changes:

```bash
scripts/bloat-o-meter vmlinux.old vmlinux.new
```

---

## 9. `sparse` and `smatch`

```bash
make C=1              # sparse
make C=2              # sparse, all files
smatch --check ./file.c
```

`sparse` understands `__user`, `__iomem`, `__rcu` annotations and catches address-space bugs. `smatch` is a semantic checker.

---

## 10. Object file map

| Command | Answers |
|---|---|
| `file` | what is this? |
| `size` | how big? |
| `nm` | which symbols? |
| `readelf -h` | ELF type, machine, entry |
| `readelf -S` | sections |
| `readelf -l` | segments |
| `readelf -r` | relocations |
| `objdump -d` | instructions |
| `objdump -S` | source + asm |
| `addr2line` | address → source |
| `pahole` | struct layout |
| `strings` | text |

---

## 11. Exercises

1. Disassemble `main` with and without source.
2. Find the size of `.text`, `.data`, `.bss`.
3. List undefined symbols and their libraries.
4. Use `pahole` to find padding in a struct.
5. Map a crash address to source with `addr2line`.
6. Run `sparse` on a driver and interpret `__user` warnings.

---

Next: [[05-Perf-and-Ftrace]] · Back: [[Tooling-MOC]]
