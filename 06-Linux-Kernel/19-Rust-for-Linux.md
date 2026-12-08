---
title: Rust for Linux
tags: [kernel, rust, safety]
status: evergreen
---

# 🦀 Rust for Linux

> [!abstract] The one idea
> Rust brings **compile-time memory safety** to the kernel without a garbage collector. Linux 7.3.8 ships a `rust/kernel/` crate, 496 `.rs` files, and real drivers (notably the `nova` GPU driver).

---

## 1. Status in 7.3.8

| Fact | Value |
|---|---|
| `.rs` files | 496 |
| Lines of Rust | ~191,815 |
| Core crate | `rust/kernel/` |
| Build | `CONFIG_RUST=y`, `make rustavailable` |
| Drivers | `drivers/gpu/nova-core/`, `drivers/net/phy/*.rs`, `drivers/pwm/pwm_th1520.rs` |
| Docs | `Documentation/rust/` |

Rust support landed in 6.1 (2022) and has been growing steadily. It is **not** a replacement for C; it is an additional language for new code, especially drivers.

---

## 2. Why Rust

| Problem in C | Rust answer |
|---|---|
| Use-after-free | ownership + lifetimes |
| Double free | move semantics, `Drop` |
| Data races | `Send`/`Sync`, `Mutex<T>` |
| Buffer overflow | bounds checks (or explicit `unsafe`) |
| Null deref | `Option<T>` |
| Error handling | `Result<T, E>` |
| Type confusion | strong types, no implicit casts |

The kernel still needs `unsafe` for MMIO, raw pointers, and FFI, but the **safe surface** is much larger than C's.

---

## 3. `no_std` and the kernel crate

```rust
#![no_std]

// rust/kernel/lib.rs
//! The `kernel` crate: APIs wrapped for Rust code.
```

The `kernel` crate provides safe abstractions over C facilities:

| Module | Wraps |
|---|---|
| `sync` | `Arc`, `Mutex`, `SpinLock`, `RwLock`, `CondVar` |
| `alloc` | `KVec`, `KBox`, `KVec` |
| `device` | `Device`, `DeviceId` |
| `driver` | `Driver`, `Adapter` |
| `fs` | filesystem abstractions |
| `net` | networking |
| `block` | block devices |
| `drm` | DRM |
| `pci` | PCI |
| `platform` | platform devices |
| `of` | device tree |
| `irq` | IRQ requests |
| `workqueue` | deferred work |
| `task` | current task |
| `time` | clocks |
| `error` | `Result`, `Error` |
| `prelude` | common imports |

---

## 4. A minimal Rust module

```rust
// SPDX-License-Identifier: GPL-2.0
use kernel::prelude::*;

module! {
    type: Hello,
    name: "hello_rust",
    author: "You",
    description: "Minimal Rust module",
    license: "GPL",
}

struct Hello;

impl kernel::Module for Hello {
    fn init(_module: &'static ThisModule) -> Result<Self> {
        pr_info!("hello from Rust\n");
        Ok(Hello)
    }
}

impl Drop for Hello {
    fn drop(&mut self) {
        pr_info!("goodbye from Rust\n");
    }
}
```

`module!` generates the C entry points; `Drop` is the destructor (RAII for kernel resources).

---

## 5. Ownership in the kernel

```rust
let dev = Arc::new(MyDevice::new()?, GFP_KERNEL)?;
let clone = dev.clone();          // refcounted
// drop(clone) decrements; last drop frees
```

- `Arc<T>` — atomic refcounted (like `kref`).
- `Mutex<T>` — sleeps, guards data.
- `SpinLock<T>` — no sleep, IRQ-safe variants.
- Lifetimes tie borrowed data to its owner, preventing use-after-free at compile time.

> [!note] `unsafe` is not banned
> MMIO, DMA, and FFI require `unsafe`. The goal is to **minimise and encapsulate** it behind safe APIs.

---

## 6. Abstractions and drivers

A platform driver:

```rust
struct MyDriver;

impl platform::Driver for MyDriver {
    type IdInfo = ();
    const OF_ID_TABLE: Option<of::IdTable<Self::IdInfo>> = Some(&OF_TABLE);

    fn probe(pdev: &platform::Device<Core>, _id: Option<&Self::IdInfo>)
        -> Result<Pin<KBox<Self>>>
    {
        dev_info!(pdev.as_ref(), "probed\n");
        Ok(KBox::new(MyDriver, GFP_KERNEL)?.into())
    }
}
```

The `nova` driver (`drivers/gpu/nova-core/`) is the flagship: a Rust NVIDIA GPU driver, built on the `drm` abstractions. It is experimental but real.

---

## 7. Build requirements

```bash
rustc --version          # recent stable
bindgen --version
make rustavailable
make LLVM=1 rustdoc
```

| Config | Purpose |
|---|---|
| `CONFIG_RUST` | enable Rust |
| `CONFIG_RUST_IS_AVAILABLE` | toolchain check |
| `CONFIG_RUSTC_VERSION` | minimum version |
| `CONFIG_RUST_OVERFLOW_CHECKS` | overflow behaviour |

The kernel pins a minimum `rustc` and uses unstable features gated by `CONFIG_RUSTC_HAS_*` (see `rust/kernel/lib.rs`).

---

## 8. Rust vs C in the kernel

| Aspect | C | Rust |
|---|---|---|
| Memory safety | manual | compiler-enforced (safe subset) |
| Runtime | none | `no_std`, panic handler |
| ABI | C | `extern "C"`, `#[repr(C)]` |
| Build | gcc/clang | rustc + bindgen + clang |
| Tooling | mature | maturing |
| Driver APIs | complete | growing |
| Community | huge | growing |

Rust does **not** replace C overnight. It is used for new drivers and subsystems where safety pays off.

---

## 9. Contributing Rust code

- Read `Documentation/rust/`.
- Use the `kernel` crate; don't bypass it.
- Keep `unsafe` blocks small and documented (`// SAFETY:`).
- Add `#[repr(C)]` at FFI boundaries.
- Run `make rustfmt`, `make clippy`.
- Follow the Rust for Linux mailing list and `rust-for-linux` GitHub.

---

## 10. Exercises

1. Build a kernel with `CONFIG_RUST=y` and load the sample module.
2. Read `rust/kernel/sync/arc.rs` and compare with `kref`.
3. Write a Rust misc device.
4. Explain how `Drop` maps to kernel cleanup.
5. Inspect `drivers/gpu/nova-core/` and list its modules.
6. Compare a C and Rust driver for the same simple device.

---

Next: [[20-Kernel-Coding-Style-and-Patch-Process]] · Back: [[Kernel-MOC]]
