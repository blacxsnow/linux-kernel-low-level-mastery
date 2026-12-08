---
title: C++ Exercises
tags: [cpp, exercises]
status: evergreen
---

# 🏋️ C++ Exercises — 20 Problems

Compile with `-std=c++20 -Wall -Wextra -Wpedantic -fsanitize=address,undefined`.

## Lifetime & RAII

1. 🟢 Write an RAII `File` wrapper; verify it closes on early return and exception.
2. 🟢 Implement `MutexGuard`; test with two threads.
3. 🟡 Implement `unique_ptr` with move semantics.
4. 🟡 Implement a simple `shared_ptr` with an atomic refcount (no weak_ptr).
5. 🔴 Implement `scope_exit` (run a lambda on scope exit).

## Value semantics

6. 🟢 Write a `Buffer` class with deep copy.
7. 🟡 Add move constructor/assignment; verify no copy occurs with `std::move`.
8. 🟡 Implement the rule of five for a resource-owning class.
9. 🔴 Implement a small `StaticVector<T,N>` with iterators.

## Templates

10. 🟢 Write `max`, `min`, `clamp` templates.
11. 🟡 Write a variadic `print` with `if constexpr`.
12. 🟡 Write a `concept` for "iterable" and constrain a `sum`.
13. 🔴 Implement a compile-time `tuple` and `get<I>`.

## constexpr

14. 🟢 Write `constexpr` factorial and `static_assert`.
15. 🟡 Build a compile-time CRC32 table.
16. 🔴 Implement a `consteval` parser for a tiny expression language.

## Atomics

17. 🟢 Write a lock-free counter; test with 8 threads.
18. 🟡 Implement a spinlock with `atomic_flag`.
19. 🔴 Implement a bounded MPMC queue; test under TSan.
20. 🔴 Explain and demonstrate the ABA problem.

---

## Selected solutions

### 5 — scope_exit

```cpp
template <class F>
class ScopeExit {
    F f_;
public:
    explicit ScopeExit(F f) : f_(std::move(f)) {}
    ~ScopeExit() { f_(); }
    ScopeExit(const ScopeExit &) = delete;
    ScopeExit &operator=(const ScopeExit &) = delete;
};

template <class F> ScopeExit<F> on_scope_exit(F f) { return ScopeExit<F>(std::move(f)); }
```

### 12 — concept

```cpp
template <class T>
concept Iterable = requires(T t) {
    { std::begin(t) } -> std::input_iterator;
    { std::end(t) }   -> std::sentinel_for<decltype(std::begin(t))>;
};

template <Iterable T>
auto sum(const T &t) {
    typename std::iterator_traits<decltype(std::begin(t))>::value_type s{};
    for (auto v : t) s += v;
    return s;
}
```

### 18 — spinlock

```cpp
class Spinlock {
    std::atomic_flag flag_ = ATOMIC_FLAG_INIT;
public:
    void lock() {
        while (flag_.test_and_set(std::memory_order_acquire))
            while (flag_.test(std::memory_order_relaxed))
                ; // spin
    }
    void unlock() { flag_.clear(std::memory_order_release); }
};
```

### 19 — MPMC sketch

Use a ring of slots with per-slot sequence numbers (Vyukov queue):

```cpp
struct Cell { std::atomic<size_t> seq; T data; };
// enqueue: wait until cell.seq == pos, write data, seq = pos+1 (release)
// dequeue: wait until cell.seq == pos+1, read data, seq = pos + capacity (release)
```

---

## Grading

| Score | Level |
|---|---|
| 1–6 | C++ beginner |
| 7–13 | Competent systems C++ |
| 14–20 | Advanced / library author |

Back: [[Cpp-MOC]] · Next: [[Architecture-MOC]]
