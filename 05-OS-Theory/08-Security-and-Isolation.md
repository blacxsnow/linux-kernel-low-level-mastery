---
title: Security and Isolation
tags: [os, security, isolation]
status: evergreen
---

# 🛡️ Security and Isolation

> [!abstract] The one idea
> Security is **containment**: limit what code can do, even when it is malicious or buggy. The OS uses privilege levels, page tables, credentials, namespaces, and mandatory policies to enforce boundaries.

---

## 1. Protection vs security

| Term | Meaning |
|---|---|
| **Protection** | mechanisms that prevent accidental interference (MMU, rings) |
| **Security** | protection against deliberate attack (auth, capabilities, MAC) |

Protection is a precondition for security, not a substitute.

---

## 2. Hardware foundations

| Mechanism | Enforces |
|---|---|
| Privilege rings | kernel vs user |
| Page tables (U/S, R/W, NX) | memory isolation, W^X |
| SMEP/SMAP | kernel can't execute/access user pages |
| KPTI | separate page tables on syscall |
| CET / shadow stack | control-flow integrity |
| TPM / secure boot | boot integrity |
| IOMMU | DMA isolation |

---

## 3. Access control models

### DAC (Discretionary Access Control)
Owner decides. Unix permissions:

```
-rwxr-xr--  1 alice dev  4096 file
```

`rwx` for user/group/other. ACLs extend this (`setfacl`).

### MAC (Mandatory Access Control)
Policy decides, even the owner can't override.

| System | Model |
|---|---|
| SELinux | type enforcement, roles, MLS |
| AppArmor | path-based profiles |
| Smack | labels |
| TOMOYO | path-based |

Linux uses **LSM** (Linux Security Modules) hooks in the kernel (`security/`), with SELinux/AppArmor as implementations.

### Capabilities
Split root's power into ~40 capabilities:

```bash
capsh --print
getcap /usr/bin/ping
setcap cap_net_raw+ep /usr/bin/ping
```

`CAP_NET_ADMIN`, `CAP_SYS_ADMIN`, `CAP_DAC_OVERRIDE`, etc. A process can have permitted/effective/inheritable/ambient sets. Preferred over setuid root.

---

## 4. Isolation primitives

| Primitive | Isolates | Since |
|---|---|---|
| chroot | filesystem root | ancient |
| namespaces | PID, mount, net, IPC, UTS, user, cgroup, time | 2.6+ |
| cgroups | CPU, memory, I/O, devices | 2.6.24+ |
| seccomp | syscall filter | 3.5+ (BPF 3.17) |
| user namespaces | UID mapping | 3.8+ |
| Landlock | filesystem access | 5.13+ |
| mount namespaces | filesystem view | 2.4.19+ |

A **container** = namespaces + cgroups + often seccomp + LSMs. It is not a security boundary by itself; the kernel is shared.

---

## 5. seccomp

```c
struct sock_filter filter[] = {
    BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, nr)),
    BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_write, 0, 1),
    BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW),
    BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ERRNO | EPERM),
};
struct sock_fprog prog = { .len = 4, .filter = filter };
prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0);
prctl(PR_SET_SECCOMP, SECCOMP_MODE_FILTER, &prog);
```

Modern containers use `SECCOMP_RET_USER_NOTIF` to let a supervisor decide.

---

## 6. Memory-safety mitigations

| Mitigation | Purpose |
|---|---|
| ASLR | randomise addresses |
| KASLR | randomise kernel base |
| stack canaries | detect overflow |
| `-D_FORTIFY_SOURCE` | bounds checks |
| RELRO | read-only GOT |
| PIE | position-independent code |
| NX / W^X | no executable data |
| CET / shadow stack | ROP/JOP defence |
| CFI | indirect call validation |
| `init_on_alloc/free` | zero memory |
| `CONFIG_RANDOMIZE_KSTACK_OFFSET` | stack layout randomisation |
| `__randomize_layout` | struct field randomisation |
| `CONFIG_SLAB_FREELIST_HARDENED` | allocator hardening |
| `CONFIG_PAGE_TABLE_ISOLATION` | KPTI |

---

## 7. Kernel attack surface

The kernel is the **largest attack surface** in the system because it parses untrusted input:

- Syscalls (hundreds, complex)
- Filesystem images (mount untrusted)
- Network protocols
- Device drivers (DMA, firmware)
- ioctl interfaces of devices
- eBPF programs (verifier)
- Netlink messages
- USB/Thunderbolt devices

> [!important] Never trust user input
> Every `copy_from_user` must validate length, range, and semantics. `__user` pointers must never be dereferenced directly. Use `access_ok()`, `copy_from_user()`, and `array_size()`.

---

## 8. Threat models

| Attacker | Goal | Defences |
|---|---|---|
| Local unprivileged user | escalate to root | capabilities, LSM, seccomp, namespaces |
| Malicious container | escape | user ns, seccomp, LSM, cgroups |
| Network attacker | RCE | firewall, TLS, protocol hardening |
| Malicious device | DMA attack | IOMMU, Thunderbolt security |
| Supply chain | backdoor | secure boot, signed modules, reproducible builds |
| Side channel | leak secrets | constant-time crypto, mitigations |

---

## 9. Secure design principles

1. **Least privilege** — grant the minimum.
2. **Defence in depth** — multiple layers.
3. **Fail safe** — deny by default.
4. **Complete mediation** — check every access.
5. **Economy of mechanism** — small, simple, auditable.
6. **Open design** — no security by obscurity.
7. **Separation of privilege** — multiple conditions to grant.
8. **Least common mechanism** — avoid shared state.
9. **Psychological acceptability** — usable security.
10. **Zero trust** — verify, don't assume.

---

## 10. Exercises

1. Inspect `/proc/self/status` for `CapEff`, `Seccomp`, `NoNewPrivs`.
2. Write a seccomp filter that allows only `read`, `write`, `exit`.
3. Create a user namespace with `unshare -Ur`.
4. Compare DAC vs MAC with a small SELinux policy.
5. Explain why `chroot` is not a security boundary.
6. Read `security/seccomp.c` and trace a filtered syscall.

---

Back: [[OS-Theory-MOC]] · Next: [[Kernel-MOC]]
