---
title: C MOC
aliases: [C Track, Learn C]
tags: [moc, c]
status: evergreen
---

# 🇨 C — The Language of the Machine

> [!abstract] Why C
> C is a **portable assembler with types**. It maps almost directly onto the CPU: pointers are addresses, arrays are contiguous memory, structs are offsets, and functions are call frames. Linux is written in C (plus Rust since 6.1), so fluency here is non-negotiable.

---

## Syllabus

| # | Note | Core skill |
|---|---|---|
| 01 | [[01-Your-First-C-Program]] | compile, link, run, debug |
| 02 | [[02-Types-and-Representation]] | sizes, conversions, promotions |
| 03 | [[03-Pointers-and-Memory]] | addresses, arithmetic, indirection |
| 04 | [[04-Arrays-Strings-and-Structs]] | layout, alignment, strings |
| 05 | [[05-Unions-Bitfields-and-Layout]] | type punning, bitfields, endianness |
| 06 | [[06-Functions-the-Stack-and-Calling-Conventions]] | frames, ABI, recursion |
| 07 | [[07-Preprocessor-and-Build]] | macros, headers, make |
| 08 | [[08-Undefined-Behavior-and-Strict-Aliasing]] | the compiler's assumptions |
| 09 | [[09-Dynamic-Memory-and-Allocators]] | malloc, arenas, fragmentation |
| 10 | [[10-File-IO-and-POSIX]] | fds, syscalls, EINTR |
| 11 | [[11-Concurrency-in-C]] | threads, atomics, races |
| 12 | [[12-Modern-C-and-Style]] | C11/C17/C23, kernel style |
| — | [[C-Exercises]] | 40 graded problems |

---

## The 30-second compiler tour

```bash
gcc -std=c17 -Wall -Wextra -Wpedantic -O2 -g hello.c -o hello
./hello
```

Stages:

```
hello.c ──cpp──► hello.i ──cc1──► hello.s ──as──► hello.o ──ld──► hello
        preprocess        compile       assemble       link
```

Inspect every stage:

```bash
gcc -E hello.c -o hello.i     # preprocessed
gcc -S hello.c -o hello.s     # assembly
gcc -c hello.c -o hello.o     # object
objdump -d hello.o            # disassembly
readelf -h hello.o            # ELF header
```

---

## The C mental model

```mermaid
flowchart LR
    V[Variables] --> M[Memory bytes]
    T[Types] --> M
    P[Pointers] --> M
    F[Functions] --> S[Stack frames]
    M --> S
    S --> R[Registers]
```

- A **variable** is a name for memory (or a register).
- Its **type** says how many bytes and how to interpret them.
- A **pointer** is a number that is an address.
- A **function call** pushes a frame and jumps.
- **Undefined behaviour** means the compiler may assume it never happens.

---

## Kernel style preview

```c
/* SPDX-License-Identifier: GPL-2.0 */
#include <linux/module.h>
#include <linux/init.h>

static int __init hello_init(void)
{
	pr_info("hello, kernel\n");
	return 0;
}

static void __exit hello_exit(void)
{
	pr_info("goodbye, kernel\n");
}

module_init(hello_init);
module_exit(hello_exit);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("Minimal module");
```

Notice: tabs, no `//` in older code, `pr_info` instead of `printf`, explicit license. Full guide: [[20-Kernel-Coding-Style-and-Patch-Process]].

---

## How to study this track

1. Type every example. Don't copy-paste.
2. Compile with `-Wall -Wextra -Werror`. Fix every warning.
3. Run under `valgrind` and `-fsanitize=address,undefined`.
4. Draw memory on paper for every pointer exercise.
5. After each chapter, do the matching exercise in [[C-Exercises]].

**Checkpoints:**

- [ ] Explain what `*`, `&`, `[]`, and `->` do in terms of addresses
- [ ] Implement `strcpy`, `strlen`, `memcpy` yourself
- [ ] Explain struct padding with an example
- [ ] Predict the output of an undefined-behaviour program and explain *why* it's UB
- [ ] Write a working free-list allocator
- [ ] Write a thread-safe queue with a mutex and a condition variable

---

Next: [[01-Your-First-C-Program]]
