---
title: Number Systems and Data Representation
tags: [cs, foundations, bits]
status: evergreen
prerequisites: []
related: [02-Types-and-Representation]
---

# 🔢 Number Systems and Data Representation

> [!abstract] The one idea
> A computer stores **bits**, and every type is an *interpretation* of those bits. Signed vs unsigned, integer vs float, pointer vs integer — same bytes, different meaning. Most "impossible" bugs are representation bugs.

---

## 1. Positional number systems

Base $b$ with digits $d_i$:

$$N = \sum_{i=0}^{n-1} d_i \, b^i$$

| Base | Name | Digits | C prefix | Example |
|---|---|---|---|---|
| 2 | binary | 0–1 | `0b` (C23/GCC) | `0b1011` = 11 |
| 8 | octal | 0–7 | `0` | `013` = 11 |
| 10 | decimal | 0–9 | — | `11` |
| 16 | hexadecimal | 0–9, A–F | `0x` | `0xB` = 11 |

> [!tip] Hex is just shorthand for binary
> Each hex digit = exactly 4 bits. `0xF` = `1111`, `0xA5` = `1010 0101`. Learn the 16 nibble patterns and you can read memory dumps.

### Conversion drill

```
decimal 305
  ÷16 = 19 rem 1  → low nibble 1
  ÷16 =  1 rem 3
  ÷16 =  0 rem 1  → 0x131
binary: 0001 0011 0001
```

---

## 2. Fixed-width integers

C types are **not** abstract integers; they are widths.

| Type (LP64) | Bytes | Bits | Range (signed) |
|---|---:|---:|---|
| `int8_t` | 1 | 8 | −128 … 127 |
| `uint8_t` | 1 | 8 | 0 … 255 |
| `int16_t` | 2 | 16 | −32,768 … 32,767 |
| `int32_t` | 4 | 32 | −2,147,483,648 … 2,147,483,647 |
| `int64_t` | 8 | 64 | −9.22×10¹⁸ … 9.22×10¹⁸ |
| `size_t` | 8 | 64 | 0 … 2⁶⁴−1 |

> [!warning] `long` is 64-bit on Linux x86-64 but 32-bit on Windows LLP64
> Kernel code uses explicit `u32`, `u64`, `size_t`, `phys_addr_t` to avoid this. See `include/linux/types.h`.

---

## 3. Two's complement

Negative numbers are stored as **invert and add one**:

```
 5 = 0000 0101
−5 = 1111 1011   ( ~5 + 1 )
```

Properties:

- One representation of zero (unlike sign-magnitude).
- Addition/subtraction use the **same hardware adder**.
- Range is asymmetric: `INT_MIN` has no positive counterpart, so `abs(INT_MIN)` is UB.
- `-x == ~x + 1` for all `x` (including 0, in unsigned wraparound).

### Sign extension

When widening a signed value, the sign bit is replicated:

```c
int8_t  a = -1;        /* 0xFF */
int32_t b = a;         /* 0xFFFFFFFF, not 0x000000FF */
```

This is why casting `char` to `int` can surprise you; use `unsigned char` for raw bytes.

---

## 4. Unsigned wraparound

Unsigned arithmetic is **modulo 2ⁿ** and is *defined*:

```c
uint8_t x = 255;
x++;                 /* 0, defined */
uint8_t y = 0;
y--;                 /* 255, defined */
```

Signed overflow is **undefined behaviour**. The compiler may assume it never happens and optimise accordingly (see [[08-Undefined-Behavior-and-Strict-Aliasing]]).

> [!example] Kernel idiom
> `include/linux/overflow.h` provides `check_add_overflow()`, `check_mul_overflow()`, `size_mul()`, `array_size()` so drivers don't hand-roll overflow checks.

---

## 5. Bit manipulation

| Operation | C | Meaning |
|---|---|---|
| Set bit n | `x \|= (1u << n)` | OR |
| Clear bit n | `x &= ~(1u << n)` | AND NOT |
| Toggle bit n | `x ^= (1u << n)` | XOR |
| Test bit n | `x & (1u << n)` | AND |
| Lowest set bit | `x & -x` | isolates lsb |
| Clear lowest set bit | `x & (x - 1)` | Brian Kernighan |
| Population count | `__builtin_popcount(x)` | number of 1s |
| Count trailing zeros | `__builtin_ctz(x)` | index of lsb |

Kernel helpers: `BIT(n)`, `GENMASK(h, l)`, `FIELD_GET()`, `FIELD_PREP()` in `include/linux/bits.h` and `include/linux/bitfield.h`.

```c
#define BIT(nr)          (1UL << (nr))
#define GENMASK(h, l)    (((~0UL) << (l)) & (~0UL >> (BITS_PER_LONG - 1 - (h))))
```

---

## 6. Floating point (IEEE-754)

32-bit `float`: 1 sign, 8 exponent, 23 mantissa.

$$x = (-1)^s \times 1.m \times 2^{e-127}$$

| Value | Bits |
|---|---|
| `+0.0` | `0x00000000` |
| `-0.0` | `0x80000000` |
| `1.0` | `0x3F800000` |
| `+∞` | `0x7F800000` |
| NaN | `0x7FC00000` (quiet) |

> [!warning] Never compare floats with `==`
> Use a tolerance, and remember `NaN != NaN`. The kernel generally **avoids floating point** in core code: no FP context is saved on kernel entry on many paths, and FP in interrupt context is forbidden. See `Documentation/core-api/floating-point.rst`.

---

## 7. Endianness

| Order | First byte in memory | Example `0x11223344` |
|---|---|---|
| Little-endian (x86, ARM default) | least significant | `44 33 22 11` |
| Big-endian (network, s390) | most significant | `11 22 33 44` |

```c
#include <arpa/inet.h>
uint32_t net = htonl(host);   /* host → network (big-endian) */
uint32_t host = ntohl(net);
```

Kernel: `cpu_to_le32()`, `le32_to_cpu()`, `__be32`, `__le32` (sparse-checked types). See `include/uapi/linux/byteorder/`.

---

## 8. Pointers are just integers (with type)

On x86-64 a pointer is 64 bits. The type tells the compiler how many bytes to load and how to scale pointer arithmetic:

```c
int    *p;   p + 1  → +4 bytes
char   *q;   q + 1  → +1 byte
struct foo *r; r + 1 → +sizeof(struct foo)
```

Virtual addresses on x86-64 are 48-bit canonical (sign-extended to 64). The top bits must all equal bit 47, or the CPU faults. That's why user space ends at `0x00007fffffffffff` and kernel space starts at `0xffff800000000000`.

---

## 9. Practice

1. Convert `0xDEADBEEF` to binary and decimal.
2. What is `(int8_t)0x80`? What is `(int8_t)0xFF`?
3. Compute `x & (x-1)` for `x = 0b10110000`. What does it do?
4. Encode `-42` in 8-bit two's complement.
5. Why does `uint8_t x = 200; x += 100;` print `44`?

**Answers:** 1) `1101 1110 1010 1101 1011 1110 1110 1111`, 3,735,928,559. 2) −128, −1. 3) `0b10100000`, clears lowest set bit. 4) `1101 0110`. 5) 300 mod 256 = 44.

---

Next: [[Boolean-Logic-and-Digital-Circuits]] · See also [[02-Types-and-Representation]]
