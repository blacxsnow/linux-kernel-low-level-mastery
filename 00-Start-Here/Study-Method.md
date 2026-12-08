---
title: Study Method
tags: [meta, learning]
status: evergreen
---

# 🧠 Study Method

This vault is not a textbook to read passively. It is a **training program**. Use the loop below for every note.

---

## The loop: Read → Predict → Verify → Build → Teach

```
        ┌────────────────────────────────────────────┐
        │  1. READ the concept note (10–20 min)      │
        │  2. PREDICT what the source/CPU will do    │
        │  3. VERIFY with the source tour / lab      │
        │  4. BUILD a tiny thing that uses it        │
        │  5. TEACH it in your own note              │
        └────────────────────────────────────────────┘
```

### 1. Read
Read once for shape, once for detail. Don't highlight — *rewrite* the idea in your own words in a `[[Daily-Study-Note]]`.

### 2. Predict
Before opening the source, write down what you expect:
> "I think `read()` will resolve the fd → `struct file` → `f_op->read_iter` → filesystem."

Getting predictions wrong is where learning happens. Keep them; compare later.

### 3. Verify
Open the real file and line referenced in the source tour. Run the lab. Use:

```bash
rg -n "vfs_read" fs/read_write.c
sed -n '556,640p' fs/read_write.c
```

### 4. Build
Every module has a lab or a "build this" prompt. Type it yourself. Break it deliberately. Read the compiler error. Read the crash.

### 5. Teach
Create a `Concept-Note` titled *"X explained to a junior"*. If you can't, you don't know it yet.

---

## Spaced repetition

- **Day 0:** study.
- **Day 1:** re-derive the key diagram from memory.
- **Day 3:** redo the lab's hardest step.
- **Day 7:** explain it aloud (or to a rubber duck).
- **Day 21:** write a one-page summary linking to related notes.

Add `#review/day1`, `#review/day7`, `#review/day21` tags and filter them in search.

---

## Reading kernel source: the protocol

> [!important] Trace one request
> A subsystem is not a list of files; it is a **path a request takes**. Always trace one concrete input.

1. **Find the entry point.** A syscall (`SYSCALL_DEFINE*`), an interrupt handler, an ioctl, a net hook.
2. **Find the central object.** `task_struct`, `mm_struct`, `struct file`, `sk_buff`, `bio`.
3. **Follow the calls.** Use `rg` and your editor's "go to definition". Keep a stack of functions on paper.
4. **Note the locks.** Which lock protects which field? `spinlock`, `mutex`, `rcu_read_lock`, refcount.
5. **Note the boundaries.** Where does it sleep? Where does it copy to/from user? Where does it schedule?
6. **Draw it.** One diagram per trace beats ten pages of prose.

### A source-trace template

```text
ENTRY:  sys_read (fs/read_write.c)
  → ksys_read
    → vfs_read
      → file->f_op->read_iter        [filesystem-specific]
        → ext4_file_read_iter
          → generic_file_read_iter
            → filemap_read
              → page cache lookup → readahead → disk I/O
LOCKS: inode->i_rwsem (shared), folio lock
SLEEPS: yes, in page-cache miss
USER COPY: copy_to_user at the end
```

Use [[Source-Reading-Note]] for this.

---

## Deliberate practice

| Skill | Drill |
|---|---|
| Pointers | Draw memory for every pointer expression you write |
| Assembly | Compile with `-S -O0`, annotate every instruction |
| Debugging | Reproduce a bug from a stack trace alone |
| Reading | Summarise a 500-line file in 10 lines |
| Performance | `perf stat` before/after every optimisation |
| Kernel | Write a module that does one thing, then read the matching core code |

---

## The Feynman test

Explain the concept at three levels:

1. **Child:** "The kernel is a traffic cop for programs."
2. **Peer:** "The scheduler picks the next `task_struct` from the per-CPU `rq`."
3. **Expert:** "EEVDF picks the entity with minimum virtual deadline; `__schedule` does the context switch via `context_switch` and `switch_to`."

If level 2 or 3 is fuzzy, go back to the source.

---

## Note hygiene

- One idea per note. Split when a note exceeds ~2,000 words.
- Link aggressively; orphan notes are lost notes.
- Mark uncertainty: `> [!question]` does X hold under PREEMPT_RT?
- Date your claims: kernel behaviour changes between versions.
- Keep `status: seed` until you've done the lab.

---

## Weekly review checklist

- [ ] Re-read the week's MOC and fix broken links
- [ ] Re-run one lab from memory
- [ ] Update [[Progress-Tracker]]
- [ ] Add 3 glossary terms
- [ ] Trace one new function in the kernel source
- [ ] Write one "explain it" note

Next: [[Progress-Tracker]]
