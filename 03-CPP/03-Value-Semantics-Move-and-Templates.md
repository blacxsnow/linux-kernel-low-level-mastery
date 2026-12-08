---
title: Value Semantics, Move and Templates
tags: [cpp, move, templates]
status: evergreen
---

# 📦 Value Semantics, Move and Templates

> [!abstract] The one idea
> C++ lets types behave like **values** (copyable, assignable) or like **resources** (movable, unique). Move semantics make resource transfer cheap; templates make generic code type-safe and zero-cost.

---

## 1. Value categories

| Category | Binding | Example |
|---|---|---|
| lvalue | has a name/address | `x`, `arr[i]`, `*p` |
| prvalue | temporary value | `42`, `x + y`, `f()` returning by value |
| xvalue | expiring object | `std::move(x)`, `static_cast<T&&>(x)` |

`std::move` does **not move**; it casts to an rvalue reference, enabling the move constructor.

```cpp
std::string a = "hello";
std::string b = std::move(a);   // a is moved-from (valid but unspecified)
```

---

## 2. Copy vs move

```cpp
class Buffer {
    char *data_;
    size_t size_;
public:
    Buffer(size_t n) : data_(new char[n]), size_(n) {}

    // copy: deep
    Buffer(const Buffer &o) : data_(new char[o.size_]), size_(o.size_) {
        std::memcpy(data_, o.data_, size_);
    }
    Buffer &operator=(const Buffer &o) {
        if (this != &o) {
            char *d = new char[o.size_];
            std::memcpy(d, o.data_, o.size_);
            delete[] data_;
            data_ = d; size_ = o.size_;
        }
        return *this;
    }

    // move: steal
    Buffer(Buffer &&o) noexcept
        : data_(std::exchange(o.data_, nullptr)), size_(std::exchange(o.size_, 0)) {}
    Buffer &operator=(Buffer &&o) noexcept {
        if (this != &o) {
            delete[] data_;
            data_ = std::exchange(o.data_, nullptr);
            size_ = std::exchange(o.size_, 0);
        }
        return *this;
    }

    ~Buffer() { delete[] data_; }
};
```

> [!tip] Mark moves `noexcept`
> `std::vector` uses move only if it is `noexcept`; otherwise it copies to preserve the strong exception guarantee.

---

## 3. Perfect forwarding

```cpp
template <class T>
void wrapper(T &&arg) {           // forwarding reference
    target(std::forward<T>(arg)); // preserves value category
}
```

```cpp
template <class... Args>
auto make(Args &&...args) {
    return T(std::forward<Args>(args)...);
}
```

`std::forward` keeps lvalues as lvalues and rvalues as rvalues. Without it, named parameters are always lvalues.

---

## 4. Function templates

```cpp
template <class T>
T max(T a, T b) { return a < b ? b : a; }

template <class T, size_t N>
constexpr size_t array_size(T (&)[N]) { return N; }

template <typename T>
void print(const T &v) { std::cout << v; }

template <typename T, typename... Rest>
void print(const T &first, const Rest &...rest) {
    std::cout << first;
    if constexpr (sizeof...(rest)) { std::cout << ", "; print(rest...); }
}
```

Templates are instantiated at compile time; errors surface at instantiation. They are **type-safe macros** with no runtime cost.

---

## 5. Class templates

```cpp
template <class T, size_t N>
class StaticVector {
    T data_[N];
    size_t size_ = 0;
public:
    void push_back(const T &v) { require(size_ < N); data_[size_++] = v; }
    T &operator[](size_t i) { return data_[i]; }
    size_t size() const { return size_; }
};
```

### Specialisation

```cpp
template <> struct Printer<int> { static void print(int v) { printf("%d", v); } };
```

### Variable templates (C++14)

```cpp
template <class T> constexpr bool is_pointer_v = std::is_pointer_v<T>;
```

---

## 6. Concepts (C++20)

```cpp
template <class T>
concept Numeric = std::is_arithmetic_v<T>;

template <Numeric T>
T square(T x) { return x * x; }

// or
template <class T> requires requires(T a, T b) { { a + b } -> std::same_as<T>; }
T add(T a, T b) { return a + b; }
```

Concepts give readable errors and constrain overloads.

---

## 7. SFINAE and `if constexpr`

Before concepts, templates used SFINAE:

```cpp
template <class T, std::enable_if_t<std::is_integral_v<T>, int> = 0>
void f(T) { /* integral only */ }
```

Modern code prefers `if constexpr`:

```cpp
template <class T>
void serialize(T v) {
    if constexpr (std::is_pointer_v<T>) {
        serialize(*v);
    } else {
        write_bytes(&v, sizeof v);
    }
}
```

---

## 8. Templates in systems code

| Use | Example |
|---|---|
| Fixed-size containers | `std::array<T,N>` |
| Type-safe units | `Duration<Ms>`, `Address<Physical>` |
| Dispatch | CRTP, policy classes |
| Serialisation | compile-time field reflection (limited) |
| Allocators | `std::allocator_traits` |

> [!warning] Code bloat
> Each instantiation is separate code. A template used with 50 types can bloat the binary and hurt i-cache. Measure.

---

## 9. Exercises

1. Implement `Buffer` with copy and move; verify with `std::move`.
2. Write a variadic `print` with `if constexpr`.
3. Implement `StaticVector<T,N>`.
4. Write a `concept` for "addable" types.
5. Show the difference between `T&&` and `std::forward<T>`.
6. Explain why move constructors should be `noexcept`.

---

Next: [[04-Constexpr-and-Compile-Time]] · Back: [[Cpp-MOC]]
