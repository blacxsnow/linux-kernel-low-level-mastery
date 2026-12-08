---
title: Modern C and Style
tags: [c, c11, c17, c23, style]
status: evergreen
---

# 🆕 Modern C and Style

> [!abstract] The one idea
> C has evolved. C11 gave atomics, threads, `_Generic`, and alignment; C17 was a bug-fix release; C23 adds `nullptr`, `typeof`, `constexpr`, `auto`, attributes, and more. The kernel uses a conservative subset, but modern C makes userspace safer.

---

## 1. Standards timeline

| Standard | Year | Highlights |
|---|---|---|
| C89/C90 | 1989 | ANSI C, the baseline |
| C99 | 1999 | `//`, `long long`, VLAs, designated init, `inline`, `<stdint.h>` |
| C11 | 2011 | `_Atomic`, `<threads.h>`, `_Generic`, `_Static_assert`, `_Alignas` |
| C17 | 2017 | bug fixes, no new features |
| C23 | 2024 | `nullptr`, `typeof`, `constexpr`, `auto`, `bool`/`true`/`false` keywords, attributes, `#embed`, binary literals |

Compile with `-std=c17` or `-std=c2x`/`-std=c23`.

---

## 2. `_Generic` (C11)

Type-generic macros:

```c
#define type_name(x) _Generic((x), \
    int: "int", \
    long: "long", \
    double: "double", \
    char *: "char *", \
    default: "other")

printf("%s\n", type_name(42));      /* int */
printf("%s\n", type_name(3.14));    /* double */
```

Kernel uses this for `min`/`max` type checking and for `__builtin_choose_expr`.

---

## 3. `_Static_assert` (C11)

```c
_Static_assert(sizeof(int) == 4, "int must be 32-bit");
_Static_assert(sizeof(struct foo) == 16, "ABI mismatch");
```

C23 allows `static_assert` without the underscore and no message. The kernel uses `BUILD_BUG_ON()` and `static_assert()`.

---

## 4. Alignment (C11)

```c
_Alignas(64) char buffer[64];
_Alignof(double);       /* usually 8 */
```

C23: `alignas`, `alignof`.

Use for cache-line separation, SIMD, and DMA buffers.

---

## 5. Atomics (C11) — see also [[11-Concurrency-in-C]]

```c
#include <stdatomic.h>

atomic_int x = ATOMIC_VAR_INIT(0);
atomic_store(&x, 1);
int v = atomic_load(&x);
atomic_compare_exchange_strong(&x, &expected, desired);
```

`<threads.h>` provides `thrd_create`, `mtx_t`, `cnd_t` — but POSIX pthreads are more common on Linux.

---

## 6. C23 highlights

```c
constexpr int N = 10;          /* compile-time constant */
typeof(x) y = x;               /* type of expression */
auto z = 42;                   /* type inference for objects */
int *p = nullptr;              /* type-safe null pointer */
bool b = true;                 /* keywords, no <stdbool.h> needed */
static_assert(sizeof(int) == 4);
[[nodiscard]] int f(void);     /* warn if result ignored */
[[maybe_unused]] int x;
```

### `#embed` (C23)

```c
static const unsigned char logo[] = {
#embed "logo.png"
};
```

### `__VA_OPT__`

```c
#define LOG(fmt, ...) printf(fmt __VA_OPT__(,) __VA_ARGS__)
```

---

## 7. GCC/Clang extensions worth knowing

| Extension | Use |
|---|---|
| `__attribute__((cleanup(fn)))` | automatic cleanup (RAII in C) |
| `__attribute__((packed))` | no padding |
| `__attribute__((aligned(n)))` | alignment |
| `__attribute__((noreturn))` | no return |
| `__attribute__((format(printf,1,2)))` | format checking |
| `__builtin_expect` | branch hint |
| `__builtin_add_overflow` | overflow check |
| `__auto_type` | type inference |
| `typeof` | type of expression |
| `statement expressions` (`({ ... })`) | expression blocks |

### Cleanup attribute (RAII-like)

```c
static void free_ptr(void *p) { free(*(void **)p); }

void f(void)
{
    __attribute__((cleanup(free_ptr))) char *buf = malloc(100);
    /* buf freed automatically on return */
}
```

The kernel uses `__free(kfree)` and `guard(mutex)` in newer code.

---

## 8. Kernel C dialect

The kernel is **not** standard C:

- No libc, no `printf`, no floating point in core.
- GNU extensions are used freely (`typeof`, statement expressions, `__attribute__`).
- Explicit-width types (`u32`, `u64`), `__user` annotations.
- `-std=gnu11` (historically) with `-fno-strict-aliasing`, `-fno-common`, `-fshort-wchar` (some arch).
- `checkpatch.pl` enforces style.

### Style rules (Documentation/process/coding-style.rst)

| Rule | Detail |
|---|---|
| Indentation | **tabs**, 8 characters |
| Line length | 80 columns preferred, 100 max |
| Braces | K&R: opening brace on same line, except functions |
| Naming | `snake_case`; `CamelCase` for types is discouraged |
| Functions | short, do one thing |
| Comments | `/* ... */`, explain *why* |
| `goto` | allowed for error cleanup |

```c
static int foo_alloc(struct foo *f)
{
	int ret;

	ret = bar_init(f);
	if (ret)
		goto err_bar;

	ret = baz_init(f);
	if (ret)
		goto err_baz;

	return 0;

err_baz:
	bar_exit(f);
err_bar:
	return ret;
}
```

This error-unwind pattern is everywhere in the kernel.

---

## 9. Tooling

```bash
gcc -std=c17 -Wall -Wextra -Wpedantic -Wconversion -Wshadow \
    -Wstrict-prototypes -Werror -O2 -g prog.c
clang-tidy prog.c -- -std=c17
cppcheck --enable=all prog.c
include-what-you-use prog.c
```

Formatters: `clang-format` (userspace), `checkpatch.pl` (kernel).

---

## 10. Exercises

1. Write a `_Generic` `print_type` macro.
2. Add `_Static_assert` for a struct's size.
3. Implement a `cleanup`-based file closer.
4. Compile a C23 snippet with `-std=c2x`; list what fails on C17.
5. Convert a kernel-style function to use `goto` error unwinding.
6. Run `checkpatch.pl` on a small patch.

---

Next: [[C-Exercises]] · Back: [[C-MOC]]
