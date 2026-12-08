---
title: Architecture Labs
tags: [arch, labs]
status: evergreen
---

# 🧪 Architecture Labs

> [!warning] Run these on a Linux VM or disposable machine
> Some labs inspect kernel interfaces and performance counters; none should modify the system. Install `linux-tools-$(uname -r)`, `gdb`, `binutils`, `valgrind`.

---

## Lab 1 — Measure the memory hierarchy

```bash
cat > memlat.c <<'EOF'
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

static double now(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return ts.tv_sec + ts.tv_nsec * 1e-9;
}

int main(void) {
    for (size_t size = 1 << 12; size <= 1 << 28; size <<= 1) {
        char *p = malloc(size);
        for (size_t i = 0; i < size; i += 64) p[i] = 1;
        volatile char sink = 0;
        double t0 = now();
        for (int r = 0; r < 100; r++)
            for (size_t i = 0; i < size; i += 64) sink += p[i];
        double t1 = now();
        printf("%8zu KB  %8.1f ns/line\n", size >> 10,
               (t1 - t0) * 1e9 / (100.0 * (size / 64)));
        free(p);
    }
}
EOF
gcc -O2 memlat.c -o memlat && ./memlat
```

**Expect:** a step at L1 (~1 ns), L2 (~4 ns), L3 (~15 ns), then DRAM (~80–100 ns).

---

## Lab 2 — Branch prediction

```bash
cat > branch.c <<'EOF'
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
int cmp(const void *a, const void *b) { return *(int*)a - *(int*)b; }
int main(void) {
    const int N = 1 << 20;
    int *a = malloc(N * sizeof *a);
    for (int i = 0; i < N; i++) a[i] = rand() % 256;
    long sum = 0;
    clock_t t0 = clock();
    for (int r = 0; r < 100; r++)
        for (int i = 0; i < N; i++) if (a[i] >= 128) sum += a[i];
    clock_t t1 = clock();
    qsort(a, N, sizeof *a, cmp);
    clock_t t2 = clock();
    for (int r = 0; r < 100; r++)
        for (int i = 0; i < N; i++) if (a[i] >= 128) sum += a[i];
    clock_t t3 = clock();
    printf("random: %.1f ms   sorted: %.1f ms   sum=%ld\n",
           (t1-t0)*1000.0/CLOCKS_PER_SEC, (t3-t2)*1000.0/CLOCKS_PER_SEC, sum);
    free(a);
}
EOF
gcc -O2 branch.c -o branch && ./branch
```

**Question:** why is sorted faster? (Branch predictor learns the pattern.)

---

## Lab 3 — False sharing

```bash
cat > false.c <<'EOF'
#include <pthread.h>
#include <stdio.h>
#include <time.h>
struct { volatile long a, b; } s;
void *f(void *p) { for (long i = 0; i < 100000000; i++) (void)(*(volatile long*)p += 1); return 0; }
int main(void) {
    pthread_t t1, t2;
    clock_t t0 = clock();
    pthread_create(&t1, 0, f, (void*)&s.a);
    pthread_create(&t2, 0, f, (void*)&s.b);
    pthread_join(t1, 0); pthread_join(t2, 0);
    printf("%.0f ms\n", (clock()-t0)*1000.0/CLOCKS_PER_SEC);
}
EOF
gcc -O2 false.c -o false -pthread && ./false
```

Now add `_Alignas(64)` between `a` and `b` and re-run. Compare.

---

## Lab 4 — Disassemble and annotate

```bash
cat > calls.c <<'EOF'
struct big { long a, b, c; };
long add8(long a, long b, long c, long d, long e, long f, long g, long h) {
    return a+b+c+d+e+f+g+h;
}
struct big make(long x) { return (struct big){x, x+1, x+2}; }
EOF
gcc -O0 -S -fno-omit-frame-pointer calls.c -o calls.s
cat calls.s
objdump -d -M intel calls.o
```

**Tasks:** identify registers for each argument; find stack arguments 7–8; find the hidden return pointer for `make`.

---

## Lab 5 — Page-table walk

```bash
cat > pte.c <<'EOF'
#include <stdio.h>
#include <stdint.h>
#include <unistd.h>
int main(void) {
    volatile char x = 1;
    uintptr_t va = (uintptr_t)&x;
    printf("va = 0x%lx\n", va);
    for (int level = 4; level >= 1; level--) {
        int shift = 12 + 9 * (level - 1);
        printf("  level %d index = %3lu\n", level,
               (va >> shift) & 0x1ff);
    }
    printf("  offset = %lu\n", va & 0xfff);
    sleep(5);   /* inspect /proc/PID/pagemap in another shell */
}
EOF
gcc -O0 pte.c -o pte && ./pte
```

**Bonus:** read `/proc/<pid>/pagemap` to find the PFN (requires root).

---

## Lab 6 — Interrupts and faults

```bash
# watch interrupts
watch -n1 'grep -E "LOC|RES|TLB" /proc/interrupts | head'

# cause a page fault and inspect
cat > fault.c <<'EOF'
#include <stdio.h>
#include <signal.h>
#include <stdlib.h>
static void h(int sig, siginfo_t *si, void *ctx) {
    printf("signal %d at address %p\n", sig, si->si_addr);
    exit(1);
}
int main(void) {
    struct sigaction sa = { .sa_sigaction = h, .sa_flags = SA_SIGINFO };
    sigaction(SIGSEGV, &sa, 0);
    *(volatile int *)0 = 1;
}
EOF
gcc -O0 fault.c -o fault && ./fault
```

---

## Lab 7 — Cache-friendly code

Implement matrix multiplication three ways:
1. Naive `i,j,k`.
2. Loop order `i,k,j` (better locality).
3. Tiled (blocked) `i,j,k` with 32×32 tiles.

Measure with `perf stat -e cache-misses,cycles,instructions`. Explain the speedups.

---

## Lab 8 — Raw syscall in assembly

```asm
.global _start
.text
_start:
    mov $1, %rax
    mov $1, %rdi
    lea msg(%rip), %rsi
    mov $6, %rdx
    syscall
    mov $60, %rax
    xor %rdi, %rdi
    syscall
.section .rodata
msg: .ascii "hello\n"
```

```bash
as -o raw.o raw.s && ld -o raw raw.o && ./raw
strace ./raw
```

---

## Lab report

Use [[Lab-Report]] and record: hypothesis, commands, measurements, explanation, what surprised you.

Back: [[Architecture-MOC]] · Next: [[OS-Theory-MOC]]
