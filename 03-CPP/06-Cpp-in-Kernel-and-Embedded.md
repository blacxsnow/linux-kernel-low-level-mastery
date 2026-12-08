---
title: C++ in Kernel and Embedded
tags: [cpp, kernel, embedded, freestanding]
status: evergreen
---

# 🔩 C++ in Kernel and Embedded

> [!abstract] The one idea
> C++ can run bare-metal or in a kernel, but only the **freestanding subset**: no exceptions, no RTTI, no standard library, no hidden runtime. You must control allocation, static initialisation, and the ABI.

---

## 1. The freestanding environment

```bash
g++ -ffreestanding -fno-exceptions -fno-rtti \
    -fno-threadsafe-statics -fno-use-cxa-atexit \
    -nostdlib -static -O2 \
    -Wl,-T,linker.ld start.cpp -o kernel.elf
```

What's missing:

| Feature | Why |
|---|---|
| `new`/`delete` | needs an allocator; provide `operator new` |
| exceptions | needs unwind tables and runtime |
| RTTI | needs type-info tables |
| `std::` library | needs an OS |
| static constructors | need an init array walker |
| thread-safe statics | need `__cxa_guard_*` |

---

## 2. Provide the runtime pieces

```cpp
// minimal operator new/delete
void *operator new(size_t n) { return kmalloc(n); }
void operator delete(void *p) noexcept { kfree(p); }
void operator delete(void *p, size_t) noexcept { kfree(p); }

// static constructors (called by startup code)
extern "C" void (*__init_array_start[])(void);
extern "C" void (*__init_array_end[])(void);
void run_static_ctors() {
    for (auto p = __init_array_start; p != __init_array_end; ++p)
        (*p)();
}
```

Compile with `-fno-exceptions` and don't use `throw`. If you need error handling, use `std::optional`, `std::expected` (C++23), or return codes.

---

## 3. Placement new and manual lifetime

```cpp
alignas(T) unsigned char storage[sizeof(T)];
T *p = new (storage) T(args);     // construct in place
p->~T();                          // destroy manually
```

The kernel does this conceptually with slab objects and `kmem_cache_alloc` + constructors. C++ containers use allocators and placement new.

Custom allocator:

```cpp
template <class T>
struct KernelAllocator {
    using value_type = T;
    T *allocate(size_t n) { return static_cast<T *>(kmalloc(n * sizeof(T), GFP_KERNEL)); }
    void deallocate(T *p, size_t) { kfree(p); }
};
```

---

## 4. Virtual dispatch without RTTI

```cpp
struct FileOps {
    virtual ssize_t read(void *buf, size_t n) = 0;
    virtual ssize_t write(const void *buf, size_t n) = 0;
    virtual ~FileOps() = default;
};
```

This is exactly `struct file_operations` in C, but with a vtable. Cost: 8-byte vptr per object, one indirect call. In a kernel you often prefer the C struct-of-function-pointers because it's explicit, ABI-stable, and initialisable as static data.

---

## 5. Static initialisation order

```cpp
// a.cpp
int a = f();
// b.cpp
int b = g();   // may run before a
```

The order across translation units is **unspecified** (the "static initialisation order fiasco"). Solutions:

- `constinit` (C++20) for constant initialisation.
- Function-local statics (initialised on first use).
- Explicit init functions called from `start_kernel`.
- Avoid global constructors entirely in kernels.

---

## 6. C++ in real kernels

| Kernel | C++? | Notes |
|---|---|---|
| Linux | No | C + Rust |
| Windows NT | Yes, restricted | no exceptions in many paths, custom RTTI |
| Fuchsia | Yes | Zircon uses C++ heavily |
| Haiku | Yes | |
| some RTOSes | Yes | FreeRTOS C, others C++ |
| bare-metal | Yes | with `-ffreestanding` |

Fuchsia is the existence proof that a modern kernel can be C++; Linux's choice is cultural and historical as much as technical.

---

## 7. C++ vs Rust for kernel work

| Dimension | C++ | Rust |
|---|---|---|
| Memory safety | manual | borrow checker |
| Runtime | optional | `no_std`, panic handler |
| Exceptions | optional | `panic!` / abort |
| Generics | templates | traits |
| ABI | name mangling | `extern "C"` |
| Kernel support | none in Linux | first-class since 6.1 |
| Toolchain | mature | maturing |
| Learning curve | high | high |

Linux chose Rust because it provides **compile-time memory safety** without a GC and with a `no_std` story, while C++'s safety is opt-in and its runtime assumptions are awkward in a kernel.

---

## 8. Embedded C++ checklist

- [ ] `-ffreestanding -fno-exceptions -fno-rtti -fno-threadsafe-statics`
- [ ] Provide `operator new`/`delete` or ban dynamic allocation
- [ ] Avoid global constructors; use `constinit` or explicit init
- [ ] Use `std::array`, `std::span`, `std::optional` (header-only, no allocation)
- [ ] Avoid `<iostream>`, `<string>`, `<vector>` unless you provide an allocator
- [ ] Link with a custom linker script
- [ ] Implement `__cxa_pure_virtual`, `__cxa_atexit` stubs if needed
- [ ] Check `.init_array` is run
- [ ] Measure code size (`size`, `nm --size-sort`)

---

## 9. Exercises

1. Build a freestanding C++ program that writes "hello" via a raw syscall.
2. Provide `operator new` backed by a static bump allocator.
3. Implement a `FileOps` interface and a vtable-based dispatch.
4. Show the static-init-order bug and fix it with `constinit`.
5. Compare the size of a C `struct file_operations` vs a C++ vtable class.
6. Read one Fuchsia or Windows kernel C++ guideline; summarise the restrictions.

---

Next: [[Cpp-Exercises]] · Back: [[Cpp-MOC]]
