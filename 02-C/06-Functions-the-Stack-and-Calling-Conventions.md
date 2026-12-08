---
title: Functions, the Stack and Calling Conventions
tags: [c, abi, stack, assembly]
status: evergreen
---

# 📞 Functions, the Stack and Calling Conventions

> [!abstract] The one idea
> A function call is a **contract**: where arguments go, where the return value goes, which registers must be preserved, and who cleans the stack. That contract is the ABI, and the compiler and kernel both depend on it.

---

## 1. Function basics

```c
int add(int a, int b);          /* declaration / prototype */
int add(int a, int b) { return a + b; }  /* definition */

static int helper(void);        /* internal linkage */
extern int global;              /* external linkage */
```

- **Prototype** lets the compiler check types.
- **`static`** at file scope = internal linkage; inside a function = static storage duration.
- **`inline`** is a hint, not a command. The kernel uses `static inline` heavily in headers.
- **`extern`** is default for globals; explicit is documentation.

---

## 2. The stack frame

On x86-64 with `-O0`, a call to `f(a, b)` typically produces:

```asm
push   %rbp
mov    %rsp,%rbp
sub    $0x10,%rsp
mov    %edi,-0x4(%rbp)     ; a
mov    %esi,-0x8(%rbp)     ; b
...
leave
ret
```

Layout (stack grows down):

```
 higher addresses
 ┌──────────────────────┐
 │ caller's frame       │
 ├──────────────────────┤
 │ return address       │  ← pushed by call
 ├──────────────────────┤
 │ saved rbp            │  ← push rbp
 ├──────────────────────┤  ← rbp
 │ locals               │
 │ ...                  │
 └──────────────────────┘  ← rsp
 lower addresses
```

- `call` pushes the return address and jumps.
- `ret` pops it and jumps back.
- `leave` = `mov rbp,rsp; pop rbp`.

> [!tip] See it yourself
> ```bash
> gcc -S -O0 -fno-omit-frame-pointer f.c -o -
> objdump -d --no-show-raw-insn ./a.out | sed -n '/<f>:/,+20p'
> ```

---

## 3. The System V AMD64 ABI (Linux x86-64)

### Argument registers (integer/pointer)

| # | Register | Notes |
|---|---|---|
| 1 | `rdi` | |
| 2 | `rsi` | |
| 3 | `rdx` | |
| 4 | `rcx` | |
| 5 | `r8` | |
| 6 | `r9` | |
| 7+ | stack | pushed right-to-left |

Floating point: `xmm0`–`xmm7`.

Return: `rax` (integer/pointer), `rdx:rax` for 128-bit, `xmm0` for float.

### Callee-saved (must preserve)

`rbx`, `rbp`, `r12`, `r13`, `r14`, `r15`, `rsp`.

### Caller-saved (may be clobbered)

`rax`, `rcx`, `rdx`, `rsi`, `rdi`, `r8`–`r11`, all `xmm`.

> [!warning] The red zone
> User-space code may use the 128 bytes below `rsp` without adjusting it. **Signal handlers and the kernel must not clobber it.** Interrupt entry pushes below `rsp` carefully.

Kernel variant: `arch/x86/include/asm/calling.h` defines `PTREGS`, and `arch/x86/entry/entry_64.S` saves all registers into `struct pt_regs`.

---

## 4. Recursion

```c
long fact(int n) {
    return n <= 1 ? 1 : n * fact(n - 1);
}
```

Every call consumes a frame; deep recursion overflows the stack (typically 8 MB for user space, 16 KB for kernel stacks — 4 pages). The kernel **avoids deep recursion**; it uses explicit stacks/iterators where possible.

**Tail recursion** can be optimised to a jump with `-O2`, but C does not guarantee TCO. Write loops.

---

## 5. Variadic functions

```c
#include <stdarg.h>

int sum(int n, ...)
{
    va_list ap;
    va_start(ap, n);
    int s = 0;
    for (int i = 0; i < n; i++)
        s += va_arg(ap, int);
    va_end(ap);
    return s;
}
```

Caller and callee must agree on types; there is no type safety. `printf` relies on the format string. Kernel uses `va_format` / `vprintk`.

> [!warning] `printf` format mismatches are UB
> `printf("%d", 3.0)` or `%s` with an `int` can crash or leak. Use `-Wformat` (in `-Wall`).

---

## 6. Inline, `static inline`, and macros

```c
static inline int square(int x) { return x * x; }
#define SQUARE(x) ((x) * (x))     /* double-evaluates x! */
```

- Prefer `static inline` in headers: type-safe, debuggable.
- Macros are needed for generic code, stringification (`#x`), token pasting (`##`), and compile-time tricks.
- Kernel `include/linux/minmax.h` uses statement expressions and `__auto_type` to avoid double evaluation.

---

## 7. Name mangling? None.

C symbols are the function name (plus platform prefix `_` on some ABIs). This is why `extern "C"` exists in C++ headers:

```c
#ifdef __cplusplus
extern "C" {
#endif
int kernel_api(void);
#ifdef __cplusplus
}
#endif
```

C++ mangles names (`_Z3addii`) to support overloading; `extern "C"` disables that so C and C++ can link.

---

## 8. Calling into the kernel: syscalls differ

A syscall is **not** a normal function call:

| Aspect | Function call | Syscall |
|---|---|---|
| Instruction | `call` | `syscall` (x86-64) |
| Target | any address | fixed entry (`entry_SYSCALL_64`) |
| Privilege | same | ring 3 → ring 0 |
| Args | `rdi, rsi, rdx, rcx, r8, r9` | `rdi, rsi, rdx, r10, r8, r9` |
| Syscall nr | — | `rax` |
| Return | `rax` | `rax`, negative errno on error |
| Clobbers | per ABI | `rcx`, `r11` (saved by CPU) |

Note `r10` replaces `rcx` because `syscall` uses `rcx` for the return address and `r11` for flags.

---

## 9. Exercises

1. Write a function with 8 integer arguments; disassemble and identify which go on the stack.
2. Print `__builtin_frame_address(0)` and the address of a local.
3. Implement `printf`-style formatting with `va_list`.
4. Force a stack overflow with infinite recursion; observe the fault.
5. Write an assembly stub that calls a C function with two arguments.
6. Explain why the kernel stack is only 16 KB.

---

Next: [[07-Preprocessor-and-Build]] · Back: [[C-MOC]]
