---
title: Toolchain and Build
tags: [tooling, compiler, linker, make]
status: evergreen
---

# 🔧 Toolchain and Build

> [!abstract] The one idea
> The compiler is a pipeline of **preprocess → compile → assemble → link**. Every stage has flags that change correctness or performance. Know them.

---

## 1. The stages

```bash
gcc -E hello.c -o hello.i     # preprocess
gcc -S hello.i -o hello.s     # compile
gcc -c hello.s -o hello.o     # assemble
gcc hello.o -o hello          # link
```

```bash
gcc -v hello.c -o hello       # show the full command lines
```

---

## 2. Flags that matter

| Flag | Effect |
|---|---|
| `-std=c17` / `-std=gnu17` | language standard |
| `-Wall -Wextra -Wpedantic` | warnings |
| `-Werror` | warnings are errors |
| `-Wconversion -Wshadow` | stricter checks |
| `-O0/-O1/-O2/-O3/-Os/-Og` | optimisation |
| `-g` / `-g3` | debug info |
| `-fno-omit-frame-pointer` | reliable stacks |
| `-fno-strict-aliasing` | disable aliasing assumptions |
| `-fstack-protector-strong` | canaries |
| `-D_FORTIFY_SOURCE=2` | bounds checks |
| `-fPIC` / `-fPIE` | position independence |
| `-pie` / `-no-pie` | executable type |
| `-static` / `-shared` | linkage |
| `-march=native` | CPU-specific code |
| `-pthread` | threads |
| `-fsanitize=...` | instrumentation |
| `-Wl,<opt>` | pass to linker |
| `-L<dir>` / `-l<lib>` | library search/link |
| `-I<dir>` / `-isystem` | include paths |
| `-MMD -MP` | dependency generation |

---

## 3. Optimisation levels

| Level | Trade-off |
|---|---|
| `-O0` | fastest compile, easiest debug |
| `-O1` | basic |
| `-O2` | standard release |
| `-O3` | aggressive (vectorisation, inlining) |
| `-Os` | size |
| `-Og` | debug-friendly optimisation |

> [!warning] UB and optimisation
> Code with undefined behaviour can behave differently at `-O0` and `-O2`. Turn on `-fno-strict-aliasing` only if you must; fix the bug instead.

---

## 4. Static vs shared libraries

```bash
# static
gcc -c util.c -o util.o
ar rcs libutil.a util.o
gcc main.o -L. -lutil -o app-static

# shared
gcc -fPIC -c util.c -o util.o
gcc -shared util.o -o libutil.so
gcc main.o -L. -lutil -Wl,-rpath,'$ORIGIN' -o app-shared
```

| | Static | Shared |
|---|---|---|
| Size | larger binary | smaller |
| Startup | no loader | loader + relocations |
| Updates | relink | replace `.so` |
| Memory | per-process | shared pages |
| Portability | self-contained | needs libs |

---

## 5. Make essentials

```make
CC      := gcc
CFLAGS  := -std=c17 -O2 -g -Wall -Wextra -MMD -MP
LDFLAGS :=
LDLIBS  := -lm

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

| Automatic var | Meaning |
|---|---|
| `$@` | target |
| `$<` | first prerequisite |
| `$^` | all prerequisites |
| `$*` | stem |

---

## 6. Cross-compilation

```bash
# ARM64
aarch64-linux-gnu-gcc -o app app.c
# static, freestanding
aarch64-linux-gnu-gcc -ffreestanding -nostdlib -static -o app app.c
```

Kernel uses `CROSS_COMPILE=aarch64-linux-gnu- ARCH=arm64`.

---

## 7. ccache and distcc

```bash
export CC="ccache gcc"
ccache -s
```

Caches object files by hash of source + flags. Huge win for kernel rebuilds. `distcc`/`icecc` distribute compilation.

---

## 8. Build systems

| System | Use |
|---|---|
| Make | simple, universal |
| CMake | cross-platform, IDE |
| Meson/Ninja | fast, modern |
| Autotools | legacy |
| Bazel | large monorepos |
| Kbuild | Linux kernel |

---

## 9. Reproducible builds

- Avoid `__DATE__`, `__TIME__`, absolute paths.
- Use `-ffile-prefix-map`.
- Set `SOURCE_DATE_EPOCH`.
- Compare hashes across builds.

```bash
gcc -ffile-prefix-map=$PWD=. -g -c a.c
```

---

## 10. Exercises

1. Compile one file through all four stages; inspect each.
2. Build a static and shared library; compare `ldd` and size.
3. Use `-MMD -MP` and verify dependency files.
4. Cross-compile for ARM64 with `aarch64-linux-gnu-gcc`.
5. Enable `ccache` and measure a rebuild.
6. Reproduce the same binary twice and compare hashes.

---

Next: [[02-ELF-and-Linking]] · Back: [[Tooling-MOC]]
