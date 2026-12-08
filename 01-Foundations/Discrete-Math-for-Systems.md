---
title: Discrete Math for Systems
tags: [cs, foundations, math]
status: evergreen
---

# ∑ Discrete Math for Systems

> [!abstract] Why a kernel programmer needs this
> Page tables are trees. Scheduling is ordering. Hashing is modular arithmetic. Cryptography is number theory. Concurrency proofs are partial orders. You don't need a math degree — you need fluency.

---

## 1. Sets and functions

- **Set:** unordered collection, $A = \{1,2,3\}$.
- **Subset:** $A \subseteq B$.
- **Cartesian product:** $A \times B = \{(a,b)\}$.
- **Function:** $f: A \to B$, each input maps to exactly one output.
- **Injective** (one-to-one), **surjective** (onto), **bijective** (both).
- **Cardinality:** $|A|$; power set has $2^{|A|}$ elements.

Kernel: the set of runnable tasks, the set of free pages, the mapping from virtual page → physical frame (page table), the mapping from fd → `struct file`.

---

## 2. Relations

A relation $R \subseteq A \times A$.

| Property | Definition | Example |
|---|---|---|
| Reflexive | $aRa$ | $\le$ |
| Symmetric | $aRb \Rightarrow bRa$ | $=$ |
| Antisymmetric | $aRb \land bRa \Rightarrow a=b$ | $\le$ |
| Transitive | $aRb \land bRc \Rightarrow aRc$ | $<$ |

- **Partial order:** reflexive, antisymmetric, transitive (e.g. happens-before).
- **Total order:** partial order where every pair is comparable (e.g. scheduler deadlines with tie-break).
- **Equivalence relation:** reflexive, symmetric, transitive (e.g. same UID, same namespace).

> [!important] Happens-before
> In concurrency, $a \to b$ is a partial order. If two events are not ordered, they are **concurrent** and may race. This is the formal basis of the C/C++ memory model ([[05-Atomics-and-Memory-Model]]) and RCU.

---

## 3. Graphs

$G = (V,E)$. Trees are connected acyclic graphs.

| Concept | Meaning | Kernel example |
|---|---|---|
| Degree | edges incident to a vertex | device topology |
| Path | sequence of edges | packet route |
| Cycle | path returning to start | dependency deadlock |
| DAG | directed acyclic graph | build deps, lock ordering |
| Spanning tree | tree over all vertices | network topology |
| Bipartite | 2-colourable | CPU↔task assignment |

**Topological sort** orders a DAG so every edge points forward — used for build systems, and conceptually for lock acquisition order (to avoid deadlock, acquire in a global order; see [[07-Deadlock-and-Concurrency]]).

---

## 4. Modular arithmetic

$$a \equiv b \pmod n \iff n \mid (a-b)$$

- Addition/multiplication are closed mod $n$.
- Division requires an inverse: $a^{-1}$ exists iff $\gcd(a,n)=1$.
- **Fermat:** $a^{p-1} \equiv 1 \pmod p$ for prime $p \nmid a$.
- **Euler:** $a^{\varphi(n)} \equiv 1$ for coprime $a,n$.

Applications:

- **Hashing:** `hash % nbuckets`; power-of-two buckets → `hash & (nbuckets-1)`.
- **CRC:** polynomial arithmetic over GF(2).
- **Cryptography:** RSA uses $\varphi(n)$; ECC uses finite fields.
- **Page tables:** indices are bitfields of the virtual address — extraction, not division.

> [!example] x86-64 4-level page table
> Bits 47:39 → PGD index, 38:30 → PUD, 29:21 → PMD, 20:12 → PTE, 11:0 → offset. Each level has 512 entries × 8 bytes = 4 KiB. See [[05-Virtual-Memory-and-MMU]].

---

## 5. Combinatorics

- **Product rule:** $|A \times B| = |A||B|$.
- **Sum rule:** disjoint sets add.
- **Permutations:** $P(n,k) = n!/(n-k)!$.
- **Combinations:** $\binom{n}{k} = n!/(k!(n-k)!)$.
- **Pigeonhole:** $n+1$ items in $n$ boxes → a box has ≥2. Used to prove hash collisions, birthday bounds, and why you can't have a perfect hash for arbitrary keys.
- **Inclusion–exclusion:** $|A\cup B| = |A|+|B|-|A\cap B|$.

---

## 6. Probability

- **Independence:** $P(A\cap B)=P(A)P(B)$.
- **Conditional:** $P(A\mid B)=P(A\cap B)/P(B)$.
- **Bayes:** $P(A\mid B) = P(B\mid A)P(A)/P(B)$.
- **Expectation:** $E[X]=\sum x P(x)$; **linearity** always holds.
- **Variance:** $E[X^2]-E[X]^2$.

### Birthday bound

With $n$ buckets, collisions become likely around $\sqrt{n}$ items. That's why hash tables resize and why 32-bit hash seeds are marginal for huge tables.

### Load and queues

Little's law: $L = \lambda W$ (items in system = arrival rate × time in system). Applies to run queues, I/O queues, and network buffers. If arrival rate exceeds service rate, the queue grows without bound — the mathematical root of congestion collapse.

---

## 7. Information theory (the 20% you need)

- **Entropy:** $H(X) = -\sum p_i \log_2 p_i$ bits.
- **Why it matters:** compression (zram, zswap), error correction (ECC), hash quality, side channels.
- **Kolmogorov complexity:** shortest program producing a string — theoretical limit of compression.

---

## 8. Proof techniques

| Technique | Shape | Kernel use |
|---|---|---|
| Direct proof | assume P, derive Q | correctness of an allocator |
| Contrapositive | $\lnot Q \Rightarrow \lnot P$ | lock invariant proofs |
| Contradiction | assume $\lnot Q$, derive false | impossibility results |
| Induction | base + step | loop invariants, tree height |
| Strong induction | assume all smaller cases | recursive algorithms |
| Pigeonhole | counting | collisions, deadlock |
| Invariant | property preserved by every step | `refcount`, RCU grace periods |

> [!example] Loop invariant
> For a binary search, the invariant is "the target, if present, lies in `[lo, hi]`". Every branch preserves it; when `lo > hi`, absence is proven.

---

## 9. Applications map

| Math | Kernel area |
|---|---|
| Modular arithmetic | hashing, page indices, timers |
| Partial orders | memory model, RCU, lock ordering |
| Graph algorithms | topology, RCU grace periods, device tree |
| Probability | load balancing, sampling profilers, randomisation |
| Number theory | crypto (`crypto/`), checksums |
| Information theory | compression (`mm/zswap.c`), error correction |
| Combinatorics | allocator sizing, hash sizing, bitmap dimensions |

---

## 10. Exercises

1. Prove that a red-black tree of $n$ nodes has height $\le 2\log_2(n+1)$.
2. Show that $a \cdot b \bmod n$ can be computed without overflow using repeated doubling.
3. Use the pigeonhole principle to show two processes must share a PID if there are $2^{22}$ PIDs and $2^{23}$ processes (on a 32-bit PID space).
4. How many page-table entries are touched for a 4 KiB page on a 4-level x86-64 table?
5. Prove that a total order on locks prevents deadlock.

**Hint (5):** if every thread acquires in the same order, a cycle in the wait-for graph would imply an edge going "backwards" in the order — contradiction.

---

Back: [[Foundations-MOC]] · Next: [[C-MOC]]
