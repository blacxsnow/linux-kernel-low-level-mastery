---
title: x86-64 Registers and Instructions
tags: [arch, x86-64, assembly, isa]
status: evergreen
---

# 🖥️ x86-64 Registers and Instructions

> [!abstract] The one idea
> x86-64 has 16 general-purpose 64-bit registers, a flags register, and a huge instruction set. You need maybe 30 instructions to read kernel disassembly.

---

## 1. General-purpose registers

| 64-bit | 32-bit | 16-bit | 8-bit | Conventional role |
|---|---|---|---|---|
| `rax` | `eax` | `ax` | `al` | return value, accumulator |
| `rbx` | `ebx` | `bx` | `bl` | callee-saved |
| `rcx` | `ecx` | `cx` | `cl` | 4th arg, loop count, shift |
| `rdx` | `edx` | `dx` | `dl` | 3rd arg, `rdx:rax` |
| `rsi` | `esi` | `si` | `sil` | 2nd arg, source |
| `rdi` | `edi` | `di` | `dil` | 1st arg, destination |
| `rbp` | `ebp` | `bp` | `bpl` | frame pointer |
| `rsp` | `esp` | `sp` | `spl` | stack pointer |
| `r8`–`r15` | `r8d`–`r15d` | `r8w`… | `r8b`… | 5th/6th args, temporaries |

Special:
- `rip` — instruction pointer
- `rflags` — `ZF`, `SF`, `CF`, `OF`, `PF`, `AF`, `DF`, `TF`, `IF`
- `cs`, `ds`, `ss`, `es`, `fs`, `gs` — segment registers (`gs`/`fs` used for per-CPU / TLS)
- `xmm0–15`, `ymm0–15`, `zmm0–31` — SIMD
- `cr0–cr4`, `cr8`, MSRs — control

---

## 2. Addressing modes

```asm
mov  $42, %rax          # immediate
mov  %rbx, %rax         # register
mov  8(%rbp), %rax      # base + displacement
mov  (%rax,%rbx,4), %rcx # base + index*scale
mov  -16(%rbp,%rsi,8), %rdx
lea  8(%rdi,%rsi,4), %rax # compute address, no load
```

Syntax note: this is **AT&T** (source, destination; `%` registers; `$` immediates). The kernel uses AT&T in `.S` files. `objdump` defaults to AT&T; use `-M intel` for Intel syntax (`mov rax, [rbp+8]`).

---

## 3. Common instructions

| Category | Instructions |
|---|---|
| Move | `mov`, `movzx`, `movsx`, `lea`, `push`, `pop`, `xchg` |
| Arithmetic | `add`, `sub`, `imul`, `mul`, `idiv`, `div`, `inc`, `dec`, `neg` |
| Logic | `and`, `or`, `xor`, `not`, `test` |
| Shift | `shl`, `shr`, `sar`, `rol`, `ror` |
| Compare | `cmp`, `test` |
| Branch | `jmp`, `je/jz`, `jne/jnz`, `jl`, `jg`, `jle`, `jge`, `ja`, `jb` |
| Call | `call`, `ret`, `leave`, `syscall`, `sysret`, `int`, `iretq` |
| String | `movs`, `stos`, `lods`, `scas`, `rep` prefix |
| Atomic | `lock` prefix, `cmpxchg`, `xadd`, `xchg` |
| SIMD | `movdqa`, `paddd`, `vaddps`, `vmovdqu` |
| System | `rdmsr`, `wrmsr`, `cpuid`, `rdtsc`, `invlpg`, `cli`, `sti` |

---

## 4. Reading a function

```c
int add(int a, int b) { return a + b; }
```

```asm
add:
    lea    (%rdi,%rsi,1),%eax    # eax = edi + esi
    ret
```

With `-O0`:

```asm
add:
    push   %rbp
    mov    %rsp,%rbp
    mov    %edi,-0x4(%rbp)
    mov    %esi,-0x8(%rbp)
    mov    -0x4(%rbp),%eax
    add    -0x8(%rbp),%eax
    pop    %rbp
    ret
```

---

## 5. Flags and conditionals

```asm
cmp  %rsi, %rdi      # computes rdi - rsi, sets flags
jl   .less           # jump if rdi < rsi (signed)
```

| Flag | Meaning |
|---|---|
| `ZF` | result zero |
| `SF` | result negative |
| `CF` | unsigned carry/borrow |
| `OF` | signed overflow |
| `PF` | parity |

Signed vs unsigned jumps: `jl/jg` use `SF^OF`; `jb/ja` use `CF`.

---

## 6. The syscall instruction

```asm
mov  $1, %eax        # __NR_write
mov  $1, %edi        # fd = 1
lea  msg(%rip), %rsi # buf
mov  $len, %edx      # count
syscall              # → kernel
# return in %rax; negative errno on error
```

The kernel entry is `entry_SYSCALL_64` in `arch/x86/entry/entry_64.S:87`. It swaps `gs` to kernel, saves registers into `pt_regs`, and calls `do_syscall_64()` (`arch/x86/entry/syscall_64.c:84`).

> [!warning] `syscall` clobbers `rcx` and `r11`
> The CPU stores the return RIP in `rcx` and RFLAGS in `r11`. That's why the 4th syscall argument uses `r10`, not `rcx`.

---

## 7. Privileged instructions

| Instruction | Effect | Ring |
|---|---|---|
| `cli` / `sti` | disable/enable interrupts | 0 |
| `hlt` | halt until interrupt | 0 |
| `lgdt` / `lidt` | load GDT/IDT | 0 |
| `mov %cr3` | load page-table root | 0 |
| `invlpg` | invalidate TLB entry | 0 |
| `wrmsr` / `rdmsr` | model-specific registers | 0 |
| `in` / `out` | port I/O | 0 (or IOPL) |

User mode executing these raises `#GP` (general protection fault).

---

## 8. Endianness and data

x86 is little-endian. A 64-bit value `0x1122334455667788` in memory:

```
88 77 66 55 44 33 22 11
```

`mov` does not care about sign; `movsx` sign-extends, `movzx` zero-extends.

---

## 9. Exercises

1. Compile `int f(int,int)` with `-O0` and `-O2`; annotate the assembly.
2. Write a function with 8 args; find stack arguments.
3. Use `lea` to compute `x*5 + 3` without `imul`.
4. Disassemble a `switch`; identify the jump table.
5. Write a raw `write(2)` syscall in assembly.
6. Explain the difference between `mov` and `lea`.

---

Next: [[03-Calling-Conventions-and-Stack-Frames]] · Back: [[Architecture-MOC]]
