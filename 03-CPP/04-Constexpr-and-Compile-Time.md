---
title: Constexpr and Compile-Time
tags: [cpp, constexpr, metaprogramming]
status: evergreen
---

# ⏱️ Constexpr and Compile-Time

> [!abstract] The one idea
> C++ can run code at **compile time**. `constexpr` functions and variables, `if constexpr`, and `consteval` move work from runtime to build time — zero runtime cost, earlier errors.

---

## 1. `constexpr` variables

```cpp
constexpr int N = 100;
constexpr double pi = 3.141592653589793;
constexpr int squares[] = {1, 4, 9, 16};
static_assert(N == 100);
```

A `constexpr` variable must be initialised by a constant expression and is implicitly `const`.

---

## 2. `constexpr` functions

```cpp
constexpr int factorial(int n) {
    int r = 1;
    for (int i = 2; i <= n; i++) r *= i;
    return r;
}

constexpr int f = factorial(10);   // computed at compile time
int g = factorial(n);              // may run at runtime
```

Since C++14, `constexpr` functions can contain loops, locals, and branches. Since C++20, they can allocate (with `std::vector`/`std::string`) as long as the allocation doesn't escape.

---

## 3. `if constexpr` (C++17)

```cpp
template <class T>
auto size_of(const T &) {
    if constexpr (std::is_pointer_v<T>)
        return sizeof(*std::declval<T>());
    else
        return sizeof(T);
}
```

The discarded branch is not instantiated. This replaces most SFINAE and tag dispatch.

---

## 4. `consteval` and `constinit` (C++20)

```cpp
consteval int must_be_compile_time(int x) { return x * 2; }
// int y = must_be_compile_time(runtime_value);  // error

constinit int global = compute();   // initialised at compile time,
                                    // but mutable at runtime
```

`consteval` = *immediate function*, must produce a constant. `constinit` = static initialisation, avoids static init order fiasco.

---

## 5. Type traits

```cpp
#include <type_traits>

static_assert(std::is_integral_v<int>);
static_assert(!std::is_pointer_v<int>);
static_assert(std::is_same_v<int, std::int32_t>);

template <class T>
using remove_cvref_t = std::remove_cv_t<std::remove_reference_t<T>>;
```

Roll your own:

```cpp
template <class T> struct is_pointer : std::false_type {};
template <class T> struct is_pointer<T *> : std::true_type {};
```

---

## 6. Compile-time containers

```cpp
constexpr auto make_table() {
    std::array<int, 256> t{};
    for (int i = 0; i < 256; i++) t[i] = i * i;
    return t;
}
constexpr auto table = make_table();
```

This replaces runtime initialisation and generated code. Used for CRC tables, lookup tables, and unit conversions.

---

## 7. Compile-time string hashing

```cpp
constexpr uint32_t hash(const char *s, uint32_t h = 2166136261u) {
    return *s ? hash(s + 1, (h ^ (unsigned char)*s) * 16777619u) : h;
}
constexpr uint32_t operator""_h(const char *s, size_t) { return hash(s); }

switch (cmd) {
case "open"_h:  /* ... */ break;
case "close"_h: /* ... */ break;
}
```

Zero-cost command parsing. Used in game engines and some embedded frameworks.

---

## 8. `constexpr` and the kernel

The kernel uses C, so compile-time computation is done with macros, `enum`, and `BUILD_BUG_ON`. C23's `constexpr` and `static_assert` narrow the gap. Rust's `const fn` plays the same role in `rust/kernel/`.

| Goal | C | C++ | Rust |
|---|---|---|---|
| constant | `#define` / `enum` | `constexpr` | `const` |
| assert | `BUILD_BUG_ON` | `static_assert` | `const { assert!() }` |
| generic | macro / `void *` | template | generic |
| compile-time fn | macro | `constexpr`/`consteval` | `const fn` |

---

## 9. Limits and cautions

- Compile-time computation increases build time and memory.
- `constexpr` functions must be valid at runtime too (unless `consteval`).
- Error messages can be enormous.
- Don't move heavy work to compile time just because you can; measure build time.
- `constexpr` is not a security boundary; the binary still contains the results.

---

## 10. Exercises

1. Write `constexpr` `fib`, `gcd`, `is_prime`; verify with `static_assert`.
2. Build a compile-time sine table.
3. Implement `if constexpr` dispatch for integer vs pointer.
4. Write a `consteval` function that rejects runtime input.
5. Implement a compile-time `type_name` using `__PRETTY_FUNCTION__`.
6. Compare compile time and runtime for a large lookup table.

---

Next: [[05-Atomics-and-Memory-Model]] · Back: [[Cpp-MOC]]
