---
title: Preprocessor and Build
tags: [c, preprocessor, build, make]
status: evergreen
---

# ⚙️ Preprocessor and Build

> [!abstract] The one idea
> The preprocessor is a **textual macro expander** that runs before the compiler. It is powerful, untyped, and dangerous. The build system turns many translation units into one program.

---

## 1. `#include`

```c
#include <stdio.h>        /* system header: search system paths */
#include "myheader.h"     /* local header: search current dir first */
```

Include guards (portable):

```c
#ifndef MYHEADER_H
#define MYHEADER_H
/* ... */
#endif
```

Or `#pragma once` (widely supported, not standard).

> [!tip] Headers should be self-contained
> A header should include everything it needs. A common test: `gcc -fsyntax-only header.h` (with a wrapper `.c`).

---

## 2. Object-like and function-like macros

```c
#define PI 3.14159
#define MAX(a, b) ((a) > (b) ? (a) : (b))

#define STR(x)  #x
#define CAT(a,b) a##b
```

`MAX(i++, j++)` increments twice — macros are textual. Prefer `static inline` functions. Kernel has `max()`/`min()` with type checking in `include/linux/minmax.h`.

### Variadic macros (C99)

```c
#define LOG(fmt, ...) fprintf(stderr, "[log] " fmt "\n", __VA_ARGS__)
#define LOG2(fmt, ...) fprintf(stderr, fmt "\n", ##__VA_ARGS__)  /* GNU extension */
```

### `do { ... } while (0)`

```c
#define CHECK(x) do { \
    if (!(x)) { \
        fprintf(stderr, "check failed: %s\n", #x); \
        abort(); \
    } \
} while (0)
```

Makes the macro a single statement, safe in `if/else`.

### X-macros

```c
#define ERRORS(X) \
    X(OK,   0)    \
    X(EIO,  5)    \
    X(ENOMEM, 12)

#define AS_ENUM(name, val) E_##name = val,
enum { ERRORS(AS_ENUM) };

#define AS_STR(name, val) [E_##name] = #name,
static const char *err_names[] = { ERRORS(AS_STR) };
```

One list, many generated artifacts — used in the kernel for syscall tables and tracepoints.

---

## 3. Conditional compilation

```c
#if defined(__linux__) && __GNUC__ >= 12
#  define HAS_FEATURE 1
#else
#  define HAS_FEATURE 0
#endif

#ifdef DEBUG
#  define dbg(...) fprintf(stderr, __VA_ARGS__)
#else
#  define dbg(...) ((void)0)
#endif
```

Kernel: `IS_ENABLED(CONFIG_SMP)`, `#ifdef CONFIG_DEBUG_KERNEL`.

> [!warning] `#ifdef` is not configuration management
> Combinatorial explosion of `#ifdef`s makes code unreadable. The kernel tries to use `IS_ENABLED()` and runtime branches for compile-time constants so the compiler still sees both branches.

---

## 4. Predefined macros you should know

| Macro | Meaning |
|---|---|
| `__FILE__` | current file |
| `__LINE__` | current line |
| `__func__` | current function (C99) |
| `__DATE__`, `__TIME__` | build time |
| `__STDC_VERSION__` | `201710L` for C17 |
| `__GNUC__`, `__clang__` | compiler |
| `__x86_64__`, `__aarch64__` | architecture |
| `__SIZEOF_POINTER__` | pointer size |
| `__BYTE_ORDER__` | endianness |

---

## 5. Separate compilation

```bash
gcc -c a.c -o a.o
gcc -c b.c -o b.o
gcc a.o b.o -o prog
```

Each `.c` is a **translation unit**. The compiler sees one at a time; the linker resolves symbols across them.

```bash
nm a.o          # symbols
nm -u a.o       # undefined
readelf -s a.o
```

### Static library

```bash
ar rcs libmath.a add.o sub.o
gcc main.o -L. -lmath -o prog
```

The linker copies only needed objects into the executable.

### Shared library

```bash
gcc -fPIC -shared add.c sub.c -o libmath.so
gcc main.o -L. -lmath -Wl,-rpath,'$ORIGIN' -o prog
```

Loaded at runtime by `ld.so`; one copy in memory shared by processes.

---

## 6. Make

```make
CC      := gcc
CFLAGS  := -std=c17 -Wall -Wextra -O2 -g -MMD -MP
LDFLAGS :=
LDLIBS  :=

SRCS := $(wildcard *.c)
OBJS := $(SRCS:.c=.o)
DEPS := $(OBJS:.o=.d)
TARGET := app

all: $(TARGET)

$(TARGET): $(OBJS)
	$(CC) $(LDFLAGS) $^ $(LDLIBS) -o $@

%.o: %.c
	$(CC) $(CFLAGS) -c $< -o $@

-include $(DEPS)

clean:
	rm -f $(OBJS) $(DEPS) $(TARGET)

.PHONY: all clean
```

- `$@` target, `$<` first prerequisite, `$^` all prerequisites.
- `-MMD -MP` generates header dependencies automatically.

---

## 7. CMake (modern alternative)

```cmake
cmake_minimum_required(VERSION 3.20)
project(demo C)
set(CMAKE_C_STANDARD 17)
set(CMAKE_C_STANDARD_REQUIRED ON)
add_executable(app main.c util.c)
target_compile_options(app PRIVATE -Wall -Wextra -Wpedantic)
target_compile_definitions(app PRIVATE DEBUG=1)
```

```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=Debug
cmake --build build -j
```

---

## 8. The kernel's build system

Linux does **not** use autotools or CMake. It has **Kbuild**:

```make
obj-y += foo.o
obj-$(CONFIG_FOO) += foo.o
foo-y := foo_main.o foo_util.o
```

- `Kconfig` files define configuration symbols and dependencies.
- `make defconfig`, `make menuconfig`, `make olddefconfig`.
- `make -j$(nproc)` builds `vmlinux`, modules, and DTBs.
- `make M=drivers/foo modules` builds out-of-tree modules.

Full detail: [[02-Building-and-Configuring]].

---

## 9. Exercises

1. Write a header with an include guard and include it twice.
2. Implement `MIN`/`MAX` macros safely; test with side effects.
3. Build a small multi-file project with Make, then with CMake.
4. Create a static and a shared library; inspect with `nm` and `ldd`.
5. Write an X-macro that generates an enum and a string table.
6. Use `gcc -E` to see a macro expand.

---

Next: [[08-Undefined-Behavior-and-Strict-Aliasing]] · Back: [[C-MOC]]
