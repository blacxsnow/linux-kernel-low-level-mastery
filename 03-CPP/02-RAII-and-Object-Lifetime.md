---
title: RAII and Object Lifetime
tags: [cpp, raii, lifetime]
status: evergreen
---

# 🧹 RAII and Object Lifetime

> [!abstract] The one idea
> An object's **constructor** acquires a resource; its **destructor** releases it. Because destructors run when scope ends (including during stack unwinding), cleanup becomes automatic and exception-safe. This is Resource Acquisition Is Initialization.

---

## 1. Lifetime rules

```cpp
{
    std::string s = "hello";   // constructor
    // ...
}                              // destructor runs here, always
```

Order of destruction is the reverse of construction. Members are destroyed in reverse declaration order, after the destructor body runs.

```cpp
struct S {
    A a;
    B b;
    ~S() { /* body runs first, then b, then a */ }
};
```

---

## 2. The RAII pattern

```cpp
class File {
    FILE *fp_;
public:
    explicit File(const char *path, const char *mode = "r")
        : fp_(std::fopen(path, mode))
    {
        if (!fp_) throw std::runtime_error("open failed");
    }
    ~File() { if (fp_) std::fclose(fp_); }

    File(const File &) = delete;             // no copies
    File &operator=(const File &) = delete;

    File(File &&o) noexcept : fp_(std::exchange(o.fp_, nullptr)) {}
    File &operator=(File &&o) noexcept {
        if (this != &o) { if (fp_) std::fclose(fp_); fp_ = std::exchange(o.fp_, nullptr); }
        return *this;
    }

    FILE *get() const { return fp_; }
};
```

No `close` call at every return path. No leak on exception. This is the C++ answer to the kernel's `goto err_*` unwinding.

---

## 3. Smart pointers

| Type | Ownership | Overhead | Use |
|---|---|---|---|
| `std::unique_ptr<T>` | exclusive | zero (same as raw pointer) | default |
| `std::shared_ptr<T>` | shared, refcounted | control block + atomics | shared ownership |
| `std::weak_ptr<T>` | non-owning observer | control block | break cycles |

```cpp
auto p = std::make_unique<int>(42);
auto q = std::make_unique<int[]>(100);     // arrays
std::unique_ptr<File> f = std::make_unique<File>("x");

auto s = std::make_shared<Foo>(1, 2);
std::weak_ptr<Foo> w = s;
```

`make_unique`/`make_shared` avoid separate allocations and are exception-safe.

> [!warning] Never `new`/`delete` in modern code
> Use `make_unique`/`make_shared` and containers. Raw `new` is for library implementers.

### Implement `unique_ptr`

```cpp
template <class T>
class unique_ptr {
    T *p_ = nullptr;
public:
    unique_ptr() = default;
    explicit unique_ptr(T *p) : p_(p) {}
    ~unique_ptr() { delete p_; }
    unique_ptr(const unique_ptr &) = delete;
    unique_ptr &operator=(const unique_ptr &) = delete;
    unique_ptr(unique_ptr &&o) noexcept : p_(std::exchange(o.p_, nullptr)) {}
    unique_ptr &operator=(unique_ptr &&o) noexcept {
        if (this != &o) { delete p_; p_ = std::exchange(o.p_, nullptr); }
        return *this;
    }
    T &operator*() const { return *p_; }
    T *operator->() const { return p_; }
    T *get() const { return p_; }
    explicit operator bool() const { return p_ != nullptr; }
};
```

---

## 4. Scoped guards

```cpp
class MutexGuard {
    std::mutex &m_;
public:
    explicit MutexGuard(std::mutex &m) : m_(m) { m_.lock(); }
    ~MutexGuard() { m_.unlock(); }
    MutexGuard(const MutexGuard &) = delete;
    MutexGuard &operator=(const MutexGuard &) = delete;
};

std::mutex m;
void f() {
    MutexGuard g(m);
    // critical section; unlock even if an exception is thrown
}
```

Standard library: `std::lock_guard`, `std::unique_lock`, `std::scoped_lock`.

```cpp
std::scoped_lock lock(m1, m2);   // deadlock-avoiding multi-lock
```

---

## 5. Object lifetime details

| Stage | What happens |
|---|---|
| Storage allocation | stack, heap, static |
| Construction | members then body |
| Lifetime | object is alive |
| Destruction | body then members (reverse) |
| Storage release | stack pop, `operator delete` |

Rules:
- Don't use an object before construction or after destruction.
- Virtual calls in constructors/destructors dispatch to the current class, not derived.
- `std::launder` for placement-new reuse.
- Alignment: `alignas`, `std::aligned_storage`.

---

## 6. Rule of zero / three / five

- **Rule of zero:** if you use RAII members, write no special members.
- **Rule of three:** if you define destructor, copy constructor, or copy assignment, define all three.
- **Rule of five:** add move constructor and move assignment.

```cpp
struct Good {
    std::vector<int> v;   // rule of zero: compiler-generated members are correct
};
```

---

## 7. RAII in C (the kernel pattern)

C has no destructors, so the kernel uses `goto` cleanup:

```c
int init(struct foo *f)
{
    int ret;
    ret = alloc_a(f); if (ret) return ret;
    ret = alloc_b(f); if (ret) goto free_a;
    ret = alloc_c(f); if (ret) goto free_b;
    return 0;
free_b: free_b(f);
free_a: free_a(f);
    return ret;
}
```

Newer kernel code uses `__free()` and `guard()`:

```c
guard(mutex)(&lock);
struct foo *p __free(kfree) = kmalloc(sizeof(*p), GFP_KERNEL);
```

This is RAII bolted onto C via compiler attributes.

---

## 8. Exercises

1. Implement `unique_ptr` and test move semantics.
2. Write an RAII wrapper for `FILE *`.
3. Write `MutexGuard` and use it in a threaded counter.
4. Explain why `shared_ptr` needs a control block.
5. Convert a C `goto` cleanup function to RAII.
6. Show that a destructor runs during stack unwinding after an exception.

---

Next: [[03-Value-Semantics-Move-and-Templates]] · Back: [[Cpp-MOC]]
