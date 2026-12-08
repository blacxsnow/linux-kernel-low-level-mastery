---
title: IPC and Synchronization
tags: [os, ipc, synchronization]
status: evergreen
---

# 🔗 IPC and Synchronization

> [!abstract] The one idea
> Processes are isolated by design, so they need explicit mechanisms to **communicate** and **coordinate**. Every mechanism trades copying, latency, and complexity.

---

## 1. IPC mechanisms

| Mechanism | Direction | Data | Persistence | Kernel object |
|---|---|---|---|---|
| Pipe | unidirectional | bytes | until closed | `pipe_inode_info` |
| FIFO (named pipe) | unidirectional | bytes | filesystem entry | same |
| UNIX socket | bidirectional | bytes/messages | until closed | `sock` |
| TCP/UDP socket | bidirectional | bytes/datagrams | network | `sock` |
| Shared memory | shared | raw memory | until unmapped | `shm_file_data` / tmpfs |
| Message queue | both | messages | kernel | `msg_queue` |
| Semaphore | — | counter | kernel | `sem_array` |
| Signal | one-way | tiny | pending | `sigpending` |
| `eventfd` | counter | 64-bit | fd | `eventfd_ctx` |
| `futex` | — | wait/wake | userspace + kernel | `futex_hash_bucket` |
| `io_uring` | both | SQ/CQ rings | fd | `io_ring_ctx` |

---

## 2. Pipes

```c
int fd[2];
pipe(fd);            /* fd[0] read, fd[1] write */
if (fork() == 0) {
    close(fd[0]);
    write(fd[1], "hello", 5);
    close(fd[1]);
    _exit(0);
}
close(fd[1]);
char buf[16];
read(fd[0], buf, sizeof buf);
```

- 64 KiB buffer by default (`/proc/sys/fs/pipe-max-size`).
- `O_NONBLOCK`, `splice`, `tee`, `vmsplice` for zero-copy.
- Kernel: `fs/pipe.c`, ring of `pipe_buffer`.

---

## 3. Shared memory

```c
int fd = memfd_create("shm", 0);
ftruncate(fd, 4096);
void *p = mmap(NULL, 4096, PROT_READ|PROT_WRITE, MAP_SHARED, fd, 0);
/* parent and child can both map fd and share */
```

POSIX: `shm_open` + `mmap`. SysV: `shmget`/`shmat`/`shmdt`.

Fastest IPC (no copy), but requires **synchronization** (mutex/semaphore in shared memory, or atomics). Watch for stale pointers and lifetime.

---

## 4. Sockets

```c
int s = socket(AF_UNIX, SOCK_STREAM, 0);
struct sockaddr_un addr = { .sun_family = AF_UNIX, .sun_path = "/tmp/sock" };
bind(s, (struct sockaddr *)&addr, sizeof addr);
listen(s, 5);
int c = accept(s, NULL, NULL);
read(c, buf, sizeof buf);
```

| Domain | Use |
|---|---|
| `AF_UNIX` | local IPC, fast, filesystem/permission based |
| `AF_INET`/`AF_INET6` | network |
| `AF_NETLINK` | kernel↔user (routing, udev, netfilter) |
| `AF_PACKET` | raw packets |
| `AF_VSOCK` | host↔VM |

`SOCK_STREAM` (TCP-like), `SOCK_DGRAM` (UDP-like), `SOCK_SEQPACKET` (message boundaries + order).

---

## 5. Signals and eventfd

Signals are asynchronous but limited. For event notification, prefer fds:

```c
int efd = eventfd(0, EFD_NONBLOCK);
uint64_t one = 1;
write(efd, &one, sizeof one);    /* increment */
read(efd, &val, sizeof val);      /* consume */
```

`eventfd` integrates with `epoll`, `poll`, and `io_uring`. Used by glibc, QEMU, and the kernel's `io_uring` eventfd registration.

---

## 6. futex

A **futex** (fast userspace mutex) lets uncontended locks stay entirely in userspace; the kernel is involved only on contention.

```c
/* glibc pthread_mutex uses futex under the hood */
FUTEX_WAIT(addr, expected);
FUTEX_WAKE(addr, n);
```

Kernel: `kernel/futex/`. This is why pthread mutexes are cheap when uncontended.

---

## 7. Synchronization primitives

| Primitive | Semantics | Sleep? | Kernel |
|---|---|---|---|
| Mutex | exclusive ownership | yes | `mutex` |
| Spinlock | busy-wait | no | `spinlock_t` |
| Semaphore | counting | yes (usually) | `struct semaphore` |
| RW lock | many readers / one writer | depends | `rwlock_t`, `rwsem` |
| Condition variable | wait for predicate | yes | `wait_queue_head_t` |
| Barrier | wait for N threads | yes | `pthread_barrier` |
| RCU | read-mostly, deferred free | no (read side) | `rcu_read_lock` |
| Seqlock | optimistic read | no | `seqlock_t` |
| Atomic | indivisible ops | no | `atomic_t`, `refcount_t` |

### Critical section requirements
1. **Mutual exclusion** — at most one thread inside.
2. **Progress** — if no one is inside, a waiting thread can enter.
3. **Bounded waiting** — no starvation.

---

## 8. Monitor and condition variables

A monitor bundles a lock with condition variables. In C, you build it:

```c
pthread_mutex_lock(&m);
while (!predicate)
    pthread_cond_wait(&cv, &m);
/* critical section */
pthread_mutex_unlock(&m);
```

The `while` is mandatory (spurious wakeups, multiple waiters).

---

## 9. Kernel IPC

| Mechanism | Kernel API |
|---|---|
| Wait queue | `wait_event_interruptible`, `wake_up` |
| Completion | `struct completion` |
| Workqueue | `queue_work` |
| Tasklet/softirq | deferred interrupt work |
| `kfifo` | lock-free ring |
| `sk_buff` queues | networking |
| Netlink | kernel↔user messaging |
| `io_uring` | async syscall submission |

Kernel wait queues are the same condition-variable pattern, implemented with `wait_queue_head_t` and `schedule()`.

---

## 10. Choosing a mechanism

```mermaid
flowchart TD
    A[Same machine?] -->|yes| B[Need shared data structures?]
    A -->|no| C[Network socket]
    B -->|yes| D[Shared memory + sync]
    B -->|no| E[UNIX socket / pipe]
    D --> F[High throughput?]
    F -->|yes| G[Shared memory + atomics/futex]
    F -->|no| H[Pipe / socket]
```

| Need | Pick |
|---|---|
| Simple byte stream, parent/child | pipe |
| Bidirectional local | UNIX socket |
| High-throughput shared data | shared memory + futex |
| Notifications | eventfd, signalfd, pipe |
| Async I/O | io_uring |
| Network | TCP/UDP socket |
| Kernel event | netlink |

---

## 11. Exercises

1. Implement `ls | wc -l` with `pipe` + `fork` + `exec`.
2. Build a shared-memory producer/consumer with a futex-backed lock.
3. Compare pipe vs UNIX socket throughput.
4. Implement a thread-safe queue with a condition variable.
5. Use `eventfd` with `epoll`.
6. Read `fs/pipe.c` and trace `pipe_write`.

---

Next: [[07-Deadlock-and-Concurrency]] · Back: [[OS-Theory-MOC]]
