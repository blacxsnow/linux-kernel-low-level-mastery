---
title: Types and Representation
tags: [c, types]
status: evergreen
prerequisites: [Number-Systems-and-Data-Representation]
---

# 🔤 Types and Representation

> [!abstract] The one idea
> A C type is a **contract about size, alignment, and interpretation**. The compiler uses it to generate loads, stores, and conversions. Get the type wrong and you get silent corruption.

---

## 1. The fundamental types

| Type | Typical size (x86-64) | Range | Use |
|---|---:|---|---|
| `char` | 1 | −128…127 or 0…255 | bytes, strings |
| `signed char` | 1 | −128…127 | small signed |
| `unsigned char` | 1 | 0…255 | raw bytes |
| `short` | 2 | −32,768…32,767 | |
| `unsigned short` | 2 | 0…65,535 | |
| `int` | 4 | ±2.1×10⁹ | default integer |
| `unsigned int` | 4 | 0…4.29×10⁹ | |
| `long` | 8 (LP64) | ±9.2×10¹⁸ | |
| `long long` | 8 | same | at least 64-bit |
| `float` | 4 | ~±3.4×10³⁸ | 24-bit mantissa |
| `double` | 8 | ~±1.8×10³⁰⁸ | 53-bit mantissa |
| `_Bool` / `bool` | 1 | 0/1 | logic |
| `void` | — | — | no value |
| pointer | 8 | 0…2⁶⁴−1 | address |

> [!tip] Never assume sizes
> Use `<stdint.h>`: `int8_t`, `uint16_t`, `int32_t`, `uint64_t`, `intptr_t`, `uintptr_t`, `size_t`, `ptrdiff_t`. The kernel uses `u8/u16/u32/u64/s8...` from `include/linux/types.h`.

Print sizes:

```c
printf("char=%zu short=%zu int=%zu long=%zu ptr=%zu\n",
       sizeof(char), sizeof(short), sizeof(int), sizeof(long), sizeof(void *));
```

---

## 2. Declarations are read inside-out

```c
int  x;              /* x is an int */
int *p;              /* p is a pointer to int */
int  a[5];           /* a is an array of 5 ints */
int *f(void);        /* f is a function returning int* */
int (*g)(void);      /* g is a pointer to a function returning int */
int (*h[3])(void);   /* h is an array of 3 function pointers */
```

Use `cdecl` or `https://cdecl.org` when in doubt. For complex kernel types, `typedef` is your friend.

---

## 3. `sizeof` and alignment

```c
struct A { char c; int i; };       /* sizeof = 8, not 5 */
struct B { int i; char c; };       /* sizeof = 8 */
struct C { char a; char b; int i; }; /* sizeof = 8 */
```

Rules:

- Each member is aligned to its natural alignment (usually its size, capped by the ABI).
- The struct size is padded to a multiple of its strictest member.
- `offsetof(struct A, i)` gives the byte offset (4 here).

> [!warning] Don't serialise structs directly
> Padding bytes are **unspecified**, and layout differs across ABIs. Serialise field by field, or use `__attribute__((packed))` (slower, unaligned accesses) — and even then, mind endianness.

---

## 4. Integer conversions and promotions

### Integer promotion
Types narrower than `int` are promoted to `int` (or `unsigned int`) in arithmetic.

```c
unsigned char a = 200, b = 100;
int c = a + b;          /* 300: promoted to int, no wrap */
unsigned char d = a + b; /* 300 mod 256 = 44 */
```

### Usual arithmetic conversions
If either operand is unsigned at the same rank or higher, the signed one converts to unsigned:

```c
int i = -1;
unsigned int u = 1;
if (i < u)              /* FALSE: i becomes 0xFFFFFFFF */
    puts("negative is smaller");
else
    puts("surprise!");   /* this prints */
```

> [!warning] The classic signed/unsigned bug
> `-Wall` includes `-Wsign-compare`; keep it on. Kernel code uses `size_t` and `u32` deliberately.

### Truncation

```c
int x = 0x12345678;
char c = x;             /* implementation-defined: usually 0x78 */
```

---

## 5. `const`, `volatile`, `restrict`

```c
const int *p;        /* pointer to const int: *p immutable */
int *const q = &x;   /* const pointer: q immutable, *q mutable */
const int *const r = &x;

volatile int *reg;   /* every access is a real memory access */
```

- **`const`** is a promise to the compiler, not read-only memory. Casting it away and writing is UB if the object is truly const.
- **`volatile`** prevents optimisation of accesses. Use it for memory-mapped I/O and signal flags — **not** for thread synchronisation (use atomics).
- **`restrict`** promises no aliasing; lets the compiler vectorise. Lying is UB.

---

## 6. `typedef`, `enum`, `bool`

```c
typedef unsigned long ulong;
typedef struct foo { int x; } foo_t;   /* tag and typedef can coexist */

enum color { RED, GREEN = 5, BLUE };    /* BLUE == 6 */
enum color c = BLUE;

#include <stdbool.h>
bool ok = true;                         /* _Bool */
```

Kernel idiom: `typedef` for **function pointers** and **opaque handles**, not for structs.

```c
typedef int (*cmp_fn)(const void *, const void *);
```

---

## 7. Strings are not a type

A C string is `char[]` terminated by `'\0'`.

```c
char s[] = "abc";     /* {'a','b','c','\0'}, sizeof = 4 */
char *p  = "abc";     /* pointer to read-only literal; do not modify */
strlen(s) == 3;       /* does not count the NUL */
```

> [!warning] Buffer overflows
> `strcpy`, `strcat`, `sprintf`, `gets` do not know the destination size. Use `strncpy`/`strlcpy`/`snprintf`, and always ensure NUL termination. Kernel has `strscpy()`.

---

## 8. Type ranges as invariants

| Type | Max value | Overflow behaviour |
|---|---|---|
| `uint32_t` | 4,294,967,295 | wraps (defined) |
| `int32_t` | 2,147,483,647 | UB |
| `size_t` | 2⁶⁴−1 | wraps |
| `off_t` | 2⁶³−1 | UB on overflow |

Use `include/linux/overflow.h` (userspace: `__builtin_add_overflow`) to check:

```c
int a, b, r;
if (__builtin_add_overflow(a, b, &r)) {
    /* handle overflow */
}
```

---

## 9. Exercises

1. Print the size and alignment of every fundamental type.
2. Write a struct whose `sizeof` is 24 due to padding; reorder members to make it 16.
3. Demonstrate the signed/unsigned comparison bug.
4. Explain why `char c = 300;` is implementation-defined.
5. Write `bool is_power_of_two(unsigned x) { return x && !(x & (x - 1)); }` and test edge cases.

---

Next: [[03-Pointers-and-Memory]] · Back: [[C-MOC]]
