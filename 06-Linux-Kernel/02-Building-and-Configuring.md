---
title: Building and Configuring
tags: [kernel, build, kconfig, kbuild]
status: evergreen
---

# 🔨 Building and Configuring

> [!abstract] The one idea
> The kernel is configured by **Kconfig** and built by **Kbuild**. You choose a `.config`, run `make`, and get `vmlinux`, modules, and a bootable image.

---

## 1. Dependencies (Fedora/Debian)

```bash
# Fedora
sudo dnf install gcc make flex bison bc elfutils-libelf-devel \
    openssl-devel dwarves perl-devel ncurses-devel \
    qemu-system-x86 git

# Debian/Ubuntu
sudo apt install build-essential flex bison bc libelf-dev \
    libssl-dev dwarves libncurses-dev qemu-system-x86 git
```

Rust support additionally needs a recent `rustc`, `bindgen`, and `rust-src` (see `Documentation/rust/quick-start.rst`).

---

## 2. Get the source

```bash
curl -LO https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.3.8.tar.xz
tar -xf linux-7.3.8.tar.xz
cd linux-7.3.8
head -5 Makefile   # VERSION 7, PATCHLEVEL 3, SUBLEVEL 8
```

Or git:

```bash
git clone --depth=1 https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git
```

---

## 3. Configure

```bash
make defconfig          # architecture default
make menuconfig         # ncurses UI
make xconfig            # Qt
make nconfig            # alternative UI
make olddefconfig       # keep old, default new symbols
make localmodconfig     # only modules currently loaded
```

Output: `.config` (not in git). Inspect:

```bash
grep -E 'CONFIG_(SMP|PREEMPT|DEBUG_INFO|KASAN|BPF|RUST)=' .config
```

### Kconfig language

```kconfig
config FOO
    tristate "Foo support"
    depends on BAR
    select BAZ
    help
      Enable support for Foo.
```

`tristate`: `y` (built-in), `m` (module), `n` (off). `depends on` gates visibility; `select` forces another symbol (use sparingly).

---

## 4. Build

```bash
make -j$(nproc)
```

Targets:

| Target | Output |
|---|---|
| `vmlinux` | uncompressed ELF |
| `bzImage` | compressed boot image (x86) |
| `modules` | loadable `.ko` |
| `modules_install` | install to `/lib/modules/...` |
| `dtbs` | device trees (ARM) |
| `headers_install` | uapi headers |
| `cscope`/`tags` | navigation |
| `htmldocs` | documentation |
| `clean`/`mrproper` | cleanup |

Expected time: 5–30 min on 12 cores depending on config.

> [!tip] Speed up rebuilds
> Use `ccache` (`make CC="ccache gcc"`), keep a stable `.config`, and don't `make mrproper` unnecessarily.

---

## 5. Install and boot

```bash
sudo make modules_install
sudo make install             # runs arch/x86/boot/install.sh
sudo grub2-mkconfig -o /boot/grub2/grub.cfg   # Fedora
sudo dracut --force           # rebuild initramfs
```

Or boot in QEMU (safer):

```bash
qemu-system-x86_64 \
  -kernel arch/x86/boot/bzImage \
  -append "console=ttyS0 root=/dev/sda rw" \
  -drive file=rootfs.img,format=raw \
  -nographic -m 2G -smp 2
```

### Minimal initramfs

```bash
mkdir -p initramfs/{bin,dev,proc,sys}
cp /bin/busybox initramfs/bin/
ln -s busybox initramfs/bin/sh
cat > initramfs/init <<'EOF'
#!/bin/sh
mount -t proc none /proc
mount -t sysfs none /sys
exec /bin/sh
EOF
chmod +x initramfs/init
cd initramfs && find . | cpio -o -H newc | gzip > ../initrd.gz
```

Append `rdinit=/init`.

---

## 6. Out-of-tree modules

```bash
make -C /lib/modules/$(uname -r)/build M=$PWD modules
sudo insmod hello.ko
dmesg | tail
sudo rmmod hello
```

`Makefile`:

```make
obj-m += hello.o
```

See [[12-Kernel-Modules]].

---

## 7. Build artifacts

| File | Meaning |
|---|---|
| `vmlinux` | ELF with symbols |
| `System.map` | symbol → address |
| `Module.symvers` | exported symbol CRCs |
| `.config` | configuration |
| `include/generated/` | generated headers |
| `arch/x86/boot/bzImage` | bootable |
| `*.ko` | modules |

```bash
file vmlinux
readelf -h vmlinux
nm vmlinux | grep ' T start_kernel'
```

---

## 8. Debug builds

```bash
# KASAN + debug info, no optimisation for readable traces
scripts/config -e DEBUG_KERNEL -e DEBUG_INFO -e KASAN -e KASAN_INLINE
make olddefconfig
make -j$(nproc)
```

| Option | Effect |
|---|---|
| `CONFIG_DEBUG_INFO` | DWARF |
| `CONFIG_DEBUG_INFO_DWARF5` | DWARF5 |
| `CONFIG_GDB_SCRIPTS` | `vmlinux-gdb.py` |
| `CONFIG_KASAN` | memory error detector |
| `CONFIG_KCSAN` | data race detector |
| `CONFIG_UBSAN` | UB detector |
| `CONFIG_LOCKDEP` | lock correctness |
| `CONFIG_DEBUG_ATOMIC_SLEEP` | sleeping in atomic |
| `CONFIG_PREEMPT` | low latency |
| `CONFIG_FRAME_POINTER` | reliable stacks |
| `CONFIG_DEBUG_INFO_BTF` | BTF for BPF |

> [!warning] Debug kernels are slow
> KASAN/KCSAN can slow boot and execution by 2–10×. Use a separate build directory or config.

---

## 9. Common build errors

| Error | Fix |
|---|---|
| `flex: not found` | install flex/bison |
| `openssl/ssl.h: No such file` | install libssl-dev / openssl-devel |
| `pahole not found` | install dwarves |
| `No rule to make target 'debian/certs/...'` | disable `CONFIG_SYSTEM_TRUSTED_KEYS` or set empty |
| `BTF: .tmp_vmlinux.btf` | install pahole, or `CONFIG_DEBUG_INFO_BTF=n` |
| out of disk | clean, use `O=` build dir |

### Out-of-tree build

```bash
make O=../build-x86 defconfig
make O=../build-x86 -j$(nproc)
```

---

## 10. Exercises

1. Build a minimal x86_64 kernel and boot it in QEMU with a busybox initramfs.
2. Enable KASAN and confirm it is active (`dmesg | grep KASAN`).
3. Write a Kconfig symbol and see it in `menuconfig`.
4. Build `drivers/char/` as modules only.
5. Compare `vmlinux` size with `-O2` vs `-Og`.
6. Use `scripts/diffconfig` to diff two configs.

---

Next: [[03-Boot-Sequence]] · Back: [[Kernel-MOC]]
