---
title: How to Use This Vault
tags: [meta, guide]
status: evergreen
---

# 🛠️ How to Use This Vault

## 1. Open it in Obsidian

1. Install [Obsidian](https://obsidian.md).
2. **Open folder as vault** → choose `Linux-Kernel-Vault/`.
3. Trust the author (it contains only Markdown + JSON config).
4. Open [[Home]] and press `Ctrl/Cmd + G` to see the graph.

The vault ships with a working `.obsidian/` config: graph colour groups per track, templates folder, daily notes, and line numbers enabled.

---

## 2. Conventions

| Convention | Meaning |
|---|---|
| `[[Home]]` | A concept you can jump to; hover for preview |
| `#tag` | Cross-cutting topic (`#mm`, `#sched`, `#lab`) |
| `> [!note]` | Context or nuance |
| `> [!warning]` | Footgun / undefined behaviour / kernel trap |
| `> [!tip]` | Shortcut or pro technique |
| `> [!example]` | Worked example |
| `🧪` | Lab or exercise |
| `🔬` | Source-code deep dive |
| Frontmatter `status` | `seed` → `growing` → `evergreen` |

> [!warning] Kernel code is dangerous
> Loading a buggy module can crash, corrupt, or lock up a machine. Do kernel labs in a **VM** (QEMU/VirtualBox) or a disposable machine. Never on a machine you care about.

---

## 3. The three kinds of notes

1. **Concept notes** — theory, diagrams, definitions. Start at a MOC.
2. **Source tours** (`09-Source-Analysis/`) — real files, real line numbers, real snippets from Linux 7.3.8.
3. **Labs** (`08-Labs/`) — you type code, run it, and record results.

A good study session is: *read one concept → read the matching source tour → do the lab.*

---

## 4. Templates

Use `Ctrl/Cmd + P → Insert template` (core Templates plugin). Available in `99-Templates/`:

- [[Concept-Note]] — for theory
- [[Source-Reading-Note]] — for tracing code
- [[Lab-Report]] — for experiments
- [[Daily-Study-Note]] — for daily logs

Set the template folder in **Settings → Templates** to `99-Templates`.

---

## 5. Tags used across the vault

`#cs` `#c` `#cpp` `#arch` `#os` `#kernel` `#sched` `#mm` `#vfs` `#net` `#driver` `#locking` `#security` `#bpf` `#rust` `#tooling` `#lab` `#source`

Search examples:

```text
tag:#mm path:06-Linux-Kernel
tag:#lab -path:99-Templates
"struct task_struct"          # full-text search
```

---

## 6. Fetch the source

The analysis in this vault was done against **Linux 7.3.8**. Reproduce it:

```bash
mkdir -p ~/src && cd ~/src
curl -LO https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.3.8.tar.xz
tar -xf linux-7.3.8.tar.xz
cd linux-7.3.8

# confirm the version
head -5 Makefile

# run the same metrics as 09-Source-Analysis/01
find . -name '*.c' | wc -l
find . -name '*.h' | wc -l
find . -name '*.rs' | wc -l
```

Check the current latest release at <https://www.kernel.org/releases.json>.

> [!tip] Keep source and vault separate
> Don't copy the 1.8 GB tree into the vault. Keep it in `~/src/linux-7.3.8` and use `grep -rn` / `rg` from there while you read notes.

---

## 7. Recommended Obsidian plugins (optional)

| Plugin | Why |
|---|---|
| Dataview | Query labs by `status`, build dashboards |
| Excalidraw | Draw page tables, schedulers, packet paths |
| Mermaid Tools | Richer diagrams (Mermaid works natively too) |
| Spaced Repetition | Turn glossary entries into flashcards |
| Advanced Tables | Edit the big tables comfortably |

None are required — the vault is fully usable with core plugins only.

---

## 8. Keyboard workflow

| Action | Shortcut |
|---|---|
| Quick switcher | `Ctrl/Cmd + O` |
| Graph | `Ctrl/Cmd + G` |
| Command palette | `Ctrl/Cmd + P` |
| Follow link | `Ctrl/Cmd + Click` |
| Back | `Ctrl/Cmd + Alt + ←` |

Next: [[Learning-Path]] → [[Study-Method]] → [[Progress-Tracker]]
