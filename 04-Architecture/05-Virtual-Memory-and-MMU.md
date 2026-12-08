---
title: Virtual Memory and the MMU
tags: [arch, mmu, virtual-memory, paging]
status: evergreen
prerequisites: [05-Memory-Management-Theory]
---

# 🗺️ Virtual Memory and the MMU

> [!abstract] The one idea
> Every load/store uses a **virtual address** that the MMU translates to a physical address via **page tables**. The OS controls the mapping, so it can isolate processes, share memory, and demand-page.

---

## 1. Why virtual memory

| Benefit | Explanation |
|---|---|
| Isolation | process A cannot address process B's memory |
| Contiguity | virtual layout need not match physical |
| Overcommit | map more than RAM; page in on demand |
| Sharing | COW after `fork`, shared libraries |
| Protection | R/W/X per page |
| Relocation | PIE/ASLR, no fixed physical addresses |

---

## 2. x86-64 address translation

Virtual addresses are 48-bit (4-level) or 57-bit (5-level). Canonicity: bits 63:48 must replicate bit 47.

```
47        39 38       30 29       21 20       12 11        0
┌───────────┬───────────┬───────────┬───────────┬───────────┐
│  PGD idx  │  PUD idx  │  PMD idx  │  PTE idx  │  offset   │
│   9 bits  │   9 bits  │   9 bits  │   9 bits  │  12 bits  │
└───────────┴───────────┴───────────┴───────────┴───────────┘
```

Each table has 512 entries × 8 bytes = 4 KiB. A 4-level walk touches up to 4 pages (plus the data page).

```
CR3 ──► PGD ──► PUD ──► PMD ──► PTE ──► physical page
```

`struct page` represents each physical page (`include/linux/mm_types.h:80`); page-table pages are also `struct page`s. See [[05-Memory-Management-Source-Tour]].

---

## 3. PTE bits (x86-64)

| Bit | Name | Meaning |
|---|---|---|
| 0 | P | present |
| 1 | R/W | writable |
| 2 | U/S | user-accessible |
| 3 | PWT | write-through |
| 4 | PCD | cache disable |
| 5 | A | accessed |
| 6 | D | dirty |
| 7 | PS/PAT | page size / memory type |
| 8 | G | global (no TLB flush) |
| 11 | — | restart |
| 51 | NX | no-execute |
| 62 | PROT | protection key |
| 63 | XD | no-execute |

Kernel constants: `_PAGE_PRESENT`, `_PAGE_RW`, `_PAGE_USER`, `_PAGE_NX`, `_PAGE_DIRTY`, `_PAGE_ACCESSED` in `arch/x86/include/asm/pgtable_types.h`.

---

## 4. TLB

The **Translation Lookaside Buffer** caches recent translations.

- L1 dTLB / iTLB: ~64 entries
- L2 STLB: ~1,500–2,000 entries
- A miss → page walk (hardware or software-managed, depending on arch)
- Context switch → may flush (PCID avoids full flushes)
- `invlpg` invalidates one page; `mov cr3` flushes (or switches PCID)

`/proc/interrupts` has TLB shootdown IPIs; `perf stat -e dTLB-load-misses`.

---

## 5. Page faults

A page fault (#PF, vector 14) occurs when:
- PTE not present (demand paging)
- write to read-only page (COW)
- permission violation (segfault)
- reserved bit / non-canonical address

```c
/* kernel path */
exc_page_fault() → handle_mm_fault() → handle_pte_fault()
                                      → do_anonymous_page()
                                      → do_fault() (file-backed)
                                      → do_wp_page() (COW)
```

`handle_mm_fault()` is at `mm/memory.c:6906`. The fault handler may sleep, allocate, read from disk, or send `SIGSEGV`.

### COW

After `fork()`, parent and child share pages read-only. The first write faults; the kernel copies the page and remaps it writable. This is why `fork` is cheap until writes occur.

---

## 6. Address space layout

```
0x0000000000000000  NULL page (unmapped)
0x0000000000400000  .text (non-PIE)
...
0x00007ffffffff000  stack top
0xffff800000000000  kernel space starts (canonical hole)
0xffffffffffffffff
```

Inspect:

```bash
cat /proc/self/maps
cat /proc/self/smaps      # detailed, with Rss/Pss
```

Kernel 7.3 uses the **maple tree** (`mm->mm_mt`) for VMAs, not the old linked list/rbtree. See [[05-Memory-Management-Source-Tour]] and [[07-Memory-Management]].

---

## 7. Huge pages

| Page size | Levels | Cover |
|---|---|---|
| 4 KiB | 4 | base |
| 2 MiB | 3 (PMD) | 512× |
| 1 GiB | 2 (PUD) | 512×512 |

Benefits: fewer TLB entries, less page-walk overhead, less kernel bookkeeping. Costs: internal fragmentation, allocation difficulty.

`madvise(MADV_HUGEPAGE)`, `mmap(MAP_HUGETLB)`, `/sys/kernel/mm/transparent_hugepage/`.

---

## 8. Kernel/user separation

| Mechanism | Purpose |
|---|---|
| U/S bit | user cannot access kernel pages |
| KPTI | separate page tables on syscall entry (Meltdown mitigation) |
| SMEP | kernel cannot execute user pages |
| SMAP | kernel cannot access user pages without `stac`/`clac` |
| NX | no-execute data |
| ASLR | randomise layout |
| KASLR | randomise kernel base |

> [!warning] `copy_from_user` is not optional
> With SMAP, direct dereference of a `__user` pointer faults. Always use `copy_from_user()`/`copy_to_user()`, which bracket the access with `stac`/`clac` and check the range.

---

## 9. 5-level paging

With `CONFIG_X86_5LEVEL`, virtual addresses are 57-bit; user space can address up to 128 PiB. The kernel detects LA57 at boot and uses a 5th level (P4D) when enabled. `pgtable-5level_types.h`.

---

## 10. Exercises

1. Parse `/proc/self/maps` and print the permissions of each region.
2. Write a program that segfaults; catch it with `sigaction` and inspect `si_addr`.
3. Force COW: `fork`, write to a variable, measure `Rss` before/after.
4. Measure page-fault cost with `perf stat -e page-faults`.
5. Explain the 4-level walk for address `0x00007f1234567890`.
6. Read `handle_mm_fault()` and list the cases it handles.

---

Next: [[06-Interrupts-Exceptions-and-Traps]] · Back: [[Architecture-MOC]]
