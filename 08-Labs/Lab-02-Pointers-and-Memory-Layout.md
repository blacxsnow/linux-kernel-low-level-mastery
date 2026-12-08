---
title: Lab 02 — Pointers and Memory Layout
tags: [lab, c, pointers, memory]
status: evergreen
difficulty: beginner
time: 60 min
---

# 🧪 Lab 02 — Pointers and Memory Layout

> [!abstract] Goal
> Make the memory model visible: addresses, stack vs heap, padding, arrays, and pointer arithmetic.

**Theory:** [[03-Pointers-and-Memory]], [[04-Arrays-Strings-and-Structs]], [[03-Calling-Conventions-and-Stack-Frames]]

---

## Step 1 — Addresses everywhere

```c
#include <stdio.h>
#include <stdlib.h>

int global = 42;
static int sglobal;
const char *msg = "hello";

int main(void)
{
    int local = 7;
    int *heap = malloc(sizeof *heap);
    *heap = 9;

    printf("code   main   = %p\n", (void *)main);
    printf("rodata msg    = %p\n", (void *)msg);
    printf("data   global = %p\n", (void *)&global);
    printf("bss    sglobal= %p\n", (void *)&sglobal);
    printf("heap   heap   = %p\n", (void *)heap);
    printf("stack  local  = %p\n", (void *)&local);
    printf("stack  heapp  = %p\n", (void *)&heap);
    free(heap);
}
```

Run twice. **Question 1:** which addresses change between runs? Why? (ASLR)

## Step 2 — Stack vs heap growth

```c
void recurse(int n) {
    char buf[1024];
    printf("%d %p\n", n, (void *)buf);
    if (n) recurse(n - 1);
}
```

**Question 2:** Does the stack grow up or down? By how much per frame?

## Step 3 — Struct layout

```c
#include <stdio.h>
#include <stddef.h>

struct A { char a; int b; char c; };
struct B { int b; char a; char c; };

int main(void) {
    printf("A: size=%zu align=%zu off(b)=%zu off(c)=%zu\n",
           sizeof(struct A), _Alignof(struct A),
           offsetof(struct A, b), offsetof(struct A, c));
    printf("B: size=%zu align=%zu\n", sizeof(struct B), _Alignof(struct B));
}
```

**Question 3:** Why are both 12 and 8? Draw the bytes.

## Step 4 — Pointer arithmetic

```c
int a[5] = {10, 20, 30, 40, 50};
int *p = a;
printf("%d %d %d\n", *p, *(p + 2), p[3]);
printf("%td\n", &a[4] - &a[1]);   /* 3 */
```

**Question 4:** What does `p + 1` add in bytes? What does `&a[4] - &a[1]` return?

## Step 5 — Fake OO with function pointers

```c
struct shape {
    const char *name;
    double (*area)(const struct shape *);
};

struct circle { struct shape base; double r; };
static double circle_area(const struct shape *s) {
    const struct circle *c = (const struct circle *)s;
    return 3.14159 * c->r * c->r;
}
```

**Question 5:** How is this like `file_operations` in the kernel?

## Step 6 — Watch the mapping

```bash
cat /proc/self/maps
```

Run your program under `pmap -x $(pgrep ...)` or add `sleep(30)` and inspect `/proc/<pid>/maps`.

**Question 6:** Which regions are `r-x`, `rw-`, `r--`?

---

## Deliverable

A diagram of your process address space with your program's actual addresses, plus answers.

## Stretch

- Print `&((struct A *)0)->b` to compute offsets.
- Use `pahole` on the struct.
- Cause a stack overflow with infinite recursion; read the fault address.

---

Next: [[Lab-03-Build-a-Malloc]]
