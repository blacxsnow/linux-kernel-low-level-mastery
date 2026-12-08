---
title: Pointers and Memory
tags: [c, pointers, memory]
status: evergreen
---

# 🎯 Pointers and Memory

> [!abstract] The one idea
> A pointer is an **address**, and `*p` means "the object at that address". Master pointers and C stops being mysterious; the kernel becomes readable.

---

## 1. Addresses

```c
int x = 42;
int *p = &x;      /* p holds the address of x */
printf("%p\n", (void *)p);
printf("%d\n", *p);   /* 42: dereference */
*p = 7;               /* x is now 7 */
```

Memory picture:

```
variable   address      value
x          0x7ffd1234   42
p          0x7ffd1238   0x7ffd1234
```

`&` yields an address; `*` accesses the pointee. Declaring `int *p` means `*p` has type `int`.

---

## 2. Pointer arithmetic

Arithmetic is **scaled by the pointed-to type**:

```c
int a[4] = {10, 20, 30, 40};
int *p = a;          /* &a[0] */
p + 1                /* address + sizeof(int) = +4 bytes */
*(p + 2) == a[2]     /* true */
p[2] == *(p + 2)     /* true: [] is sugar */
```

Valid arithmetic only **within an array (or one past the end)**. Anything else is UB.

```c
int *q = a + 4;      /* one-past-end: valid to form, invalid to deref */
```

---

## 3. `NULL`, `nullptr`, and bad pointers

```c
int *p = NULL;       /* (void*)0 */
if (!p) { /* ... */ }
```

| Bug | Symptom |
|---|---|
| Uninitialised pointer | random address → crash or corruption |
| Dangling pointer | points to freed memory → use-after-free |
| Double free | heap corruption |
| Wild pointer | `*(int *)0x1234` → SIGSEGV |
| Off-by-one | writes past array → silent corruption |

> [!warning] `NULL` dereference is UB
> Even "just reading" address 0 is UB in C. The kernel maps page 0 as inaccessible to catch these.

---

## 4. `const` and pointers

```c
int x = 1, y = 2;
const int *p = &x;   /* cannot write through p */
int *const q = &x;   /* cannot reassign q */
const int *const r = &x;

*p = 3;   /* error */
*q = 3;   /* ok */
q = &y;   /* error */
```

Read declarations right-to-left: `int *const q` → "q is a const pointer to int".

---

## 5. Pointers to pointers

Needed when a function must modify the caller's pointer:

```c
void alloc(int **out, int n)
{
    *out = malloc(n * sizeof **out);
}

int *buf;
alloc(&buf, 10);
```

Also the basis of `argv` (`char **argv`), and of kernel APIs like `struct file **`.

---

## 6. Function pointers

```c
int add(int a, int b) { return a + b; }
int sub(int a, int b) { return a - b; }

int (*op)(int, int) = add;
op(2, 3);                 /* 5 */
op = sub;
op(2, 3);                 /* -1 */

/* dispatch table */
static int (*const ops[])(int, int) = { add, sub };
```

This is exactly how the kernel implements polymorphism:

```c
struct file_operations {
    ssize_t (*read)(struct file *, char __user *, size_t, loff_t *);
    ssize_t (*write)(struct file *, const char __user *, size_t, loff_t *);
    /* ... */
};
```

`file->f_op->read(...)` is a virtual call in C.

---

## 7. The process memory layout

```
 high addresses
 ┌─────────────────────┐
 │  kernel space       │  (not accessible from user mode)
 ├─────────────────────┤
 │  stack (grows down) │  local variables, return addresses
 │         ↓           │
 │                     │
 │         ↑           │
 │  heap (grows up)    │  malloc
 ├─────────────────────┤
 │  .bss  (zero-init)  │
 │  .data (init data)  │
 │  .rodata (const)    │
 │  .text (code)       │
 └─────────────────────┘
 low addresses (0x400000 for non-PIE)
```

Inspect it:

```bash
cat /proc/self/maps
```

Kernel view: each process has an `mm_struct` with a maple tree of `vm_area_struct`s. See [[05-Virtual-Memory-and-MMU]] and [[07-Memory-Management]].

---

## 8. Arrays vs pointers (they are not the same)

```c
int a[5];
int *p = a;

sizeof(a) == 20;      /* array type known */
sizeof(p) == 8;       /* pointer */
&a == a;              /* same address, different type */
```

An array **decays** to a pointer in most expressions, but not to `sizeof`, `&`, or `_Alignof`. Function parameters declared `int a[]` are really `int *a`.

---

## 9. Pointer pitfalls

| Pitfall | Example |
|---|---|
| Dangling | `int *p; { int x; p = &x; } *p;` |
| Use-after-free | `free(p); *p;` |
| Type punning | `float f; int i = *(int *)&f;` (strict aliasing) |
| Unaligned access | `*(int *)(buf + 1)` on strict architectures |
| Pointer/int mix | truncating a 64-bit pointer to `int` |
| Comparing unrelated pointers | UB except with `==`/`!=` to same object |

Use `uintptr_t` for integer round-trips:

```c
uintptr_t v = (uintptr_t)p;
void *q = (void *)v;
```

---

## 10. Exercises

1. Write `void swap(int *a, int *b)`.
2. Implement `strlen` using only pointer arithmetic.
3. Write a function that returns a pointer to the max element of an array.
4. Build a dispatch table of four arithmetic ops and select by character.
5. Explain why `char *p = "hello"; p[0] = 'H';` crashes.
6. Draw the memory of:
   ```c
   int a = 1, b = 2;
   int *p = &a, **pp = &p;
   **pp = 3;
   *pp = &b;
   ```

---

Next: [[04-Arrays-Strings-and-Structs]] · Back: [[C-MOC]]
