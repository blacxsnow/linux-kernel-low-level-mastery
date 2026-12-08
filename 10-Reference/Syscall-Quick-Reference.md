---
title: Syscall Quick Reference
tags: [reference, syscalls, x86-64]
status: evergreen
---

# 🚪 Syscall Quick Reference — x86-64

> [!info] Source
> Numbers taken from `arch/x86/entry/syscalls/syscall_64.tbl` in **Linux 7.3.8**. The table is append-only; numbers are stable.

---

## Calling convention

| Item | Register |
|---|---|
| Number | `rax` |
| Args 1–6 | `rdi`, `rsi`, `rdx`, `r10`, `r8`, `r9` |
| Return | `rax` (negative errno on error) |
| Clobbered | `rcx`, `r11` |

```c
long syscall(long number, ...);
```

---

## Process

| # | Name | # | Name |
|---:|---|---:|---|
| 39 | `getpid` | 110 | `getppid` |
| 186 | `gettid` | 102 | `getuid` |
| 104 | `getgid` | 107 | `geteuid` |
| 108 | `getegid` | 105 | `setuid` |
| 106 | `setgid` | 113 | `setreuid` |
| 114 | `setregid` | 115 | `getgroups` |
| 116 | `setgroups` | 56 | `clone` |
| 435 | `clone3` | 57 | `fork` |
| 58 | `vfork` | 59 | `execve` |
| 322 | `execveat` | 60 | `exit` |
| 231 | `exit_group` | 61 | `wait4` |
| 247 | `waitid` | 62 | `kill` |
| 234 | `tgkill` | 200 | `tkill` |
| 109 | `setpgid` | 121 | `getpgid` |
| 111 | `getpgrp` | 112 | `setsid` |
| 24 | `sched_yield` | 203 | `sched_setaffinity` |
| 204 | `sched_getaffinity` | 314 | `sched_setattr` |
| 315 | `sched_getattr` | 273 | `set_robust_list` |
| 202 | `futex` | 449 | `futex_waitv` |
| 318 | `getrandom` | 434 | `pidfd_open` |
| 424 | `pidfd_send_signal` | 438 | `pidfd_getfd` |

## Memory

| # | Name | # | Name |
|---:|---|---:|---|
| 9 | `mmap` | 10 | `mprotect` |
| 11 | `munmap` | 12 | `brk` |
| 25 | `mremap` | 26 | `msync` |
| 27 | `mincore` | 28 | `madvise` |
| 279 | `move_pages` | 237 | `mbind` |
| 238 | `set_mempolicy` | 239 | `get_mempolicy` |
| 256 | `migrate_pages` | 440 | `process_madvise` |
| 462 | `mseal` | 323 | `userfaultfd` |
| 319 | `memfd_create` | | |

## Files & directories

| # | Name | # | Name |
|---:|---|---:|---|
| 2 | `open` | 257 | `openat` |
| 437 | `openat2` | 3 | `close` |
| 436 | `close_range` | 0 | `read` |
| 1 | `write` | 17 | `pread64` |
| 18 | `pwrite64` | 19 | `readv` |
| 20 | `writev` | 295 | `preadv` |
| 296 | `pwritev` | 327 | `preadv2` |
| 328 | `pwritev2` | 8 | `lseek` |
| 4 | `stat` | 5 | `fstat` |
| 6 | `lstat` | 262 | `newfstatat` |
| 332 | `statx` | 78 | `getdents` |
| 217 | `getdents64` | 79 | `getcwd` |
| 80 | `chdir` | 81 | `fchdir` |
| 82 | `rename` | 316 | `renameat2` |
| 83 | `mkdir` | 258 | `mkdirat` |
| 84 | `rmdir` | 85 | `creat` |
| 86 | `link` | 265 | `linkat` |
| 87 | `unlink` | 263 | `unlinkat` |
| 88 | `symlink` | 266 | `symlinkat` |
| 89 | `readlink` | 267 | `readlinkat` |
| 90 | `chmod` | 268 | `fchmodat` |
| 452 | `fchmodat2` | 92 | `chown` |
| 260 | `fchownat` | 95 | `umask` |
| 188 | `setxattr` | 191 | `getxattr` |
| 194 | `listxattr` | 197 | `removexattr` |
| 187 | `readahead` | 285 | `fallocate` |
| 326 | `copy_file_range` | | |

## I/O & events

