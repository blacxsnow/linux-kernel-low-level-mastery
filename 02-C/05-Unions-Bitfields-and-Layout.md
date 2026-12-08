---
title: Unions, Bitfields and Layout
tags: [c, unions, bitfields, abi]
status: evergreen
---

# 🧩 Unions, Bitfields and Layout

> [!abstract] The one idea
> A union overlays members at the **same address**; a bitfield packs integers at the **bit** level. Both are powerful and both are full of implementation-defined corners. The kernel uses them for tagged data, hardware registers, and compact flags.

---

## 1. Unions

```c
union value {
    int          i;
    float        f;
    unsigned char bytes[4];
};

union value v;
v.i = 0x3f800000;
printf("%f\n", v.f);        /* 1.0 on IEEE-754 little-endian */
printf("%02x\n", v.bytes[3]); /* 3f */
```

- Size = size of largest member.
- Alignment = strictest member.
- Writing one member and reading another is **type punning**.

> [!warning] Type punning is not portable
> In C it is allowed (with implementation-defined interpretation), but in C++ it is UB except for common initial sequences. The safe, portable way is:
> ```c
> float f;
> uint32_t u;
> memcpy(&u, &f, sizeof u);
> ```

Kernel avoids float punning; it does use unions for **tagged unions** and for overlapping storage.

### Tagged union

```c
struct event {
    enum { EV_INT, EV_STR } type;
    union {
        int  i;
        char *s;
    } u;
};
```

This is how `struct kobj_attribute`, netlink attributes, and many protocols work.

---

## 2. Bitfields

```c
struct flags {
    unsigned int read  : 1;
    unsigned int write : 1;
    unsigned int exec  : 1;
    unsigned int mode  : 5;
    unsigned int       : 0;   /* force next storage unit */
};
```

- The number after `:` is the width in bits.
- Width 0 forces alignment to the next storage unit.
- Layout (order, packing, straddling) is **implementation-defined**.
- Taking the address of a bitfield is illegal.
- Signed bitfields are especially treacherous.

> [!warning] Never use bitfields for wire formats
> Compilers differ on bit order and packing. Use explicit masks and shifts for protocols and hardware registers.

### Portable bit manipulation instead

```c
#define READ   (1u << 0)
#define WRITE  (1u << 1)
#define EXEC   (1u << 2)
#define MODE_SHIFT 3
#define MODE_MASK  (0x1fu << MODE_SHIFT)

u32 flags = READ | (5u << MODE_SHIFT);
if (flags & WRITE) { /* ... */ }
u32 mode = (flags & MODE_MASK) >> MODE_SHIFT;
```

Kernel helpers in `include/linux/bitfield.h`:

```c
#define FIELD_PREP(mask, val)  ...
#define FIELD_GET(mask, reg)   ...
```

---

## 3. Endianness and byte order

```c
uint32_t x = 0x11223344;
unsigned char *b = (unsigned char *)&x;
/* little-endian: b[0]=0x44, b[1]=0x33, b[2]=0x22, b[3]=0x11 */
/* big-endian:    b[0]=0x11, ...                                 */
```

Kernel types: `__le32`, `__be32` (sparse annotations), conversion helpers `cpu_to_le32()`, `be32_to_cpu()`.

Network protocols are big-endian:

```c
#include <arpa/inet.h>
uint32_t n = htonl(host);
uint16_t p = htons(port);
```

---

## 4. Packed structs

```c
struct __attribute__((packed)) header {
    uint8_t  version;
    uint32_t length;     /* offset 1, unaligned! */
    uint16_t checksum;
};
```

- `packed` removes padding but causes **unaligned accesses**.
- On x86 unaligned is slow; on strict-alignment architectures it traps.
- Prefer explicit serialisation:

```c
static inline uint32_t get_be32(const uint8_t *p)
{
    return ((uint32_t)p[0] << 24) | ((uint32_t)p[1] << 16) |
           ((uint32_t)p[2] << 8)  |  (uint32_t)p[3];
}
```

Kernel has `get_unaligned()` / `put_unaligned()` in `include/asm-generic/unaligned.h`.

---

## 5. Layout control in the kernel

| Attribute | Effect |
|---|---|
| `__packed` | no padding |
| `__aligned(n)` | minimum alignment |
| `____cacheline_aligned` | align to cache line (64) |
| `__randomize_layout` | randomise field order (security) |
| `__no_randomize_layout` | opt out |
| `__counted_by(n)` | bounds annotation for `-fsanitize=bounds` |

`struct file` and `struct task_struct` use `__randomize_layout` to make exploitation harder (structure layout randomisation, part of the kernel's self-protection). You saw `__randomize_layout` on `struct file` in `include/linux/fs.h:1257`.

---

## 6. The `container_of` idiom

```c
#define container_of(ptr, type, member) \
    ((type *)((char *)(ptr) - offsetof(type, member)))
```

Given a pointer to a member, recover the object. Requires the member to be at a known offset and the object to actually contain it.

```c
struct timer_list {
    /* ... */
    struct hlist_node entry;
    /* ... */
};

struct hlist_node *n = ...;
struct timer_list *t = container_of(n, struct timer_list, entry);
```

This is the backbone of intrusive data structures ([[Data-Structures]]).

---

## 7. Endianness in the kernel: a real example

`include/uapi/linux/ip.h`:

```c
struct iphdr {
#if defined(__LITTLE_ENDIAN_BITFIELD)
    __u8 ihl:4, version:4;
#elif defined(__BIG_ENDIAN_BITFIELD)
    __u8 version:4, ihl:4;
#else
#error "Please fix <asm/byteorder.h>"
#endif
    __u8 tos;
    __be16 tot_len;
    __be16 id;
    __be16 frag_off;
    __u8 ttl;
    __u8 protocol;
    __be16 check;
    __be32 saddr;
    __be32 daddr;
};
```

Even the kernel uses bitfields here — but it explicitly handles both bit orders with the preprocessor. Learn from this: bitfields are fine when you control the ABI on both ends.

---

## 8. Exercises

1. Write a tagged union for `int`, `double`, `char *`; print the active member.
2. Pack four 2-bit values into one byte with shifts; extract each.
3. Implement `FIELD_GET`/`FIELD_PREP` macros.
4. Use `memcpy` to reinterpret a `float` as `uint32_t`; print the sign, exponent, mantissa.
5. Explain why `struct { char a; int b; } __attribute__((packed))` can crash on ARM.
6. Inspect `struct iphdr` with `pahole` on a compiled object.

---

Next: [[06-Functions-the-Stack-and-Calling-Conventions]] · Back: [[C-MOC]]
