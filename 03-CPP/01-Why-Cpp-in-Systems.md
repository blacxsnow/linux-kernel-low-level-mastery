---
title: Why C++ in Systems
tags: [cpp, systems, zero-cost]
status: evergreen
---

# ⚙️ Why C++ in Systems

> [!abstract] The one idea
> C++ is designed around **zero-cost abstractions**: if you don't use a feature, you don't pay for it. A class with a non-virtual method compiles to the same code as a C function; a template compiles to the same code as a macro, with type safety.

---

## 1. What C++ adds to C

| Feature | Cost | Benefit |
|---|---|---|
| Classes / methods | zero (non-virtual) | encapsulation, invariants |
| Constructors/destructors | zero (inlined) | deterministic cleanup |
| Templates | code size | type-safe generics |
| `constexpr` | zero (compile time) | constants, checks |
| RAII | zero | leak-free resource management |
| `std::atomic` | same as C atomics | defined memory model |
| Virtual functions | one indirection (vtable) | runtime polymorphism |
| Exceptions | table + unwinding | error propagation |
| RTTI | type info tables | `dynamic_cast`, `typeid` |

> [!tip] The "zero-cost" test
> Compile the same logic in C and C++ with `-O2 -S`; diff the assembly. A `std::array` loop and a C array loop are usually identical.

---

## 2. Where C++ is used in systems

- **LLVM / Clang** — compilers
- **Chromium / V8** — browsers
- **Game engines** — Unreal, Unity runtime
- **Embedded** — Arduino, Mbed, some RTOSes
- **Finance / HFT** — latency-critical
- **Databases** — ClickHouse, RocksDB
- **Windows kernel** — yes, but with heavy restrictions
- **eBPF user-space** — libbpf is C, but many tools are C++
- **Linux kernel** — **no** (C + Rust)

---

## 3. Freestanding C++

You can use C++ without an OS:

```cpp
// -ffreestanding -fno-exceptions -fno-rtti -fno-threadsafe-statics
extern "C" void _start()
{
    const char msg[] = "hello\n";
    asm volatile("syscall" :: "a"(1), "D"(1), "S"(msg), "d"(sizeof msg - 1));
    asm volatile("syscall" :: "a"(60), "D"(0));
    __builtin_unreachable();
}
```

Compile:

```bash
g++ -ffreestanding -fno-exceptions -fno-rtti -nostdlib -static \
    -O2 start.cpp -o start
```

What you lose: `new`, exceptions, RTTI, the standard library, static constructors (unless you call them). What you keep: templates, `constexpr`, RAII, atomics.

---

## 4. Why Linux chose C (and later Rust)

| Reason | Detail |
|---|---|
| ABI stability | C has a simple, stable ABI; C++ name mangling varies |
| Predictability | no hidden allocations, exceptions, or vtables |
| Tooling | C compilers are ubiquitous and simple |
| History | Linux predates widespread C++ |
| Style | kernel wants explicit control flow and data layout |
| Rust | memory safety **without** GC, and `no_std` support |

C++ *could* be used with `-fno-exceptions -fno-rtti -fno-threadsafe-statics`, and some kernels do (e.g., Windows NT). But Linux values uniformity and long-term maintainability over language features.

> [!note] Rust in Linux 7.3.8
> There are **496 `.rs` files** and a full `rust/kernel/` crate. Rust is the kernel's chosen memory-safe language, not C++. See [[19-Rust-for-Linux]].

---

## 5. C++ features that map to kernel concepts

| C++ | Kernel equivalent |
|---|---|
| `std::unique_ptr<T>` | `kref` + release callback |
| `std::shared_ptr<T>` | refcount + RCU |
| `std::mutex` + `lock_guard` | `mutex` + `mutex_lock/unlock` |
| `std::atomic<T>` | `atomic_t`, `refcount_t` |
| `std::array<T,N>` | fixed array, `ARRAY_SIZE` |
| `std::span<T>` | `(ptr, len)` pairs, `struct iov_iter` |
| `std::optional<T>` | return + `-ENOENT` |
| `std::variant` | tagged union |
| `constexpr` | `#define`, enum |
| templates | macros / `void *` |
| `virtual` | `struct file_operations` |
| `concept` | sparse annotations, `__must_check` |

---

## 6. The C++ object model

```cpp
struct Point {
    int x, y;
    int sum() const { return x + y; }   // non-virtual: no overhead
};
```

Layout is the same as the C struct (plus alignment). A non-virtual method is just a function taking `this` as the first argument:

```asm
# p.sum() compiles roughly to:
mov 0x0(%rdi), %eax
add 0x4(%rdi), %eax
ret
```

A virtual method adds a vptr (8 bytes per object) and an indirect call.

```cpp
struct Shape {
    virtual double area() const = 0;
    virtual ~Shape() = default;
};
```

---

## 7. Compile flags for systems C++

```bash
g++ -std=c++20 -O2 -Wall -Wextra -Wpedantic \
    -fno-exceptions -fno-rtti -fno-threadsafe-statics \
    -fno-use-cxa-atexit -nostdlib -ffreestanding \
    -Wl,--build-id=none ...
```

| Flag | Effect |
|---|---|
| `-fno-exceptions` | no unwind tables; `throw` is a link error |
| `-fno-rtti` | no `dynamic_cast` / `typeid` |
| `-fno-threadsafe-statics` | no guard variables for local statics |
| `-ffreestanding` | no hosted assumptions |
| `-nostdlib` | don't link libstdc++/crt |
| `-fno-use-cxa-atexit` | simpler static destruction |

---

## 8. When to choose C++ over C

**Choose C++ when:** you need generic containers, RAII, and strong typing in a large userspace codebase, and you can afford the toolchain/ABI complexity.

**Choose C when:** you need ABI stability, minimal runtime, easy FFI, or you're writing kernel/firmware.

**Choose Rust when:** you want memory safety and modern ergonomics with C-level control, and the ecosystem/toolchain is acceptable.

---

## 9. Exercises

1. Compile a C and a C++ version of a vector dot product; diff the assembly.
2. Write a freestanding C++ `_start` that writes to stdout via a raw syscall.
3. Measure the size overhead of a virtual function.
4. Explain why exceptions are problematic in a kernel.
5. List three kernel APIs that mirror C++ standard-library types.

---

Next: [[02-RAII-and-Object-Lifetime]] · Back: [[Cpp-MOC]]
