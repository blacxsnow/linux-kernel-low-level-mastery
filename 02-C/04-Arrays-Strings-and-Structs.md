---
title: Arrays, Strings and Structs
tags: [c, arrays, structs]
status: evergreen
---

# 🧱 Arrays, Strings and Structs

> [!abstract] The one idea
> Arrays are contiguous memory; strings are arrays with a sentinel; structs are **laid out in declaration order with padding**. Layout is the interface between C, the ABI, and the hardware.

---

## 1. Arrays

```c
int a[5];                 /* uninitialised */
int b[5] = {1, 2, 3};     /* b[3]=b[4]=0 */
int c[] = {1, 2, 3};      /* size inferred: 3 */
int d[5] = {[4] = 9};     /* designated initialiser */
```

- No bounds checking. `a[5]` is UB (often reads neighbouring memory).
- `a[i]` ≡ `*(a + i)`.
- Multidimensional: `int m[3][4]` is 12 contiguous ints; `m[i][j]` ≡ `*(m + i*4 + j)`.
- **VLA** (`int a[n]`) is optional since C11; avoid in kernel.

```c
size_t n = sizeof(a) / sizeof(a[0]);
```

---

## 2. Strings

```c
char s[] = "hello";       /* writable copy, 6 bytes */
const char *t = "hello";  /* read-only literal */
```

| Function | Does | Danger |
|---|---|---|
| `strlen` | length to NUL | O(n) |
| `strcpy` | copy including NUL | no bounds |
| `strncpy` | copy ≤ n | may not NUL-terminate |
| `strcat` | append | no bounds |
| `strcmp` | lexicographic | |
| `strchr` | find char | |
| `strtok` | tokenise | modifies input, not reentrant |
| `snprintf` | formatted, bounded | returns would-be length |
| `memcpy` | raw bytes | overlapping = UB |
| `memmove` | raw bytes | overlap-safe |

Safe patterns:

```c
char dst[32];
snprintf(dst, sizeof dst, "%s", src);

/* kernel */
strscpy(dst, src, sizeof(dst));   /* always NUL-terminates or returns -E2BIG */
```

> [!warning] `strncpy` is not a safe `strcpy`
> If `src` is longer than `n`, the result is not NUL-terminated. Use `snprintf` or `strscpy`.

---

## 3. Structs

```c
struct point {
    int x;
    int y;
};

struct point p = { .x = 1, .y = 2 };
struct point *pp = &p;
pp->x = 3;                 /* (*pp).x */
```

### Layout and padding

```c
struct mixed {
    char  a;     /* offset 0, size 1 */
    /* 3 bytes padding */
    int   b;     /* offset 4, size 4 */
    char  c;     /* offset 8, size 1 */
    /* 3 bytes tail padding */
};               /* sizeof = 12, alignof = 4 */
```

Rules:
- Members are placed in order.
- Each member is aligned to `_Alignof(type)`.
- Total size is a multiple of the strictest alignment.

Reorder to save memory:

```c
struct packed {
    int   b;     /* 0 */
    char  a;     /* 4 */
    char  c;     /* 5 */
    /* 2 tail padding */
};               /* sizeof = 8 */
```

> [!tip] Measure, don't guess
> ```c
> printf("%zu %zu\n", sizeof(struct mixed), _Alignof(struct mixed));
> printf("%zu\n", offsetof(struct mixed, c));
> ```

### Flexible array member

```c
struct msg {
    size_t len;
    char   data[];    /* must be last */
};

struct msg *m = malloc(sizeof *m + n);
```

Used heavily in the kernel and in protocols (`struct nlmsghdr` + payload).

### Self-referential structs

```c
struct node {
    int val;
    struct node *next;     /* pointer, not struct node */
};
```

---

## 4. `struct` in the kernel: intrusive design

```c
struct task_struct {
    /* ... */
    struct list_head tasks;
    struct list_head children;
    struct hlist_node pid_links[PIDTYPE_MAX];
    /* ... */
};
```

The same object can be on many lists because the list nodes are **embedded**, not allocated separately. Recovery uses `container_of()` ([[Data-Structures]]).

---

## 5. Alignment and ABI

```c
_Alignas(64) int cacheline[16];   /* C11 */
__attribute__((aligned(64))) char buf[64];
```

- Misaligned access is slow on x86 and **faults** on some ARM/MIPS configurations.
- Cache-line alignment avoids **false sharing** in concurrent code.
- Kernel: `____cacheline_aligned`, `__aligned()`, `cache_line_size()`.

---

## 6. Designated initialisers (and why the kernel loves them)

```c
static const struct file_operations my_fops = {
    .owner   = THIS_MODULE,
    .read    = my_read,
    .write   = my_write,
    .open    = my_open,
    .release = my_release,
};
```

Benefits: order-independent, missing fields zeroed, self-documenting. Also used for `platform_driver`, `pci_driver`, `seq_operations`.

---

## 7. Arrays of structs vs structs of arrays

```c
struct particle { float x, y, z; };
struct particle ps[N];        /* AoS: good when using all fields together */
float xs[N], ys[N], zs[N];    /* SoA: good for vectorisation / streaming */
```

Kernel examples: `struct page` is array-of-structs because each page is used independently; per-CPU counters are arrays to avoid false sharing.

---

## 8. Common bugs

| Bug | Fix |
|---|---|
| `sizeof(ptr)` instead of array | pass length, use `ARRAY_SIZE` |
| Off-by-one `<= n` | iterate `< n` |
| Missing NUL | reserve `+1`, use `strscpy`/`snprintf` |
| Struct padding in `write()` | serialise fields |
| Copying a struct with pointers | deep copy or refcount |
| Returning pointer to local | return by value or allocate |

---

## 9. Exercises

1. Implement `memset`, `memcpy`, `memmove`, `strlen`, `strcmp` from scratch.
2. Write `struct packet` with a flexible array; allocate and free it.
3. Print the offsets of every member of a struct and verify padding.
4. Reorder a struct to minimise `sizeof`.
5. Explain why `struct { char a; double b; }` is 16 bytes.
6. Implement a tiny `vector` (growable array) with `push`/`pop`.

---

Next: [[05-Unions-Bitfields-and-Layout]] · Back: [[C-MOC]]
