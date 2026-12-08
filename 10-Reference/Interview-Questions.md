---
title: Interview Questions
tags: [reference, interview, questions]
status: evergreen
---

# 🎤 Interview Questions

> [!abstract] 40 questions
> Grouped by level. Try to answer aloud before expanding. Answers are concise; the linked notes go deeper.

---

## C / C++

**1. What is the difference between an array and a pointer?**
An array is a contiguous object; it decays to a pointer in most expressions but `sizeof`/`&` differ. A pointer is an address variable.

**2. What is undefined behaviour? Give three examples.**
No requirements. Signed overflow, out-of-bounds access, use-after-free. See [[08-Undefined-Behavior-and-Strict-Aliasing]].

**3. Why is `i = i++ + 1` UB?**
Unsequenced modification and read of `i`.

**4. Explain strict aliasing.**
The compiler assumes pointers of different types don't alias; violating it is UB. Use `memcpy` or unions.

**5. What does `volatile` do?**
Forces real memory accesses; not a synchronization primitive.

**6. Stack vs heap?**
Stack is automatic, LIFO, fast, small; heap is manual, fragmented, larger.

**7. What is `container_of`?**
Recover a struct from a member pointer using `offsetof`.

**8. Why is struct padding?**
Alignment requirements; total size is a multiple of the strictest member.

**9. What is RAII?**
Constructor acquires, destructor releases; deterministic cleanup.

**10. Move vs copy?**
Copy duplicates; move transfers resources (rvalue reference).

## Architecture

**11. Walk a 4-level x86-64 page table.**
PGD → PUD → PMD → PTE, 9 bits each, 4 KiB tables.

**12. What is a TLB?**
Cache of virtual→physical translations.

**13. Cache line size and why it matters?**
64 bytes on x86; false sharing and locality.

**14. What is a context switch?**
Save current registers/stack, restore next; `switch_mm` + `switch_to`.

**15. Interrupt vs exception vs trap?**
Async device vs synchronous error vs intentional (syscall).

**16. What are SMEP and SMAP?**
Supervisor cannot execute/user-access user pages.

**17. What is KPTI?**
Separate page tables for user/kernel to mitigate Meltdown.

**18. Explain out-of-order execution.**
Execute ready instructions within a window, retire in order.

## OS theory

**19. Process vs thread?**
Address space vs execution context; threads share memory.

**20. Compare FCFS, SJF, RR.**
FCFS convoy; SJF optimal average wait but needs burst; RR responsive.

**21. What is thrashing?**
Excessive paging due to insufficient working set.

**22. LRU vs clock?**
Exact LRU is expensive; clock approximates with a reference bit.

**23. What is COW?**
Share pages read-only; copy on write.

**24. Four deadlock conditions?**
Mutual exclusion, hold-and-wait, no preemption, circular wait.

**25. Journaling vs COW filesystem?**
Journal logs intent; COW writes new blocks and atomically switches root.

**26. What is a zombie?**
Exited task awaiting `wait()`.

**27. What is a namespace?**
Isolation of a resource view (PID, net, mount, …).

**28. What is a cgroup?**
Resource accounting/limits (CPU, memory, I/O).

## Linux kernel

**29. What happens on a syscall?**
`syscall` → `entry_SYSCALL_64` → `do_syscall_64` → table → handler → `sysret`.

**30. How does `fork` work?**
`copy_process` clones task, mm (COW), files, signals, namespaces.

**31. What is `task_struct`?**
The process/thread descriptor (~700 fields).

**32. How does the scheduler pick a task?**
Class order (stop→dl→rt→fair→idle); fair uses EEVDF.

**33. What is EEVDF?**
Earliest eligible virtual deadline first; fairness + latency.

**34. How does a page fault work?**
`handle_mm_fault` → VMA lookup → anon/file/COW/swap → PTE install.

**35. Buddy vs slab?**
Buddy allocates pages; slab carves objects from pages.

**36. What is the page cache?**
File data cached in memory, indexed by inode+offset.

**37. VFS objects?**
superblock, inode, dentry, file.

**38. spinlock vs mutex?**
Spin busy-waits, no sleep; mutex sleeps, process context.

**39. What is RCU?**
Read-copy-update: lock-free readers, deferred freeing after grace period.

**40. What is eBPF?**
Verified bytecode attached to kernel hooks, JIT-compiled.

---

## Bonus: system design

- Design a URL shortener (hashing, collisions, storage).
- Design a log-structured filesystem.
- Design a thread pool.
- Design a rate limiter.
- Design `malloc` for 64-bit.
- Design a container runtime (namespaces, cgroups, seccomp).

---

Back: [[Reference-MOC]] · [[Home]]
