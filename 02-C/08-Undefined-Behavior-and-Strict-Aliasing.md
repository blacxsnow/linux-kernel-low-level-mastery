---
title: Undefined Behavior and Strict Aliasing
tags: [c, ub, compiler, safety]
status: evergreen
---

# ☠️ Undefined Behavior and Strict Aliasing

> [!abstract] The one idea
> Undefined behaviour (UB) means the C standard imposes **no requirements**. The compiler is allowed to assume UB never happens, so a program containing UB can do *anything* — including work on your machine today and break tomorrow.

---

## 1. The taxonomy

| Term | Meaning |
|---|---|
| **Implementation-defined** | compiler must choose and document (e.g. `char` signedness) |
| **Unspecified** | compiler may choose any valid value (e.g. evaluation order) |
| **Undefined** | no requirements at all (e.g. signed overflow) |

> [!danger] UB is not "it crashes"
> The classic example: `if (x + 1 < x) puts("overflow");` can be optimised to nothing, because signed overflow is assumed impossible. The bug may only appear with a different compiler version or optimisation level.

---

## 2. The greatest hits

### Signed integer overflow
```c
int x = INT_MAX;
x + 1;                 /* UB */
```
Use `unsigned` for intentional wraparound, or check with `__builtin_add_overflow`.

### Out-of-bounds access
```c
int a[10];
a[10] = 0;             /* UB */
```

### Null / invalid pointer dereference
```c
int *p = NULL;
*p = 1;                /* UB */
```

### Use after free
```c
free(p);
p->x = 1;              /* UB */
```

### Uninitialised read
```c
int x;
if (x) { }             /* UB (indeterminate value) */
```

### Division by zero
```c
int y = x / 0;         /* UB (integer); float gives inf */
```

### Shift by too much or negative
```c
1 << 32;               /* UB if int is 32-bit */
x << -1;               /* UB */
```

### Modifying a string literal
```c
char *s = "abc";
s[0] = 'A';            /* UB */
```

### Strict aliasing violation
```c
float f = 1.0f;
int i = *(int *)&f;    /* UB: accessing float object through int lvalue */
```

### Sequence point violations
```c
i = i++ + 1;           /* UB: unsequenced modification */
printf("%d %d", i++, i++);  /* UB */
```

### Returning a pointer to a local
```c
int *f(void) { int x = 1; return &x; }  /* UB to use */
```

### `memcpy` with overlap
```c
memcpy(dst, dst + 1, n);   /* UB; use memmove */
```

---

## 3. Strict aliasing

The compiler assumes pointers of different types don't alias (with exceptions: `char`, signed/unsigned variants, aggregates).

```c
int foo(int *a, float *b) {
    *a = 1;
    *b = 1.0f;
    return *a;      /* compiler may return 1 without reloading */
}
```

If you call `foo((int *)&f, &f)`, the optimisation breaks your expectation. The standard says you can't do that.

### Legal ways to pun

```c
/* 1. memcpy — always safe */
uint32_t u;
float f = 1.0f;
memcpy(&u, &f, sizeof u);

/* 2. union — allowed in C (implementation-defined reading) */
union { float f; uint32_t u; } v = { .f = 1.0f };
printf("%x\n", v.u);

/* 3. char* — always allowed to inspect object representation */
unsigned char *p = (unsigned char *)&f;
```

Kernel uses unions and `memcpy`; it compiles with `-fno-strict-aliasing` in some configurations for historical reasons, but new code should not rely on that.

---

## 4. How the compiler exploits UB

```c
int deref(int *p) {
    int x = *p;         /* if p is NULL, UB */
    if (p == NULL) return 0;   /* compiler deletes this: p can't be NULL */
    return x;
}
```

Because `*p` would be UB for NULL, the compiler assumes `p != NULL` and removes the check. This is not a compiler bug.

Other consequences:
- Bounds checks removed.
- `malloc` size assumptions.
- `sizeof` and overflow folding.
- `this` pointer checks in C++.

---

## 5. Sanitizers: your safety net

```bash
gcc -fsanitize=address,undefined -fno-sanitize-recover=all -g prog.c
```

| Sanitizer | Catches |
|---|---|
| **ASan** | use-after-free, buffer overflow, leaks (with LSan) |
| **UBSan** | signed overflow, bad shifts, misaligned access, null deref |
| **TSan** | data races |
| **MSan** | uninitialised reads |
| **Valgrind** | memory errors, leaks (slower, no recompile) |

> [!tip] Fuzz it
> Combine sanitizers with a fuzzer (`libFuzzer`, AFL++) to find UB automatically. The kernel has `KASAN`, `KCSAN`, `UBSAN`, and `KFENCE` built in.

---

## 6. Kernel UB and mitigations

The kernel is not a hosted C program: it defines many behaviours itself and disables some compiler assumptions.

| Kernel mechanism | Purpose |
|---|---|
| `-fno-strict-aliasing` (some builds) | avoid alias surprises |
| `-fno-delete-null-pointer-checks` | keep NULL checks |
| `READ_ONCE` / `WRITE_ONCE` | prevent tearing/optimisation |
| `barrier()` | compiler barrier |
| `check_add_overflow` | overflow-safe arithmetic |
| `array_size()` | allocation size overflow |
| KASAN / KCSAN / UBSAN | runtime detection |
| `CONFIG_FORTIFY_SOURCE` | bounds checks on string/memory ops |
| `__counted_by` | flexible-array bounds annotation |

> [!example] `READ_ONCE`
> ```c
> #define READ_ONCE(x) (*(volatile typeof(x) *)&(x))
> ```
> It forces a single access and prevents the compiler from assuming the value is stable across a loop. See `include/asm-generic/rwonce.h`.

---

## 7. Defensive C style

1. Compile with `-Wall -Wextra -Wconversion -Wshadow -Wstrict-prototypes`.
2. Prefer `size_t` for sizes; check every multiplication.
3. Initialise all variables.
4. Never ignore `-Wmaybe-uninitialized`.
5. Use `const` and `restrict` deliberately.
6. Keep functions small and single-purpose.
7. Test with sanitizers in CI.
8. Treat every warning as a bug.

---

## 8. Exercises

1. Write a signed-overflow program; compile with `-O0` and `-O2`; compare.
2. Trigger a strict-aliasing miscompile with a small example; fix it with `memcpy`.
3. Run a use-after-free under ASan.
4. Find three UB instances in a deliberately broken program.
5. Explain why `i = i++ + 1` is UB.
6. Rewrite `x = (a + b < a)` to be overflow-safe.

---

Next: [[09-Dynamic-Memory-and-Allocators]] · Back: [[C-MOC]]
