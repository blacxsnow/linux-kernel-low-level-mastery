# 🐧 Linux Kernel & Low-Level Mastery

[![License: CC BY-SA 4.0](https://img.shields.io/badge/License-CC%20BY--SA%204.0-lightgrey.svg)](https://creativecommons.org/licenses/by-sa/4.0/)
[![Kernel: Linux 7.3.8](https://img.shields.io/badge/Kernel-Linux%207.3.8-blue.svg)](https://www.kernel.org/)
[![Obsidian vault](https://img.shields.io/badge/Obsidian-vault-7C3AED.svg)](https://obsidian.md/)
[![PRs welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](CONTRIBUTING.md)

A source-grounded course that takes you from **computer-science foundations → C → C++ → computer architecture → operating-system theory → the Linux kernel → low-level tooling**, with hands-on labs and line-level walkthroughs of **real Linux 7.3.8 source code**.

It is packaged as an **Obsidian vault**: every concept is a note, every note links to prerequisites and next steps, and the graph view becomes your mental model of the machine.

---

## Why this exists

Most kernel material is either a high-level overview or a 1,000-page reference. This vault is a **guided path**:

- theory first, then the exact source file and line;
- one concrete request traced per subsystem;
- a lab after each track so the knowledge becomes skill;
- everything cross-linked so you can jump to what you need.

It is designed to be studied, not just read.

---

## At a glance

| Fact | Value |
|---|---|
| Kernel analysed | **Linux 7.3.8** (stable) |
| Released | 2026-12-06 |
| Codename | *Baby Opossum Posse* |
| Mainline at the time | 7.4-rc6 |
| Course notes | **117** across 11 tracks |
| Words | **80,000+** |
| Diagrams | 25 Mermaid diagrams |
| Labs | 11 |
| Source tours | 8 deep dives + methodology + metrics + source map |
| Format | Markdown + Obsidian (wikilinks, callouts, Canvas) |
| License | CC BY-SA 4.0 (prose) · MIT (original code) · GPL-2.0-only (kernel excerpts) |

---

## Quick start

1. Install [Obsidian](https://obsidian.md/).
2. **Open folder as vault** → select this directory.
3. Start at [`00-Start-Here/Home.md`](00-Start-Here/Home.md).
4. Or open [`Vault-Map.canvas`](Vault-Map.canvas) for the visual map.
5. Follow [`00-Start-Here/Learning-Path.md`](00-Start-Here/Learning-Path.md) — a 12-week sprint or a 24-week deep dive.

> **No Obsidian?** Every note is plain Markdown. Start with `00-Start-Here/Home.md` in any editor.

---

## Structure

| Folder | Contents |
|---|---|
| [`00-Start-Here/`](00-Start-Here/) | Home, setup, learning path, study method, progress tracker |
| [`01-Foundations/`](01-Foundations/) | number systems, logic, algorithms, data structures, discrete math |
| [`02-C/`](02-C/) | C from zero to systems: pointers, UB, allocators, POSIX, concurrency |
| [`03-CPP/`](03-CPP/) | RAII, move semantics, templates, `constexpr`, atomics, freestanding C++ |
| [`04-Architecture/`](04-Architecture/) | CPU internals, x86-64, calling conventions, caches, MMU, interrupts |
| [`05-OS-Theory/`](05-OS-Theory/) | processes, scheduling, virtual memory, filesystems, IPC, deadlock, security |
| [`06-Linux-Kernel/`](06-Linux-Kernel/) | 20 subsystem deep-dives: boot, syscalls, sched, mm, VFS, net, drivers, eBPF, Rust |
| [`07-Low-Level-Tooling/`](07-Low-Level-Tooling/) | toolchain, ELF, GDB, objdump, perf, sanitizers, QEMU |
| [`08-Labs/`](08-Labs/) | 11 labs: malloc, raw syscalls, shell, races, mmap, module, ftrace, eBPF |
| [`09-Source-Analysis/`](09-Source-Analysis/) | verified Linux 7.3.8 file:line tours and a source map |
| [`10-Reference/`](10-Reference/) | glossary, syscall table, kernel structs, cheat sheets, interview questions |
| [`99-Templates/`](99-Templates/) | concept, source-reading, lab-report, and daily-study templates |

---

## Learning path

| Phase | Focus | Deliverable |
|---|---|---|
| 0 | Setup | Linux VM + kernel source + toolchain |
| 1 | Foundations | number systems, complexity, data structures |
| 2 | C | allocator, POSIX shell, thread-safe queue |
| 3 | C++ | RAII, move, atomics |
| 4 | Architecture | annotated disassembly, page-table walk |
| 5 | OS theory | scheduler simulation, VM calculations |
| 6 | Linux kernel | module, ftrace, eBPF, source trace |
| 7 | Tooling & mastery | perf profile, QEMU debugging, capstone |

Full week-by-week plan: [`00-Start-Here/Learning-Path.md`](00-Start-Here/Learning-Path.md).

---

## Source analysis

All line numbers refer to the **Linux 7.3.8** tarball:

```text
SHA-256  92e118f37ec9971bb20f91144cc5907fac4af7899f60109681ce2462e0e22eec
Size     ~1.8 GB extracted · 96,006 files
C        37,384 files · 26,779,289 lines
Headers  27,171 files · 10,964,181 lines
Rust     496 files · 191,815 lines
Arches   21
```

Reproduce the metrics:

```bash
cd ~/src/linux-7.3.8
./09-Source-Analysis/reproduce-metrics.sh   # from this repo
```

See [`09-Source-Analysis/01-Kernel-Version-and-Metrics.md`](09-Source-Analysis/01-Kernel-Version-and-Metrics.md).

---

## License

This repository uses three licenses:

| Material | License |
|---|---|
| Course prose, diagrams, notes | **CC BY-SA 4.0** |
| Original code samples, labs, scripts | **MIT** |
| Linux kernel source excerpts | **GPL-2.0-only** |

See [`LICENSE.md`](LICENSE.md) for the full statement and [`LICENSES/`](LICENSES/) for the legal texts.

**Linux** is a registered trademark of Linus Torvalds. This is an independent educational project, not affiliated with or endorsed by the Linux Foundation or the kernel community.

---

## Credits

- **Linus Torvalds** and the **Linux kernel contributors** for the source analysed here.
- The kernel documentation, LWN, Bootlin Elixir, Kernel Newbies, Rust for Linux, and eBPF communities.
- The authors of the books and tools referenced throughout the notes.

Full attribution: [`CREDITS.md`](CREDITS.md).

---

## Contributing

Corrections and well-scoped improvements are welcome. Please read [`CONTRIBUTING.md`](CONTRIBUTING.md) and [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md) first. Security or private-data reports: see [`SECURITY.md`](SECURITY.md). In short:

- keep source references pinned to Linux 7.3.8 unless you update them;
- no personal data or absolute home paths;
- no copied third-party text;
- keep kernel excerpts short, attributed, and GPL-2.0-only.

---

## Disclaimer

Kernel code is dangerous. Loading a buggy module can crash, corrupt, or lock up a machine. Run kernel labs in a **VM or disposable machine**, never on a system you care about. The notes are provided for education, without warranty; see the licenses.

---

## Status

**v1.0.0** — 2026-12-08. See [`CHANGELOG.md`](CHANGELOG.md).

If this helped you, a star is appreciated. If you find an error, an issue is even better.
