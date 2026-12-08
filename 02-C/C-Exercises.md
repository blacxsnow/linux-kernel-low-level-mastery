---
title: C Exercises
tags: [c, exercises, practice]
status: evergreen
---

# 🏋️ C Exercises — 40 Graded Problems

> [!abstract] How to use
> Do these **without looking at the hints**. Compile with `-Wall -Wextra -Werror`, run under `-fsanitize=address,undefined`, and draw memory when stuck. Difficulty: 🟢 warm-up, 🟡 intermediate, 🔴 hard.

---

## Types & representation

1. 🟢 Print the size, alignment, and min/max of every fixed-width integer type.
2. 🟢 Write `is_power_of_two`, `next_power_of_two`, `log2_floor` using bit tricks.
3. 🟡 Implement `rotl32`, `rotr32` without UB (handle shift by 0/32).
4. 🟡 Decode a 32-bit IEEE-754 float into sign/exponent/mantissa and print it.
5. 🔴 Implement `__builtin_popcount` and `__builtin_clz` for 64-bit integers.

## Pointers & memory

6. 🟢 Implement `swap`, `max_element`, `reverse` with pointers only.
7. 🟢 Write `my_strlen`, `my_strcpy`, `my_strcmp`.
8. 🟡 Implement `memmove` correctly (overlap-safe).
9. 🟡 Write a function that rotates an array in place by k.
10. 🔴 Implement a generic `qsort`-like sort taking a comparator and element size.
11. 🔴 Explain and fix a strict-aliasing bug involving `float`/`int`.

## Structs & layout

12. 🟢 Compute `sizeof` and offsets of a struct; verify with `offsetof`.
13. 🟡 Reorder members to minimise size; prove it.
14. 🟡 Implement a flexible-array message type; allocate/free it.
15. 🔴 Implement a tagged union for a small expression tree.
16. 🔴 Write a serialiser for a packed wire format, endian-safe.

## Functions & ABI

17. 🟢 Write a variadic `sum` and a variadic `log`.
18. 🟡 Disassemble a function; map arguments to registers/stack.
19. 🟡 Implement a function-pointer dispatch table.
20. 🔴 Write a tiny assembly function callable from C (x86-64).

## Build

21. 🟢 Create a 3-file project with a Makefile and header guards.
22. 🟡 Build a static and shared library; inspect with `nm`/`ldd`.
23. 🟡 Use an X-macro to generate enum + strings.

## UB

24. 🟢 Find five UB instances in a broken program.
25. 🟡 Fix signed-overflow code with `__builtin_add_overflow`.
26. 🟡 Explain why `i = i++ + 1` is UB; rewrite it.
27. 🔴 Construct a program that behaves differently at `-O0` and `-O2` due to UB.

## Allocators

28. 🟢 Implement a bump arena with reset.
29. 🟡 Implement a free-list allocator with coalescing.
30. 🟡 Add size-class bins; benchmark.
31. 🔴 Implement `realloc` with in-place growth and fallback copy.
32. 🔴 Find and fix a double-free in a supplied allocator.

## POSIX

33. 🟢 Implement `cat` with `open`/`read`/`write`.
34. 🟡 Implement `cp` with `read_full`/`write_full`.
35. 🟡 Implement `tail -f` with `poll`.
36. 🔴 Implement a tiny shell with `fork`, `execvp`, `waitpid`, pipes, and redirection.

## Concurrency

37. 🟢 Reproduce and fix a `counter++` race.
38. 🟡 Implement a bounded producer–consumer queue.
39. 🔴 Implement a lock-free SPSC ring buffer with acquire/release.
40. 🔴 Implement a thread pool with graceful shutdown.

---

## Hints (peek only after trying)

<details>
<summary>3 — rotate</summary>

```c
static inline uint32_t rotl32(uint32_t x, unsigned n) {
    n &= 31;
    return n ? (x << n) | (x >> (32 - n)) : x;
}
```
</details>

<details>
<summary>8 — memmove</summary>

Copy backwards if `dst > src` and ranges overlap; forwards otherwise. Or copy through a temporary.
</details>

<details>
<summary>20 — assembly</summary>

```c
long add3(long a, long b, long c);
/* add3.s:
   add %rsi, %rdi
   add %rdx, %rdi
   mov %rdi, %rax
   ret
*/
```
</details>

<details>
<summary>39 — SPSC ring</summary>

Producer writes data, then `atomic_store_explicit(&head, h+1, release)`. Consumer reads `head` with `acquire`, then reads data. Indices monotonically increase; mask for the array index.
</details>

---

## Grading yourself

| Score | Level |
|---|---|
| 1–15 | Beginner: revisit types/pointers |
| 16–28 | Intermediate: solid C |
| 29–36 | Advanced: ready for kernel work |
| 37–40 | Systems engineer |

Back: [[C-MOC]] · Next: [[Cpp-MOC]]
