---
title: Assembly to C
tags: [arch, assembly, inline-asm]
status: evergreen
---

# 🔧 Assembly to C

> [!abstract] The one idea
> You rarely write whole programs in assembly, but you must **read** it and occasionally **write** small pieces (barriers, MSRs, syscalls). Inline assembly is a contract with the compiler about inputs, outputs, and clobbers.

---

## 1. AT&T vs Intel syntax

| Aspect | AT&T | Intel |
|---|---|---|
| Operand order | `src, dst` | `dst, src` |
| Registers | `%rax` | `rax` |
| Immediates | `$42` | `42` |
| Memory | `8(%rbp)` | `[rbp+8]` |
| Size | suffix (`movq`) | `mov qword ptr` |

```bash
objdump -d -M intel ./a.out      # Intel syntax
gcc -S -masm=intel f.c           # Intel output
```

---

## 2. Reading compiler output

```c
long sum(const long *a, long n) {
    long s = 0;
    for (long i = 0; i < n; i++) s += a[i];
    return s;
}
```

`gcc -O2 -S`:

```asm
sum:
    xor    %eax, %eax          # s = 0
    test   %rsi, %rsi          # n == 0?
    jle    .L2
    xor    %edx, %edx          # i = 0
.L3:
    add    (%rdi,%rdx,8), %rax # s += a[i]
    inc    %rdx
    cmp    %rsi, %rdx
    jl     .L3
.L2:
    ret
```

The compiler vectorises with `-O3 -march=native` (look for `vpaddq`, `vmovdqu`).

---

## 3. Inline assembly: the basics

```c
static inline unsigned long rdtsc(void)
{
    unsigned int lo, hi;
    asm volatile("rdtsc" : "=a"(lo), "=d"(hi));
    return ((unsigned long)hi << 32) | lo;
}
```

Syntax:

```c
asm [volatile] ( "template"
                 : output operands
                 : input operands
                 : clobbers );
```

- `volatile` — don't reorder/remove even if outputs unused.
- `"=a"(lo)` — output in `rax`, bound to `lo`.
- `"r"(x)` — input in any general register.
- `"m"(var)` — memory operand.
- `"i"(42)` — immediate.
- `"memory"` clobber — compiler barrier for memory.

---

## 4. Common constraint letters

| Letter | Register/class |
|---|---|
| `r` | general register |
| `a`, `b`, `c`, `d` | `rax`, `rbx`, `rcx`, `rdx` |
| `S`, `D` | `rsi`, `rdi` |
| `m` | memory |
| `i`, `n` | immediate |
| `g` | general (reg/mem/imm) |
| `x` | SSE register |
| `=&r` | early-clobber output |

---

## 5. Examples

### Atomic add (conceptual)

```c
static inline void atomic_inc(int *p)
{
    asm volatile("lock incl %0" : "+m"(*p) : : "memory");
}
```

### Full barrier

```c
static inline void mb(void) { asm volatile("mfence" : : : "memory"); }
```

### Halt

```c
static inline void halt(void) { asm volatile("hlt"); }
```

### CPUID

```c
static inline void cpuid(unsigned leaf, unsigned *a, unsigned *b,
                         unsigned *c, unsigned *d)
{
    asm volatile("cpuid"
                 : "=a"(*a), "=b"(*b), "=c"(*c), "=d"(*d)
                 : "a"(leaf), "c"(0));
}
```

### `asm goto` (jump out of asm)

```c
asm goto("1: ...; jmp %l[out]" : : : : out);
```

Used by static keys and jump labels.

---

## 6. Compiler barriers vs CPU barriers

| Barrier | Prevents | Example |
|---|---|---|
| `barrier()` | compiler reordering | `asm volatile("" ::: "memory")` |
| `smp_mb()` | CPU + compiler reordering | `mfence` / `dmb` |
| `smp_rmb()` | read ordering | |
| `smp_wmb()` | write ordering | |
| `READ_ONCE`/`WRITE_ONCE` | tearing/optimisation | single access |

> [!warning] `volatile` is not a memory barrier
> `volatile` prevents the compiler from removing or reordering *that* access, but the CPU can still reorder. Use `smp_mb()` / atomics for inter-thread ordering.

---

## 7. Kernel assembly macros

`arch/x86/include/asm/linkage.h` and `include/linux/linkage.h`:

```asm
SYM_CODE_START(entry_SYSCALL_64)
    swapgs
    mov    %rsp, PER_CPU_VAR(cpu_tss_rw + TSS_sp2)
    SWITCH_TO_KERNEL_CR3 scratch_reg=%rsp
    mov    PER_CPU_VAR(cpu_current_top_of_stack), %rsp
    pushq  $__USER_DS
    pushq  PER_CPU_VAR(cpu_tss_rw + TSS_sp2)
    pushq  %r11
    pushq  $__USER_CS
    pushq  %rcx
    pushq  %rax
    ...
    call   do_syscall_64
    ...
    sysretq
SYM_CODE_END(entry_SYSCALL_64)
```

Read it in `arch/x86/entry/entry_64.S:87`. It's the literal boundary between user and kernel.

---

## 8. Writing a bootable `_start`

```asm
.global _start
.text
_start:
    mov $1, %rax        # write
    mov $1, %rdi        # stdout
    lea msg(%rip), %rsi
    mov $13, %rdx
    syscall
    mov $60, %rax       # exit
    xor %rdi, %rdi
    syscall

.section .rodata
msg: .ascii "hello, asm!\n"
```

```bash
as -o start.o start.s
ld -o start start.o
./start
```

---

## 9. Debugging assembly

```bash
gdb ./a.out
(gdb) layout asm
(gdb) layout regs
(gdb) stepi
(gdb) info registers
(gdb) x/10i $pc
(gdb) disassemble /r main
```

`/r` shows raw bytes alongside instructions.

---

## 10. Exercises

1. Write `rdtsc`, `cpuid`, and `mfence` wrappers.
2. Disassemble a `switch` and identify the jump table.
3. Write a raw syscall in assembly.
4. Compile with `-O0` and `-O2`; annotate both.
5. Write an inline asm `atomic_add` and test with threads.
6. Read `entry_SYSCALL_64` and write a one-page explanation.

---

Next: [[Architecture-Labs]] · Back: [[Architecture-MOC]]