| # | Name | # | Name |
|---:|---|---:|---|
| 7 | `poll` | 23 | `select` |
| 270 | `pselect6` | 271 | `ppoll` |
| 213 | `epoll_create` | 291 | `epoll_create1` |
| 233 | `epoll_ctl` | 232 | `epoll_wait` |
| 281 | `epoll_pwait` | 441 | `epoll_pwait2` |
| 22 | `pipe` | 293 | `pipe2` |
| 275 | `splice` | 276 | `tee` |
| 278 | `vmsplice` | 284 | `eventfd` |
| 290 | `eventfd2` | 282 | `signalfd` |
| 289 | `signalfd4` | 283 | `timerfd_create` |
| 286 | `timerfd_settime` | 287 | `timerfd_gettime` |
| 253 | `inotify_init` | 294 | `inotify_init1` |
| 254 | `inotify_add_watch` | 255 | `inotify_rm_watch` |
| 425 | `io_uring_setup` | 426 | `io_uring_enter` |
| 427 | `io_uring_register` | | |

## Networking

| # | Name | # | Name |
|---:|---|---:|---|
| 41 | `socket` | 53 | `socketpair` |
| 42 | `connect` | 43 | `accept` |
| 288 | `accept4` | 49 | `bind` |
| 50 | `listen` | 44 | `sendto` |
| 45 | `recvfrom` | 46 | `sendmsg` |
| 47 | `recvmsg` | 307 | `sendmmsg` |
| 299 | `recvmmsg` | 48 | `shutdown` |
| 51 | `getsockname` | 52 | `getpeername` |
| 54 | `setsockopt` | 55 | `getsockopt` |

## Time

| # | Name | # | Name |
|---:|---|---:|---|
| 35 | `nanosleep` | 230 | `clock_nanosleep` |
| 228 | `clock_gettime` | 227 | `clock_settime` |
| 222 | `timer_create` | 223 | `timer_settime` |
| 224 | `timer_gettime` | 225 | `timer_getoverrun` |
| 226 | `timer_delete` | 132 | `utime` |
| 280 | `utimensat` | 235 | `utimes` |

## Filesystems & mounts

| # | Name | # | Name |
|---:|---|---:|---|
| 165 | `mount` | 166 | `umount2` |
| 428 | `open_tree` | 429 | `move_mount` |
| 430 | `fsopen` | 431 | `fsconfig` |
| 432 | `fsmount` | 433 | `fspick` |
| 442 | `mount_setattr` | 137 | `statfs` |
| 138 | `fstatfs` | 167 | `swapon` |
| 168 | `swapoff` | 169 | `reboot` |

## Security & namespaces

| # | Name | # | Name |
|---:|---|---:|---|
| 317 | `seccomp` | 272 | `unshare` |
| 308 | `setns` | 248 | `add_key` |
| 249 | `request_key` | 250 | `keyctl` |
| 321 | `bpf` | 298 | `perf_event_open` |
| 444 | `landlock_create_ruleset` | 445 | `landlock_add_rule` |
| 446 | `landlock_restrict_self` | 175 | `init_module` |
| 176 | `delete_module` | 320 | `kexec_file_load` |

## IPC

| # | Name | # | Name |
|---:|---|---:|---|
| 29 | `shmget` | 30 | `shmat` |
| 31 | `shmctl` | 67 | `shmdt` |
| 64 | `semget` | 65 | `semop` |
| 66 | `semctl` | 220 | `semtimedop` |
| 68 | `msgget` | 69 | `msgsnd` |
| 70 | `msgrcv` | 71 | `msgctl` |
| 240 | `mq_open` | 241 | `mq_unlink` |
| 242 | `mq_timedsend` | 243 | `mq_timedreceive` |
| 244 | `mq_notify` | 245 | `mq_getsetattr` |

---

## Common errors

| Errno | Meaning |
|---:|---|
| `EPERM` (1) | operation not permitted |
| `ENOENT` (2) | no such file |
| `EINTR` (4) | interrupted, retry |
| `EIO` (5) | I/O error |
| `EBADF` (9) | bad fd |
| `EAGAIN` (11) | try again |
| `ENOMEM` (12) | out of memory |
| `EACCES` (13) | permission denied |
| `EFAULT` (14) | bad address |
| `EBUSY` (16) | device busy |
| `EEXIST` (17) | already exists |
| `EINVAL` (22) | invalid argument |
| `ENOSYS` (38) | not implemented |
| `ENOTTY` (25) | inappropriate ioctl |

Full list: `include/uapi/asm-generic/errno-base.h`, `errno.h`.

Back: [[Reference-MOC]] · [[Home]]
