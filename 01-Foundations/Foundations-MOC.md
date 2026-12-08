---
title: Foundations MOC
aliases: [Foundations, CS Foundations]
tags: [moc, cs]
status: evergreen
---

# 🧱 Foundations of Computer Science

> [!abstract] Why this track exists
> You cannot understand `struct page` if you don't understand bits, and you cannot understand a scheduler if you don't understand complexity. This track builds the floor the rest of the vault stands on.

## Notes

1. [[Number-Systems-and-Data-Representation]] — binary, hex, two's complement, IEEE-754, endianness
2. [[Boolean-Logic-and-Digital-Circuits]] — gates, adders, flip-flops, clocking
3. [[From-Transistor-to-Process]] — the full stack in one page
4. [[Algorithms-and-Complexity]] — Big-O, amortised analysis, the cost model that actually matters
5. [[Data-Structures]] — arrays, lists, trees, hash tables, and the kernel's intrusive variants
6. [[Discrete-Math-for-Systems]] — sets, relations, graphs, modular arithmetic, probability

## What "done" looks like

- [ ] Convert between decimal, binary, hex, and octal without a calculator
- [ ] Explain why `-1` is `0xFFFFFFFF` in 32-bit two's complement
- [ ] Decode a 32-bit IEEE-754 float by hand
- [ ] Explain the difference between `O(n)` and `O(1)` *cache behaviour*
- [ ] Implement a hash table and a red-black tree from scratch
- [ ] Read a truth table and simplify with Boolean algebra

## Why it matters for the kernel

| Concept | Where it appears in Linux 7.3.8 |
|---|---|
| Two's complement | `include/linux/bits.h`, sign extension in syscalls |
| Bit operations | `include/linux/bitops.h`, `BIT()`, `GENMASK()` |
| Endianness | `include/uapi/linux/byteorder/`, network byte order |
| Complexity | scheduler `O(log n)` pick, hash tables in dcache |
| Data structures | intrusive `list_head`, `rb_node`, `xarray`, `maple_tree` |
| Modular arithmetic | page-frame numbers, inode numbers, timekeeping |

## Next

→ [[C-MOC]] after this track, or jump to [[Architecture-MOC]] if you already know C.
