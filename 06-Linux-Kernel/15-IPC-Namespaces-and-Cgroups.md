---
title: IPC, Namespaces and Cgroups
tags: [kernel, ipc, namespaces, cgroups, containers]
status: evergreen
---

# 📦 IPC, Namespaces and Cgroups

> [!abstract] The one idea
> Namespaces **isolate what a process can see**; cgroups **limit what it can use**. Together with capabilities and seccomp, they are the foundation of containers.

---

## 1. IPC in the kernel

| Mechanism | Kernel file | Object |
|---|---|---|
| Pipes | `fs/pipe.c` | `pipe_inode_info` |
| SysV IPC | `ipc/` | `msg_queue`, `sem_array`, `shmid_kernel` |
| POSIX MQ | `ipc/mqueue.c` | `mqueue_inode_info` |
| Shared memory | `mm/shmem.c`, `ipc/shm.c` | tmpfs file |
| futex | `kernel/futex/` | hash bucket |
| UNIX sockets | `net/unix/` | `sock` |
| eventfd | `fs/eventfd.c` | `eventfd_ctx` |
| signalfd | `fs/signalfd.c` | `signalfd_ctx` |
| timerfd | `fs/timerfd.c` | `timerfd_ctx` |
| io_uring | `io_uring/` | `io_ring_ctx` |

See [[06-IPC-and-Synchronization]] for the theory.

---

## 2. Namespaces

| Namespace | Flag | Isolates |
|---|---|---|
| Mount | `CLONE_NEWNS` | mount table |
| UTS | `CLONE_NEWUTS` | hostname, domain |
| IPC | `CLONE_NEWIPC` | SysV IPC, POSIX MQ |
| PID | `CLONE_NEWPID` | process IDs |
| Network | `CLONE_NEWNET` | interfaces, routes, ports |
| User | `CLONE_NEWUSER` | UIDs/GIDs, capabilities |
| Cgroup | `CLONE_NEWCGROUP` | cgroup view |
| Time | `CLONE_NEWTIME` | clock offsets |

Created by `clone`/`unshare`; visible at `/proc/<pid>/ns/`.

```bash
unshare --pid --fork --mount-proc bash
ls -l /proc/self/ns/
nsenter -t <pid> -n ip addr
```

`struct nsproxy` in `task_struct` groups them; `copy_namespaces()` creates/shares at clone.

---

## 3. User namespaces

The key to unprivileged containers:

```bash
unshare -Ur bash
# inside: uid 0, but mapped to your real uid outside
cat /proc/self/uid_map
```

`/proc/<pid>/uid_map` maps inside→outside. A process with `CAP_SYS_ADMIN` **in its user namespace** can create other namespaces without global privilege.

> [!warning] Kernel attack surface
> User namespaces exposed many privilege-escalation bugs. Some distros restrict them (`kernel.unprivileged_userns_clone=0`).

---

## 4. PID namespace and init

- PID 1 inside a PID namespace is special: it reaps orphans and its death kills the namespace.
- The kernel's `struct pid` has per-namespace numbers (`pid_nr_ns`).
- `nsenter`, `setns` join namespaces.

```bash
unshare --pid --fork --mount-proc sh
ps -ef     # sees only this namespace
```

---

## 5. Mount namespace and pivot_root

- Each process has a mount namespace.
- `pivot_root` / `chroot` change the root.
- Container runtimes mount a new rootfs and `pivot_root` into it.
- `MS_SHARED`, `MS_PRIVATE`, `MS_SLAVE` propagate mounts.

```bash
unshare --mount bash
mount -t tmpfs tmpfs /mnt
```

---

## 6. Network namespace

```bash
ip netns add red
ip link add veth0 type veth peer name veth1
ip link set veth1 netns red
ip netns exec red ip addr add 10.0.0.1/24 dev veth1
```

Each netns has its own interfaces, routes, iptables, sockets. `veth`, `bridge`, `macvlan`, `wireguard` are common.

---

## 7. Cgroups v2

A hierarchy of controllers:

| Controller | Limits |
|---|---|
| `cpu` | weight, max |
| `memory` | max, high, swap |
| `io` | bandwidth, weight |
| `pids` | process count |
| `cpuset` | CPU/memory placement |
| `rdma`, `hugetlb`, `misc` | specific resources |

```bash
mkdir /sys/fs/cgroup/demo
echo 100M > /sys/fs/cgroup/demo/memory.max
echo $$ > /sys/fs/cgroup/demo/cgroup.procs
cat /sys/fs/cgroup/demo/memory.current
```

v2 uses a **single unified hierarchy** with `cgroup.controllers`, `cgroup.subtree_control`.

---

## 8. A container, demystified

A container is:

```
namespaces (isolation)
+ cgroups (limits)
+ capabilities (reduced)
+ seccomp (syscall filter)
+ LSM (SELinux/AppArmor)
+ rootfs (overlay/pivot_root)
+ a process
```

No hypervisor. The kernel is shared, so the kernel is the security boundary.

```bash
# inspect a container process
cat /proc/<pid>/cgroup
ls -l /proc/<pid>/ns/
cat /proc/<pid>/status | grep -E 'Cap|Seccomp'
```

---

## 9. Checkpoint/restore (CRIU)

CRIU dumps a process tree (memory, fds, namespaces) and restores it. Requires kernel support and is used for live migration and fast startup.

```bash
criu dump -t <pid> -D /tmp/criu
criu restore -D /tmp/criu
```

---

## 10. Exercises

1. Create a user + PID namespace and run `bash`.
2. Inspect `/proc/self/ns/*` and compare with the host.
3. Create a cgroup v2 and limit memory; trigger OOM.
4. Build a veth pair between two netns and ping.
5. Write a Go/C program that unshares namespaces.
6. Explain why `chroot` alone is not isolation.

---

Next: [[16-Security-Subsystems]] · Back: [[Kernel-MOC]]
