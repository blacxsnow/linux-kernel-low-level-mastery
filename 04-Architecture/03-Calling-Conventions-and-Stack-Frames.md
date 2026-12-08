---
title: Calling Conventions and Stack Frames
tags: [arch, abi, stack, assembly]
status: evergreen
---

# 📚 Calling Conventions and Stack Frames

> [!abstract] The one idea
> The ABI is a **contract** between caller and callee: argument registers, return register, callee-saved registers, stack alignment, and who cleans up. Break it and you get crashes that only appear across compilation units.

---

## 1. System V AMD64 ABI (Linux, macOS, BSD)

### Integer/pointer arguments

| Arg | Register |
|---|---|
| 1 | `rdi` |
| 2 | `rsi` |
| 3 | `rdx` |
| 4 | `rcx` |
| 5 | `r8` |
| 6 | `r9` |
| 7+ | stack (right to left) |

### Return

- `rax` — integer/pointer
- `rdx:rax` — 128-bit
- `xmm0` — floating point
- `xmm0:xmm1` — `__m128`

### Callee-saved

`rbx`, `rbp`, `r12`, `r13`, `r14`, `r15`, `rsp`.

### Caller-saved

`rax`, `rcx`, `rdx`, `rsi`, `rdi`, `r8`–`r11`, all vector registers.

> [!important] Stack alignment
> At the `call` instruction, `rsp` must be **16-byte aligned**. After `call` pushes the return address, the callee sees `rsp % 16 == 8`. Prologues `push %rbp` restore alignment to 16.

---

## 2. Prologue and epilogue

```asm
foo:
    push   %rbp             # save caller's frame pointer
    mov    %rsp, %rbp       # establish frame
    sub    $0x20, %rsp      # allocate locals (multiple of 16)
    mov    %edi, -0x4(%rbp) # spill arg
    ...
    leave                   # mov rbp,rsp; pop rbp
    ret
```

With `-fomit-frame-pointer` (default at `-O1+`), `rbp` is free as a general register; debuggers use DWARF unwind info instead.

### Frame layout

```
        higher addresses
   ┌──────────────────────┐
   │ caller's locals      │
   ├──────────────────────┤
   │ 7th+ arguments       │
   ├──────────────────────┤
   │ return address       │ ← rsp at callee entry
   ├──────────────────────┤
   │ saved rbp            │ ← rbp
   ├──────────────────────┤
   │ locals / spills      │
   └──────────────────────┘ ← rsp
        lower addresses
```

---

## 3. Passing structs

Small structs (≤ 16 bytes) can be passed in registers, split across two. Larger structs are passed **by hidden pointer** (caller allocates, callee reads), and returned via a hidden pointer in `rdi`.

```c
struct big { long a, b, c; };
struct big f(struct big x);   // x passed by pointer, return via hidden pointer
```

This is why "return by value" of a large struct is not free but is often optimised (RVO/NRVO in C++).

---

## 4. Variadic ABI

For variadic functions, `al` holds the number of vector registers used, so the callee knows whether to save `xmm` registers.

```asm
mov  $0, %al       # no vector args
call printf
```

The callee's prologue spills all argument registers into a register save area; `va_arg` walks it.

---

## 5. The kernel's entry frame: `pt_regs`

On a syscall or interrupt, the CPU does **not** save general-purpose registers. The kernel entry code does, into `struct pt_regs` (`arch/x86/include/asm/ptrace.h`):

```c
struct pt_regs {
    unsigned long r15, r14, r13, r12, rbp, rbx;
    unsigned long r11, r10, r9, r8, rax, rcx, rdx, rsi, rdi;
    unsigned long orig_ax;
    unsigned long rip, cs, eflags, rsp, ss;
};
```

`entry_SYSCALL_64` (`arch/x86/entry/entry_64.S:87`) saves user registers, switches to the kernel stack (via `gs` per-CPU data), and calls `do_syscall_64()` (`arch/x86/entry/syscall_64.c:84`).

> [!tip] Reading a kernel crash
> `RIP`, `RSP`, `RAX`, `RDI` in an oops map directly to `pt_regs`. `RIP` is where it faulted; `RDI`/`RSI` are often the first arguments.

---

## 6. Kernel stack

- Each task has a kernel stack, typically **16 KiB** (4 pages) on x86-64.
- Interrupts and syscalls run on it.
- Deep call chains or large on-stack arrays can overflow it → stack overflow, panic.
- `CONFIG_VMAP_STACK` adds guard pages and virtual mapping to catch overflows.
- `THREAD_SIZE` in `arch/x86/include/asm/page_64_types.h`.

> [!warning] No floating point in the kernel
> The kernel does not save FP/SIMD state on most entry paths. Using `float`/`double` in kernel code can corrupt user state. Use fixed-point or integer math. See `Documentation/core-api/floating-point.rst`.

---

## 7. Kernel vs user ABI differences

| Aspect | User space | Kernel |
|---|---|---|
| Syscall args | `rdi,rsi,rdx,r10,r8,r9` | same |
| Syscall number | `rax` | `rax` |
| Return | `rax` | `rax` (negative errno) |
| Stack | 8 MB typical | 16 KB |
| FPU | available | forbidden on most paths |
| Red zone | 128 bytes usable | **not** usable (interrupts) |
| Calling convention | SysV | SysV + `asmlinkage` |

`asmlinkage` tells the compiler arguments are on the stack (historic 32-bit); on x86-64 it's mostly a marker.

---

## 8. FRED (new in recent x86)

**Flexible Return and Event Delivery** replaces the legacy `syscall`/`iret` model with a unified event-delivery mechanism, separate stacks for different event types, and faster transitions. Linux 7.3 has `arch/x86/entry/entry_fred.c` and `CONFIG_X86_FRED`. You'll see `fred_entry_from_kvm()` in `arch/x86/entry/common.c`.

---

## 9. Exercises

1. Disassemble a function with a struct argument; identify registers vs stack.
2. Write a function with 8 args; map every arg in the disassembly.
3. Break the ABI: declare a function with the wrong prototype in another file; observe.
4. Print `rsp` alignment inside a function.
5. Read `entry_SYSCALL_64` and list the registers saved.
6. Explain why the kernel stack is small.

---

Next: [[04-Cache-Hierarchy-and-Performance]] · Back: [[Architecture-MOC]]
