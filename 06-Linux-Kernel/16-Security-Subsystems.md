---
title: Security Subsystems
tags: [kernel, security, lsm, capabilities, seccomp]
status: evergreen
---

# 🔐 Security Subsystems

> [!abstract] The one idea
> The kernel enforces security at **every boundary**: credentials, capabilities, LSM hooks, seccomp filters, and memory protections. There is no single switch — defence is layered.

---

## 1. Credentials

```c
struct cred {
    kuid_t uid, gid, suid, sgid, euid, egid, fsuid, fsgid;
    kernel_cap_t cap_inheritable, cap_permitted, cap_effective,
                 cap_bset, cap_ambient;
    struct user_struct *user;
    struct user_namespace *user_ns;
    struct group_info *group_info;
    /* ... */
};
```

`current_cred()` returns the task's credentials. They are immutable and refcounted; changing them creates a new `cred` (`commit_creds`).

---

## 2. Capabilities

Root's power is split into ~40 capabilities:

| Capability | Allows |
|---|---|
| `CAP_CHOWN` | change file owner |
| `CAP_DAC_OVERRIDE` | bypass file permissions |
| `CAP_NET_ADMIN` | network config |
| `CAP_NET_BIND_SERVICE` | bind low ports |
| `CAP_SYS_ADMIN` | broad admin (dangerous) |
| `CAP_SYS_MODULE` | load modules |
| `CAP_SYS_PTRACE` | ptrace |
| `CAP_SYS_RAWIO` | raw I/O |
| `CAP_BPF` | BPF operations |
| `CAP_PERFMON` | perf |

```bash
capsh --print
getcap -r / 2>/dev/null
setcap cap_net_bind_service=+ep ./server
```

Sets: **permitted**, **effective**, **inheritable**, **bounding**, **ambient**. A process can only gain capabilities in its permitted set.

---

## 3. LSM framework

`security/` provides hooks:

```c
LSM_HOOK_INIT(file_permission, selinux_file_permission);
```

| LSM | Model |
|---|---|
| SELinux | type enforcement, roles, MLS |
| AppArmor | path-based profiles |
| Smack | labels |
| TOMOYO | path-based |
| Landlock | unprivileged sandboxing |
| Yama | ptrace scope |
| Lockdown | kernel lockdown |

Stacking: `CONFIG_LSM` order; major LSMs (SELinux/AppArmor) are exclusive by default, minor ones stack.

```bash
cat /sys/kernel/security/lsm
getenforce
aa-status
```

---

## 4. seccomp

Filters syscalls with BPF:

```c
struct sock_filter filter[] = {
    BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, nr)),
    BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, __NR_read, 0, 1),
    BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW),
    BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ERRNO | EPERM),
};
prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0);
prctl(PR_SET_SECCOMP, SECCOMP_MODE_FILTER, &prog);
```

Actions: `ALLOW`, `ERRNO`, `KILL_PROCESS`, `KILL_THREAD`, `TRAP`, `TRACE`, `LOG`, `USER_NOTIF`.

> [!tip] `NO_NEW_PRIVS` is required
> It prevents setuid/fcap binaries from gaining privileges, making the sandbox meaningful.

---

## 5. Keyrings

```c
key_serial_t key = add_key("user", "desc", payload, len, KEY_SPEC_PROCESS_KEYRING);
keyctl_read(key, buf, len);
```

Used by Kerberos, dm-crypt, TLS, and the kernel's own key retention. Keys are per-user/process/session, with permissions and quotas.

---

## 6. IMA and EVM

- **IMA** (Integrity Measurement Architecture) measures files into a TPM PCR; appraisal verifies signatures.
- **EVM** protects extended attributes (including security labels) with a keyed hash.
- Requires `CONFIG_IMA`, a TPM, and a policy.

```bash
cat /sys/kernel/security/ima/policy
```

---

## 7. Lockdown

`CONFIG_SECURITY_LOCKDOWN_LSM` restricts kernel features when Secure Boot is active:

| Level | Effect |
|---|---|
| `none` | no restriction |
| `integrity` | no direct hardware access from user space |
| `confidentiality` | also no kernel memory reads (kexec, BPF, etc.) |

---

## 8. Memory protections

| Feature | Protects |
|---|---|
| KASLR | kernel base |
| KPTI | kernel mappings from user |
| SMEP/SMAP | kernel from user pages |
| NX | data execution |
| stack canary | overflow |
| `__randomize_layout` | struct layout |
| `CONFIG_INIT_ON_ALLOC` | uninitialised memory |
| `CONFIG_SLAB_FREELIST_HARDENED` | heap exploitation |
| `CONFIG_HARDENED_USERCOPY` | copy bounds |
| CFI / CET | indirect calls |
| `CONFIG_RANDOMIZE_KSTACK_OFFSET` | stack layout |

---

## 9. Kernel attack surface and hardening

- Validate every `copy_from_user` length.
- Use `array_size()`/`struct_size()` for allocations.
- Avoid `ioctl` with raw pointers; use fixed structs.
- Use `refcount_t`, not `atomic_t`, for lifetimes.
- Enable KASAN/KCSAN in CI.
- Fuzz syzkaller against new syscalls.
- Follow the kernel's `Documentation/security/` guidance.

---

## 10. Exercises

1. Print `CapEff` and decode it with `capsh --decode`.
2. Write a seccomp filter that blocks `execve`.
3. Compare SELinux enforcing vs permissive.
4. Inspect `/sys/kernel/security/lsm`.
5. Read `security/security.c` and list hook categories.
6. Explain why `CAP_SYS_ADMIN` is called "the new root".

---

Next: [[17-Tracing-Perf-and-eBPF]] · Back: [[Kernel-MOC]]
