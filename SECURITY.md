# Security Policy

## Scope

This repository contains **educational notes, labs, and scripts**, not a running
service or a production kernel. The most relevant security concerns are:

- a lab that could damage a machine if followed carelessly;
- a script that could be misused;
- accidentally committed personal data or credentials.

Kernel bugs themselves should be reported upstream to the Linux kernel security
team (`security@kernel.org`), not here.

## Supported versions

| Version | Supported |
|---|---|
| v1.0.x | ✅ |
| older | ❌ |

## Reporting a problem

If you find:

- personal data, credentials, or secrets committed to this repository;
- a lab instruction that is dangerously wrong;
- a script with a security bug;
- a licensing or attribution problem;

please **do not open a public issue**. Use GitHub's **private vulnerability
reporting** (Security → Report a vulnerability) or contact `@blacxsnow` privately.

We will acknowledge reports as soon as possible and remove or fix the issue before
public discussion.

## Safe lab practice

- Run kernel labs in a VM or disposable machine.
- Never load an untrusted module on a system you care about.
- Treat `SysRq`, `rmmod`, `insmod`, `dd`, and `mkfs` commands with care.
- Back up before experimenting.
