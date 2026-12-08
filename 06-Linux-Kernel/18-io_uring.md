---
title: io_uring
tags: [kernel, io_uring, async, io]
status: evergreen
---

# 🔁 io_uring

> [!abstract] The one idea
> `io_uring` is a **shared-memory submission/completion ring** between user space and the kernel. You batch many I/O operations with zero or few syscalls, and the kernel completes them asynchronously.

---

## 1. Why

Traditional async I/O (`aio`, `epoll` + threads) has overhead: one syscall per operation, copies, and context switches. `io_uring` amortises:

- **Batching** — submit N operations with one `io_uring_enter`.
- **Shared memory** — no per-op copy for SQE/CQE.
- **Polling** — `SQPOLL` runs a kernel thread polling the ring, zero syscalls.
- **Registered resources** — files, buffers, and files pinned once.

---

## 2. The rings

```
user space                          kernel
┌──────────────┐                   ┌──────────────┐
│ SQ ring      │ ── submissions ──▶ │              │
│  head, tail  │                   │  io_uring    │
│  array, sqes │                   │  worker(s)   │
│ CQ ring      │ ◀── completions ── │              │
│  head, tail  │                   │              │
└──────────────┘                   └──────────────┘
```

- **SQE** (submission queue entry): opcode, fd, addr, len, flags, user_data.
- **CQE** (completion queue entry): result, flags, user_data.
- Indices are free-running; mask with `*_ring_entries - 1`.

---

## 3. Setup

```c
struct io_uring_params p = {0};
int ring_fd = io_uring_setup(entries, &p);
/* mmap SQ ring, CQ ring, SQEs */
```

With liburing:

```c
#include <liburing.h>

struct io_uring ring;
io_uring_queue_init(256, &ring, 0);

struct io_uring_sqe *sqe = io_uring_get_sqe(&ring);
io_uring_prep_read(sqe, fd, buf, len, offset);
io_uring_sqe_set_data(sqe, my_data);

io_uring_submit(&ring);

struct io_uring_cqe *cqe;
io_uring_wait_cqe(&ring, &cqe);
int res = cqe->res;
io_uring_cqe_seen(&ring, cqe);

io_uring_queue_exit(&ring);
```

---

## 4. Syscalls

| Syscall | Purpose |
|---|---|
| `io_uring_setup` | create rings |
| `io_uring_enter` | submit / wait / get completions |
| `io_uring_register` | register files, buffers, eventfd, personality |

`io_uring_enter(fd, to_submit, min_complete, flags)` is the workhorse. With `IORING_ENTER_GETEVENTS` it waits.

---

## 5. Opcodes

| Op | Use |
|---|---|
| `IORING_OP_READ`/`WRITE` | file I/O |
| `READV`/`WRITEV` | vectored |
| `RECV`/`SEND`/`RECVMSG`/`SENDMSG` | sockets |
| `ACCEPT`/`CONNECT` | sockets |
| `OPENAT`/`CLOSE`/`STATX` | file ops |
| `FSYNC`/`FALLOCATE`/`TRUNCATE` | file ops |
| `POLL`/`TIMEOUT` | events |
| `SPLICE`/`TEE` | pipes |
| `PROVIDE_BUFFERS` | buffer selection |
| `URING_CMD` | driver-specific passthrough |
| `FUTEX_WAIT`/`WAKE` | sync |
| `MSG_RING` | cross-ring messaging |

---

## 6. Registered resources

```c
io_uring_register(ring_fd, IORING_REGISTER_FILES, fds, nr);
io_uring_register(ring_fd, IORING_REGISTER_BUFFERS, iovecs, nr);
```

Benefits: no per-op `fdget`/`fdput`, no pinning per I/O, and `IOSQE_FIXED_FILE`/`IOSQE_BUFFER_SELECT` flags. Also `IORING_REGISTER_EVENTFD` for completion notification.

---

## 7. SQPOLL

```c
p.flags |= IORING_SETUP_SQPOLL;
p.sq_thread_idle = 2000;   /* ms */
```

A kernel thread polls the SQ ring; user space submits by writing SQEs and advancing the tail — **no syscall** in the fast path. Requires `CAP_SYS_ADMIN` (or `CAP_SYS_NICE` for the thread).

---

## 8. io-wq

When an operation can block (e.g., buffered read, `openat`), io_uring hands it to **io-wq** worker threads (`io_uring/io-wq.c`). This is why it can do both async and "async-looking sync" work.

`splice`/`sendmsg` etc. can run inline. `IORING_SETUP_IOPOLL` polls the device for true async block I/O.

---

## 9. Buffers

- `PROVIDE_BUFFERS` + `IOSQE_BUFFER_SELECT` — kernel picks a buffer, returns its id.
- `IORING_REGISTER_PBUF_RING` — shared buffer ring.
- `IORING_OP_URING_CMD` — zero-copy / driver passthrough (NVMe, network).

---

## 10. Security

- `io_uring` has had several high-profile bugs; some distros disable it for unprivileged users.
- `io_uring_disabled` sysctl: 0 (enabled), 1 (privileged only), 2 (disabled).
- Seccomp must allow the three syscalls; container runtimes often block them.
- Registered files/buffers are pinned; watch memory accounting.

```bash
sysctl kernel.io_uring_disabled
```

---

## 11. Performance tips

1. Batch submissions; don't `enter` per op.
2. Register files and buffers.
3. Use `IORING_SETUP_SQPOLL` for ultra-low syscall overhead.
4. Use `IOSQE_IO_LINK` for dependent ops.
5. Use `IORING_SETUP_COOP_TASKRUN`/`SINGLE_ISSUER` for fewer IPIs.
6. Match queue depth to device queue depth.
7. Pin CPUs, use `IORING_REGISTER_IOWQ_AFF`.

---

## 12. Exercises

1. Write a file copier with liburing.
2. Build a TCP echo server with `io_uring` accept/recv/send.
3. Compare `io_uring` vs `pread` throughput with `fio`.
4. Register buffers and use `BUFFER_SELECT`.
5. Enable `SQPOLL` and measure syscalls with `strace -c`.
6. Read `io_uring/io_uring.c` and trace `io_submit_sqes`.

---

Next: [[19-Rust-for-Linux]] · Back: [[Kernel-MOC]]
