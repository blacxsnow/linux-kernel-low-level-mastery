---
title: C++ MOC
aliases: [Cpp Track]
tags: [moc, cpp]
status: evergreen
---

# ➕ C++ for Systems

> [!abstract] Why C++ after C
> C++ adds **zero-cost abstractions**: RAII, templates, `constexpr`, and a defined memory model — without a garbage collector. Even though Linux is C + Rust, C++ is the language of LLVM, Chromium, game engines, embedded frameworks, and most performance-critical userspace.

> [!warning] Linux does not accept C++ kernel code
> The kernel is C (and Rust). This track teaches C++ so you can (a) read the broader systems world, (b) use it in userspace/embedded, and (c) understand the design trade-offs that explain why the kernel chose C. Don't submit C++ patches to LKML.

---

## Syllabus

| # | Note | Core skill |
|---|---|---|
| 01 | [[01-Why-Cpp-in-Systems]] | zero-cost abstraction, freestanding C++ |
| 02 | [[02-RAII-and-Object-Lifetime]] | constructors/destructors, ownership |
| 03 | [[03-Value-Semantics-Move-and-Templates]] | copy/move, rule of five, templates |
| 04 | [[04-Constexpr-and-Compile-Time]] | compile-time computation, `consteval` |
| 05 | [[05-Atomics-and-Memory-Model]] | `std::atomic`, happens-before |
| 06 | [[06-Cpp-in-Kernel-and-Embedded]] | freestanding, no exceptions/RTTI, kernel trade-offs |
| — | [[Cpp-Exercises]] | 20 problems |

---

## The C++ mental model

```mermaid
flowchart LR
    A[Object] --> B[Lifetime]
    B --> C[Constructor]
    B --> D[Destructor]
    C --> E[RAII]
    D --> E
    E --> F[No leaks, no manual free]
    G[Templates] --> H[Compile-time polymorphism]
    I[constexpr] --> J[Compile-time computation]
    K[Atomics] --> L[Defined concurrency]
```

C++'s superpower is that **destructors run deterministically**. That single fact enables scoped locks, smart pointers, file handles, and exception safety — things C programmers emulate with `goto` cleanup.

---

## C vs C++ at a glance

| Concern | C | C++ |
|---|---|---|
| Memory management | manual | RAII / smart pointers |
| Polymorphism | function pointers | virtual / templates |
| Generics | macros / `void *` | templates |
| Errors | return codes | return codes **or** exceptions |
| Compile time | fast | slower |
| Runtime | tiny | can be tiny with `-fno-exceptions -fno-rtti` |
| ABI | stable-ish | name mangling, less stable |
| Kernel use | yes | no |

---

## Study advice

- You already know C: focus on **lifetime**, **value categories**, and the **memory model**.
- Compile with `-std=c++20 -Wall -Wextra -Wpedantic`.
- Use `-fsanitize=address,undefined` and `-D_GLIBCXX_ASSERTIONS`.
- Read the assembly of small examples (`g++ -S -O2`); verify "zero-cost".
- Never use `new`/`delete` in modern code; use `std::unique_ptr`, `std::vector`, `std::string`.

---

## Checkpoints

- [ ] Explain why a destructor makes RAII possible
- [ ] Implement `unique_ptr` and `shared_ptr` semantics
- [ ] Explain move construction vs copy construction
- [ ] Write a variadic template that prints all arguments
- [ ] Implement a lock-free counter with `std::atomic`
- [ ] Explain why the kernel forbids exceptions and RTTI

---

Next: [[01-Why-Cpp-in-Systems]]
