---
title: Lab 07 — Mmap and Page Faults
tags: [lab, mmap, page-fault, virtual-memory]
status: evergreen
difficulty: intermediate
time: 90 min
---

# 🧪 Lab 07 — Mmap and Page Faults

> [!abstract] Goal
> Watch virtual memory come alive: anonymous mappings, file-backed mappings, demand paging, COW, and protection faults.

**Theory:** [[05-Virtual-Memory-and-MMU]], [[07-Memory-Management]]

---

## Step 1 — Anonymous mapping

```c
#include <sys/mman.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

int main(void) {
    size_t len = 1 << 20;   /* 1 MiB */
    char *p = mmap(NULL, len, PROT_READ|PROT_WRITE,
                   MAP_PRIVATE|MAP_ANONYMOUS, -1, 0);
    printf("mapped at %p\n", p);

    getchar();              /* inspect /proc/<pid>/maps + smaps */
    p[0] = 'A';             /* first fault */
    p[4096] = 'B';          /* second page */
    getchar();
    munmap(p, len);
}
```

Run, then in another shell:

```bash
cat /proc/<pid>/maps | grep -A1 -B1 <addr>
cat /proc/<pid>/smaps | grep -A20 <addr>
```

**Question 1:** How much RSS is used before and after the writes?

## Step 2 — Count faults

```bash
perf stat -e page-faults,minor-faults,major-faults ./a.out
```

Write a loop touching every page of a 256 MiB mapping and count faults.

**Question 2:** How many minor faults for 256 MiB / 4 KiB?

## Step 3 — File-backed mapping

```bash
dd if=/dev/urandom of=data.bin bs=1M count=16
```

```c
int fd = open("data.bin", O_RDWR);
char *p = mmap(NULL, 16<<20, PROT_READ|PROT_WRITE, MAP_SHARED, fd, 0);
p[0] ^= 0xff;
msync(p, 4096, MS_SYNC);
```

**Question 3:** What is the difference between `MAP_SHARED` and `MAP_PRIVATE` on write?

## Step 4 — COW

```c
int x = 42;
pid_t pid = fork();
if (pid == 0) { x = 99; printf("child %d\n", x); _exit(0); }
wait(NULL);
printf("parent %d\n", x);
```

Measure RSS before/after in `/proc/<pid>/smaps` (`Shared_Clean`, `Private_Dirty`).

**Question 4:** When is the page actually copied?

## Step 5 — Protection

```c
char *p = mmap(NULL, 4096, PROT_READ, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0);
p[0] = 1;                  /* SIGSEGV */
mprotect(p, 4096, PROT_READ|PROT_WRITE);
p[0] = 1;                  /* ok */
```

Catch the fault:

```c
static void h(int sig, siginfo_t *si, void *ctx) {
    printf("fault at %p\n", si->si_addr);
    mprotect(page_align(si->si_addr), 4096, PROT_READ|PROT_WRITE);
}
```

**Question 5:** Why does the handler need `SA_SIGINFO`?

## Step 6 — Page-table walk

Print the 4 indices of a virtual address (see [[Architecture-Labs]] Lab 5). Verify with `/proc/<pid>/pagemap` (root).

**Question 6:** Which level changes when you map 2 MiB?

## Step 7 — Huge pages

```c
madvise(p, len, MADV_HUGEPAGE);
```

Compare `AnonHugePages` in `/proc/<pid>/smaps` and TLB misses with `perf stat -e dTLB-load-misses`.

---

## Deliverable

Maps/smaps excerpts, fault counts, and answers.

## Stretch

- Implement `mmap`-based file copy and compare with `read`/`write`.
- Trigger OOM with a huge mapping and `madvise(MADV_DONTNEED)`.
- Use `userfaultfd` to handle faults in user space.

---

Next: [[Lab-08-Kernel-Module-Hello]]
