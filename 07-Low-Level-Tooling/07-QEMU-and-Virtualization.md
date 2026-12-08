---
title: QEMU and Virtualization
tags: [tooling, qemu, virtualization, kvm]
status: evergreen
---

# 🖥️ QEMU and Virtualization

> [!abstract] The one idea
> QEMU emulates a full machine (or uses KVM for near-native speed). It is the safest place to boot a kernel you built, attach gdb, and break things.

---

## 1. Install

```bash
sudo dnf install qemu-system-x86 qemu-img virt-manager
# or
sudo apt install qemu-system-x86 qemu-utils
```

Check KVM:

```bash
ls -l /dev/kvm
qemu-system-x86_64 -accel kvm -cpu host ...
```

Without `/dev/kvm`, QEMU falls back to TCG (slow emulation).

---

## 2. Boot a kernel with an initramfs

```bash
qemu-system-x86_64 \
  -kernel arch/x86/boot/bzImage \
  -initrd ../initrd.gz \
  -append "console=ttyS0 rdinit=/init" \
  -nographic -m 2G -smp 2
```

`-nographic` redirects the serial console to your terminal. `Ctrl-A X` quits.

---

## 3. Disk images

```bash
qemu-img create -f qcow2 disk.qcow2 20G
qemu-system-x86_64 -m 4G -smp 4 -accel kvm \
  -drive file=disk.qcow2,if=virtio \
  -cdrom install.iso -boot d
```

`qcow2` is sparse and supports snapshots:

```bash
qemu-img snapshot -c before-test disk.qcow2
qemu-img snapshot -a before-test disk.qcow2
```

---

## 4. Networking

| Mode | Use |
|---|---|
| user (SLIRP) | outbound only, easy |
| tap/bridge | full network, needs setup |
| passthrough | SR-IOV/VFIO |

```bash
# user networking with SSH forward
qemu-system-x86_64 ... -netdev user,id=n0,hostfwd=tcp::2222-:22 \
  -device virtio-net-pci,netdev=n0
ssh -p 2222 user@localhost
```

---

## 5. Debugging with gdb

```bash
qemu-system-x86_64 -kernel bzImage -append "console=ttyS0 nokaslr" \
  -nographic -s -S
```

- `-s` opens a gdb server on `:1234`.
- `-S` freezes at start.

```bash
gdb vmlinux
(gdb) target remote :1234
(gdb) b start_kernel
(gdb) c
(gdb) source vmlinux-gdb.py
(gdb) lx-symbols
```

`nokaslr` keeps addresses stable.

---

## 6. Virtio

Paravirtual devices are fast and well supported:

| Device | Flag |
|---|---|
| disk | `-drive if=virtio` |
| net | `-device virtio-net-pci` |
| console | `-device virtio-serial` |
| 9p share | `-virtfs local,path=/host,...` |
| vsock | `-device vhost-vsock-pci` |

```bash
# share a host directory
-virtfs local,path=$HOME/share,mount_tag=host0,security_model=none
# guest: mount -t 9p -o trans=virtio host0 /mnt
```

---

## 7. Snapshots and overlays

```bash
qemu-img create -f qcow2 -b base.qcow2 -F qcow2 overlay.qcow2
```

Test on the overlay; discard it when done. Perfect for kernel experiments.

---

## 8. Other virtual machines

| Tool | Use |
|---|---|
| KVM | Linux native |
| Xen | type-1 hypervisor |
| VirtualBox | desktop |
| VMware | enterprise |
| Firecracker | microVM (containers) |
| Cloud Hypervisor | modern VMM |
| User-mode Linux | kernel as a process |
| QEMU TCG | cross-arch emulation |

---

## 9. Buildroot / Yocto

For a minimal rootfs:

```bash
git clone https://git.buildroot.net/buildroot
cd buildroot
make qemu_x86_64_defconfig
make -j$(nproc)
qemu-system-x86_64 -M pc -kernel output/images/bzImage \
  -drive file=output/images/rootfs.ext2,if=virtio \
  -append "root=/dev/vda console=ttyS0" -nographic
```

Great for testing drivers on minimal systems.

---

## 10. Performance tips

1. Use KVM + `-cpu host`.
2. Use virtio for disk/net.
3. Enable multiqueue (`-device virtio-net-pci,mq=on,vectors=...`).
4. Pin vCPUs (`taskset`).
5. Use huge pages (`-mem-prealloc -mem-path /dev/hugepages`).
6. Disable unnecessary devices.

---

## 11. Exercises

1. Boot your kernel in QEMU with a busybox initramfs.
2. Attach gdb and break at `do_sys_open`.
3. Create a qcow2 overlay and snapshot.
4. Share a host directory via 9p.
5. Set up SSH port forwarding.
6. Build a Buildroot image and boot it.

---

Next: [[08-Cheat-Sheet]] · Back: [[Tooling-MOC]]
