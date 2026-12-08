---
title: Sanitizers and Static Analysis
tags: [tooling, sanitizers, static-analysis, fuzzing]
status: evergreen
---

# 🧪 Sanitizers and Static Analysis

> [!abstract] The one idea
> Sanitizers instrument code at compile time to catch UB, memory errors, and races at runtime. Static analysers find bugs without running. Fuzzers generate inputs. Use all three.

---

## 1. AddressSanitizer (ASan)

```bash
gcc -fsanitize=address -fno-omit-frame-pointer -g app.c -o app
ASAN_OPTIONS=detect_leaks=1 ./app
```

Catches:
- heap/stack/global buffer overflow
- use-after-free
- double free
- use-after-return (`detect_stack_use_after_return=1`)
- leaks (LSan)

Output includes the allocation and free stacks. ~2× slowdown, ~2× memory.

---

## 2. UndefinedBehaviorSanitizer (UBSan)

```bash
gcc -fsanitize=undefined -fno-sanitize-recover=all -g app.c
```

Catches:
- signed overflow
- shift errors
- division by zero
- misaligned access
- null deref
- invalid enum values

`-fno-sanitize-recover=all` makes it abort instead of continue.

---

## 3. ThreadSanitizer (TSan)

```bash
gcc -fsanitize=thread -g app.c -o app -pthread
```

Detects data races and some deadlocks. It tracks happens-before via shadow memory. ~5–15× slowdown.

> [!warning] TSan and atomics
> TSan understands `std::atomic`, pthread, and C11 atomics. Raw `volatile` or inline asm may confuse it (false positives/negatives).

---

## 4. MemorySanitizer (MSan)

```bash
clang -fsanitize=memory -g app.c
```

Detects reads of uninitialised memory. Requires all code (including libc) to be instrumented; use with a sanitized libc or `-fsanitize-memory-track-origins`.

---

## 5. Combining sanitizers

ASan + UBSan:

```bash
gcc -fsanitize=address,undefined -fno-sanitize-recover=all -g app.c
```

ASan + TSan cannot be combined. Use separate runs.

---

## 6. Valgrind

```bash
valgrind --leak-check=full ./app
valgrind --tool=memcheck --track-origins=yes ./app
valgrind --tool=helgrind ./app       # races
valgrind --tool=drd ./app            # races
valgrind --tool=callgrind ./app      # profiling
valgrind --tool=massif ./app         # heap profile
```

No recompile needed; 10–50× slower. Great for leaks and uninitialised reads.

---

## 7. Static analysis

### clang-tidy

```bash
clang-tidy app.c -- -std=c17 -Iinclude
clang-tidy -checks='bugprone-*,cert-*,performance-*' app.c
```

### cppcheck

```bash
cppcheck --enable=all --inconclusive app.c
```

### GCC/Clang warnings

```bash
gcc -Wall -Wextra -Wpedantic -Wconversion -Wshadow -Wformat=2 \
    -Wstrict-prototypes -Wcast-align -Wnull-dereference
```

### Kernel tools

| Tool | Use |
|---|---|
| `sparse` | `__user`, `__iomem`, `__rcu` annotations |
| `smatch` | semantic checks |
| `coccinelle` | semantic patches |
| `checkpatch.pl` | style + common bugs |
| `0-day` | automated build/test |
| `syzbot` | fuzzing reports |

---

## 8. Fuzzing

| Fuzzer | Use |
|---|---|
| libFuzzer | in-process, coverage-guided |
| AFL++ | binary, forkserver |
| Honggfuzz | multi-threaded |
| syzkaller | syscall fuzzing (kernel) |
| KUnit | unit tests |
| kselftest | ABI tests |

```c
// libFuzzer target
int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
    parse(data, size);
    return 0;
}
```

```bash
clang -fsanitize=fuzzer,address fuzz.c -o fuzz
./fuzz corpus/
```

---

## 9. Kernel sanitizers

| Config | Detects |
|---|---|
| `KASAN` | out-of-bounds, use-after-free |
| `KCSAN` | data races |
| `UBSAN` | UB |
| `KFENCE` | sampling memory errors (low overhead) |
| `DEBUG_PAGEALLOC` | use-after-free pages |
| `SLUB_DEBUG` | slab corruption |
| `PROVE_LOCKING` | lock bugs |
| `DEBUG_ATOMIC_SLEEP` | sleeping in atomic |

Enable in a debug kernel and boot in QEMU.

---

## 10. CI pipeline

```yaml
# .github/workflows/ci.yml (sketch)
- run: make CFLAGS="-Wall -Wextra -Werror"
- run: make test
- run: ./app  # under ASan
- run: clang-tidy src/*.c
- run: cppcheck --error-exitcode=1 .
- run: ./fuzz -runs=100000
```

Catch bugs before review, not after deployment.

---

## 11. Exercises

1. Trigger and fix a use-after-free with ASan.
2. Find a signed overflow with UBSan.
3. Reproduce a race with TSan.
4. Run valgrind on a leaky program.
5. Add clang-tidy to a small project.
6. Build a fuzz target and run it for a minute.

---

Next: [[07-QEMU-and-Virtualization]] · Back: [[Tooling-MOC]]
