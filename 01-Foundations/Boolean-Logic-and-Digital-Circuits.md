---
title: Boolean Logic and Digital Circuits
tags: [cs, foundations, hardware]
status: evergreen
---

# ⚡ Boolean Logic and Digital Circuits

> [!abstract] The one idea
> All computation reduces to **logic gates** built from transistors, and gates reduce to **truth tables**. A CPU is a very large, very fast Boolean circuit with state.

---

## 1. Boolean algebra

Variables range over $\{0,1\}$.

| Operation | Symbol | C | Identity |
|---|---|---|---|
| NOT | $\lnot a$ | `!a` | |
| AND | $a \land b$ | `a & b` | $a \land 1 = a$ |
| OR | $a \lor b$ | `a \| b` | $a \lor 0 = a$ |
| XOR | $a \oplus b$ | `a ^ b` | $a \oplus a = 0$ |
| NAND | $\lnot(a\land b)$ | `~(a & b)` | functionally complete |
| NOR | $\lnot(a\lor b)$ | `~(a \| b)` | functionally complete |

### Useful laws

- **De Morgan:** $\lnot(a \land b) = \lnot a \lor \lnot b$, and $\lnot(a \lor b) = \lnot a \land \lnot b$
- **Distributive:** $a \land (b \lor c) = (a\land b)\lor(a\land c)$
- **Absorption:** $a \lor (a\land b) = a$
- **XOR as parity:** $a \oplus b \oplus c$ is 1 when an odd number of inputs are 1

> [!example] Bit tricks come from Boolean algebra
> `x & (x-1)` clears the lowest set bit because subtracting 1 flips the trailing zeros and the lowest 1. `x ^ y` swaps two values without a temporary. Kernel code is full of these.

---

## 2. From transistors to gates

A MOSFET is a voltage-controlled switch.

```
        Vdd
         │
      ┌──┴──┐
in ───┤     │
      └──┬──┘
         │
        out
```

- **NMOS** conducts when gate = 1.
- **PMOS** conducts when gate = 0.

**CMOS inverter:** PMOS to Vdd, NMOS to ground, gates tied together. Input 1 → NMOS on, output 0. Input 0 → PMOS on, output 1. Crucially, in steady state **one transistor is off**, so static power is near zero; power is consumed when switching (dynamic power $P \propto CV^2f$). This is why clock frequency and voltage scaling matter so much.

NAND = inverter + two series NMOS / parallel PMOS. **NAND is functionally complete**: you can build NOT, AND, OR, and therefore any circuit from NAND alone.

---

## 3. Combinational logic

Output depends only on current inputs.

| Circuit | Function |
|---|---|
| Half adder | `sum = a ^ b`, `carry = a & b` |
| Full adder | adds `a + b + cin`, produces `sum`, `cout` |
| Ripple-carry adder | chains full adders (slow, O(n) carry) |
| Carry-lookahead adder | computes carries in parallel, O(log n) |
| Multiplexer | selects one of n inputs |
| Decoder | n inputs → 2ⁿ one-hot outputs |
| Comparator | equality / magnitude |

A 64-bit ALU is essentially: adder, shifter, logic unit, comparator, all selected by an opcode multiplexer.

### Full adder truth table

| a | b | cin | sum | cout |
|---|---|---|---|---|
| 0 | 0 | 0 | 0 | 0 |
| 0 | 0 | 1 | 1 | 0 |
| 0 | 1 | 0 | 1 | 0 |
| 0 | 1 | 1 | 0 | 1 |
| 1 | 0 | 0 | 1 | 0 |
| 1 | 0 | 1 | 0 | 1 |
| 1 | 1 | 0 | 0 | 1 |
| 1 | 1 | 1 | 1 | 1 |

$$sum = a \oplus b \oplus c_{in}, \quad c_{out} = (a\land b) \lor (c_{in}\land(a\oplus b))$$

---

## 4. Sequential logic and state

Combinational logic has no memory. **Latches and flip-flops** add state.

- **SR latch:** two cross-coupled NOR gates. Has a forbidden input combination.
- **D flip-flop:** captures `D` on a clock edge. This is the atom of registers.
- **Register:** N flip-flops sharing a clock.
- **Counter:** register + incrementer.
- **Finite state machine (FSM):** state register + next-state logic + output logic.

> [!important] The clock
> Synchronous design makes timing analyzable: every path must settle within one clock period. **Setup time** is how long data must be stable before the edge; **hold time** after. Violations cause metastability. Modern CPUs use multiple clock domains and asynchronous FIFOs at boundaries.

---

## 5. From gates to a CPU

```mermaid
flowchart LR
    PC[Program Counter] --> IM[Instruction Memory]
    IM --> DEC[Decode]
    DEC --> RF[Register File]
    RF --> ALU
    ALU --> RF
    RF --> DM[Data Memory]
    DM --> RF
    DEC --> CU[Control Unit]
    CU --> ALU
    CU --> DM
```

The **fetch–decode–execute** cycle:

1. Fetch instruction at `PC`.
2. Decode opcode and operands.
3. Read registers, compute in ALU, access memory.
4. Write back result, update `PC`.

Pipelining overlaps these stages. Hazards (data, control, structural) are handled by forwarding, stalls, and branch prediction. Out-of-order execution and speculation push performance further — and create the need for memory-ordering rules you'll meet in [[05-Atomics-and-Memory-Model]] and [[11-Locking-RCU-and-Atomics]].

---

## 6. Where this shows up in software

| Hardware idea | Software consequence |
|---|---|
| Gate delay | Clock speed limits; why `volatile` and barriers exist |
| Flip-flop / register | Context switch saves registers |
| Adder | Integer overflow flags (`CF`, `OF`) |
| Multiplexer | Branchless code, `cmov` |
| Decoder | Instruction decoding, page-table walk |
| FSM | Device drivers, protocol state machines |
| Clock domains | Memory barriers, `smp_mb()` |

---

## 7. Exercises

1. Build XOR from four NAND gates. Draw the circuit.
2. Simplify $f = \bar a b + a \bar b + ab$ using Boolean algebra.
3. How many NAND gates for a 1-bit full adder?
4. Why does a D flip-flop need a clock edge rather than a level?
5. Explain metastability in one sentence.

**Hints:** (2) $a + b$. (3) Nine is a common answer. (5) A flip-flop sampling a changing input can enter an undefined intermediate state.

---

Next: [[From-Transistor-to-Process]] · Back: [[Foundations-MOC]]
