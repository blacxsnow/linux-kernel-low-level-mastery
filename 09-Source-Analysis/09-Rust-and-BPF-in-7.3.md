---
title: Rust and BPF in 7.3
tags: [source, rust, bpf, btf]
status: evergreen
---

# 🦀 Rust and BPF in Linux 7.3.8

> [!abstract] Two modern subsystems
> Rust brings memory safety to drivers; BPF brings programmable observability and networking. Both are large, active, and worth reading.

---

## 1. Rust footprint

```bash
find . -name '*.rs' | wc -l          # 496
find . -name '*.rs' -print0 | xargs -0 cat | wc -l   # 191,815
ls rust/kernel | head
```

| Metric | Value |
|---|---:|
| `.rs` files | 496 |
| Lines | 191,815 |
| Core crate | `rust/kernel/` |
| Real drivers | `drivers/gpu/nova-core/`, `drivers/net/phy/*.rs`, `drivers/pwm/pwm_th1520.rs` |

`rust/kernel/lib.rs`:

```rust
//! The `kernel` crate.
//!
//! This crate contains the kernel APIs that have been ported or wrapped for
//! usage by Rust code in the kernel and is shared by all of them.

#![no_std]
#![feature(...)]
```

The crate is `no_std`, uses unstable features gated by `CONFIG_RUSTC_HAS_*`, and exposes modules: `sync`, `alloc`, `device`, `driver`, `fs`, `net`, `block`, `drm`, `pci`, `platform`, `of`, `irq`, `workqueue`, `task`, `time`, `error`, `prelude`.

---

## 2. Rust driver macros

| Macro | File |
|---|---|
| `module!` | `rust/macros/module.rs` (re-exported by `rust/kernel`) |
| `module_pci_driver!` | `rust/kernel/pci.rs:159` |
| `module_platform_driver!` | `rust/kernel/platform.rs:156` |
| `module_usb_driver!` | `rust/kernel/usb.rs:481` |
| `module_i2c_driver!` | `rust/kernel/i2c.rs:243` |
| `module_pwm_platform_driver!` | `rust/kernel/pwm.rs:732` |
| `module_device_table!` | `rust/kernel/device_id.rs:181` |

A driver implements the `Driver` trait and `probe()` returns `Result<Pin<KBox<Self>>>`. `Drop` is the destructor.

---

## 3. `nova-core`

`drivers/gpu/nova-core/` is the flagship Rust driver (NVIDIA GPU). Files include:

```
nova_core.rs      (77 lines, module entry)
gpu.rs
gsp.rs
vbios.rs
sbuffer.rs
vgpu.rs
regs.rs
mctp.rs
gsp/fw/.../bindings.rs
```

It uses the `drm` abstractions and is explicitly experimental. It proves Rust can express a real, complex driver.

---

## 4. Rust safety model in the kernel

| C pattern | Rust |
|---|---|
| `kref` | `Arc<T>` |
| `mutex` | `Mutex<T>` |
| `spinlock_t` | `SpinLock<T>` |
| `kmalloc` | `KBox`, `KVec` |
| `copy_from_user` | `UserSlice` |
| `file_operations` | `FileOperations` trait |
| `Drop` | destructor |
| `errno` | `Result<T, Error>` |

`unsafe` remains for MMIO, DMA, and FFI, but is encapsulated behind safe APIs.

---

## 5. BPF footprint

```bash
wc -l kernel/bpf/verifier.c     # 21,831
wc -l kernel/bpf/core.c         # 3,647
ls kernel/bpf | head
```

| File | Role |
|---|---|
| `syscall.c` | `bpf()` syscall, `bpf_prog_load` at 2940 |
| `verifier.c` | safety proof (`bpf_check` at 21,486) |
| `core.c` | interpreter / dispatcher |
| `arraymap.c`, `hashtab.c` | maps |
| `btf.c` | type information |
| `trampoline.c` | attach |
| `devmap.c`, `cpumap.c` | XDP redirect |
| `cgroup.c` | cgroup hooks |
| `lsm.c` | LSM hooks |

---

## 6. The verifier

`bpf_check()` (`kernel/bpf/verifier.c:21,486`) is the gatekeeper. It:

1. Checks the instruction stream.
2. Tracks register types and bounds.
3. Simulates all paths (state pruning).
4. Validates memory accesses.
5. Ensures loops terminate (bounded).
6. Checks helper calls and map types.
7. Produces a rewritten program for the JIT.

The verifier is one of the most complex parts of the kernel — 21K lines of proof machinery.

---

## 7. BTF and CO-RE

**BTF** describes types in `.BTF` / `/sys/kernel/btf/vmlinux`. **CO-RE** relocates field offsets at load time.

```bash
bpftool btf dump file /sys/kernel/btf/vmlinux format c | head
bpftool btf dump file /sys/kernel/btf/vmlinux format raw | grep task_struct
```

`vmlinux.h` is generated from BTF; libbpf handles relocations so a program works across kernel versions.

---

## 8. BPF program lifecycle

```mermaid
sequenceDiagram
    participant U as User
    participant K as Kernel
    U->>K: bpf(BPF_PROG_LOAD, insns, license)
    K->>K: bpf_check() verifier
    K->>K: JIT compile
    K-->>U: prog fd
    U->>K: bpf(BPF_PROG_ATTACH, target)
    K->>K: run on events
    K-->>U: ringbuf / perf events
```

---

## 9. Why these matter

| Rust | BPF |
|---|---|
| Memory safety for new drivers | Safe kernel programmability |
| Compile-time ownership | Runtime verification |
| No GC, `no_std` | JIT, near-native speed |
| Growing API surface | Huge tooling ecosystem |

Both are bets that **safety and programmability** can coexist with kernel performance.

---

## 10. Verify

```bash
# Rust
make rustavailable
ls rust/kernel/sync

# BPF
bpftool prog list
bpftool btf dump file /sys/kernel/btf/vmlinux format c | grep -A5 'struct task_struct'
sudo bpftrace -e 'tracepoint:syscalls:sys_enter_openat { @=count(); }'
```

---

## 11. What to notice

1. Rust is **real** (496 files, real drivers), not a toy.
2. The `kernel` crate is the only supported interface.
3. BPF's verifier is the safety boundary.
4. BTF/CO-RE solve the portability problem.
5. Both are **large, evolving** subsystems — read with the version in hand.

---

Next: [[10-Source-Map]] · Back: [[Source-Analysis-MOC]]
