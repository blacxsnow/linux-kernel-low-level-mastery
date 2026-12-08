---
title: Interrupts, Exceptions and Traps
tags: [arch, interrupts, exceptions, entry]
status: evergreen
---

# 🚨 Interrupts, Exceptions and Traps

> [!abstract] The one idea
> The CPU can be diverted from normal execution by **asynchronous interrupts** (devices, timers) and **synchronous exceptions** (faults, traps, aborts). The kernel's entry code saves state, dispatches a handler, and returns.

---

## 1. Terminology

| Term | Cause | Synchronous? | Return address |
|---|---|---|---|
| **Interrupt** | external device / timer / IPI | no | next instruction |
| **Fault** | instruction caused an error (page fault) | yes | faulting instruction (retry) |
| **Trap** | intentional (syscall, breakpoint) | yes | next instruction |
| **Abort** | severe (machine check) | yes | undefined |

> [!note] Syscalls are traps
> `int 0x80`, `syscall`, and `sysenter` are synchronous control transfers. The return address is after the instruction, so the syscall is not retried.

---

## 2. The IDT

The **Interrupt Descriptor Table** has 256 entries, each pointing to a handler with a code segment and privilege level.

| Vector | Name | Purpose |
|---:|---|---|
| 0 | #DE | divide error |
| 1 | #DB | debug |
| 2 | NMI | non-maskable interrupt |
| 3 | #BP | breakpoint (`int3`) |
| 4 | #OF | overflow |
| 5 | #BR | bound range |
| 6 | #UD | invalid opcode |
| 7 | #NM | device not available (FPU) |
| 8 | #DF | double fault |
| 10 | #TS | invalid TSS |
| 11 | #NP | segment not present |
| 12 | #SS | stack fault |
| 13 | #GP | general protection |
| 14 | #PF | page fault |
| 16 | #MF | x87 FP error |
| 17 | #AC | alignment check |
| 18 | #MC | machine check |
| 19 | #XM | SIMD FP error |
| 20 | #VE | virtualisation exception |
| 21 | #CP | control protection (CET) |
| 32–47 | IRQs | legacy PIC / APIC |
| 128 | `int 0x80` | legacy syscall |
| 255 | — | spurious |

Kernel: `arch/x86/kernel/idt.c`, `arch/x86/include/asm/idtentry.h`. The `DEFINE_IDTENTRY*` macros generate handlers for each vector.

---

## 3. Interrupt entry and exit

On x86-64:

1. CPU switches to the kernel stack (from TSS/IST for some vectors).
2. Pushes `SS`, `RSP`, `RFLAGS`, `CS`, `RIP` (and error code for some exceptions).
3. Jumps through the IDT.
4. Entry code saves registers into `pt_regs`.
5. Calls the C handler.
6. On return, restores registers and executes `iretq` (or `sysret` for syscalls).

```
interrupt → entry_64.S → idtentry → handler
                              ↓
                       irq_enter / irq_exit
                              ↓
                     softirq processing
```

`entry_64.S` has `DEFINE_IDTENTRY` glue; `arch/x86/entry/common.c` handles common logic; `kernel/irq/` manages descriptors and flow.

---

## 4. Top half vs bottom half

Interrupt handlers must be **fast** and must not sleep.

| Half | Runs | Can sleep? | Use |
|---|---|---|---|
| Top half | interrupt context | no | acknowledge device, queue work |
| Softirq | interrupt context (deferred) | no | network RX/TX, timers |
| Tasklet | softirq context | no | legacy deferred work |
| Workqueue | process context | yes | blocking deferred work |
| Threaded IRQ | kthread | yes | modern drivers |

```c
/* request a threaded IRQ */
ret = request_threaded_irq(irq, hard_handler, thread_fn,
                           IRQF_ONESHOT, "mydev", dev);
```

The hard handler returns `IRQ_WAKE_THREAD` to schedule `thread_fn`.

---

## 5. Softirqs

Ten static softirqs (`enum HI_SOFTIRQ ... RCU_SOFTIRQ`), run by `ksoftirqd` or on IRQ exit. Networking uses `NET_RX_SOFTIRQ`/`NET_TX_SOFTIRQ`; timers use `TIMER_SOFTIRQ`; RCU uses `RCU_SOFTIRQ`.

```c
raise_softirq(NET_RX_SOFTIRQ);
```

Softirqs run with interrupts enabled but cannot sleep. They can starve user space; `ksoftirqd` bounds this.

---

## 6. Workqueues

```c
struct work_struct work;
INIT_WORK(&work, my_work_fn);
schedule_work(&work);           /* system_wq */

/* or a dedicated queue */
struct workqueue_struct *wq = alloc_workqueue("mywq", WQ_UNBOUND, 0);
queue_work(wq, &work);
```

Runs in process context, can sleep, is schedulable. See `kernel/workqueue.c`.

---

## 7. Interrupt controllers

- **PIC** (8259) — legacy, 16 IRQs.
- **APIC** — per-CPU local APIC + I/O APIC; MSI/MSI-X for PCIe.
- **GIC** — ARM.
- **IPI** — inter-processor interrupt (TLB shootdown, reschedule, function call).

```bash
cat /proc/interrupts
```

Kernel: `arch/x86/kernel/apic/`, `kernel/irq/`, `drivers/irqchip/`.

---

## 8. NMI and machine checks

- **NMI** cannot be masked; used for profiling (`perf`), watchdog, and memory-failure handling.
- **MCE** (machine check exception) reports hardware errors; `mcelog`/`rasdaemon`.
- NMIs must not take locks that could be held by the interrupted code (NMI deadlock).

---

## 9. Preemption and interrupt disabling

```c
local_irq_disable();
/* critical section: no interrupts on this CPU */
local_irq_enable();

spin_lock_irqsave(&lock, flags);
/* ... */
spin_unlock_irqrestore(&lock, flags);
```

| Function | Disables |
|---|---|
| `local_irq_disable` | IRQs on this CPU |
| `preempt_disable` | scheduler preemption |
| `spin_lock` | preemption + spin |
| `spin_lock_irqsave` | IRQs + preemption + spin |

> [!warning] Keep IRQ-off sections tiny
> Long IRQ-disabled sections increase latency and can cause dropped packets or missed timers. Use `spin_lock_irqsave` only when the lock is also taken in hard IRQ context.

---

## 10. FRED and modern entry

Linux 7.3 supports **FRED**, which replaces the legacy interrupt/exception delivery with a unified mechanism, per-event stacks, and faster returns. See `arch/x86/entry/entry_fred.c`, `arch/x86/include/asm/fred.h`.

---

## 11. Exercises

1. Read `/proc/interrupts`; map IRQs to devices.
2. Write a module that requests an IRQ and logs it.
3. Trigger a page fault and read the oops `#PF` details.
4. Compare softirq vs workqueue latency.
5. Explain why an interrupt handler cannot `mutex_lock`.
6. Trace `exc_page_fault` in `arch/x86/mm/fault.c`.

---

Next: [[07-Assembly-to-C]] · Back: [[Architecture-MOC]]
