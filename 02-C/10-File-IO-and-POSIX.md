---
title: File I/O and POSIX
tags: [c, posix, syscalls, io]
status: evergreen
---

# 📁 File I/O and POSIX

> [!abstract] The one idea
> In Unix, **everything is a file descriptor**. Files, pipes, sockets, devices, and timers are all integers you can `read`, `write`, `poll`, and `close`. The kernel's VFS makes that uniform interface possible.

---

## 1. File descriptors

```c
#include <fcntl.h>
#include <unistd.h>

int fd = open("data.txt", O_RDONLY);
if (fd < 0) { perror("open"); return 1; }

char buf[4096];
ssize_t n = read(fd, buf, sizeof buf);
if (n < 0) { perror("read"); }
else if (n == 0) { /* EOF */ }

close(fd);
```

- A file descriptor is a **small non-negative integer**, an index into the process's file table.
- `0` stdin, `1` stdout, `2` stderr by convention.
- `open` returns the **lowest free** fd.
- Each fd points to a `struct file` in the kernel ([[08-VFS-and-File-Objects]]).

---

## 2. The core syscalls

| Syscall | Purpose |
|---|---|
| `open` / `openat` | get an fd |
| `close` | release it |
| `read` / `pread` | read bytes |
| `write` / `pwrite` | write bytes |
| `lseek` | move file offset |
| `stat` / `fstat` | metadata |
| `dup` / `dup2` | duplicate fd |
| `fcntl` | flags, locks, async I/O |
| `ioctl` | device-specific control |
| `mmap` / `munmap` | map file or anonymous memory |
| `fsync` / `fdatasync` | flush to disk |
| `poll` / `epoll_wait` | wait for readiness |

---

## 3. Partial reads and writes

`read`/`write` may transfer **fewer bytes than requested**. Always loop:

```c
ssize_t read_full(int fd, void *buf, size_t n)
{
    size_t off = 0;
    while (off < n) {
        ssize_t r = read(fd, (char *)buf + off, n - off);
        if (r < 0) {
            if (errno == EINTR) continue;   /* interrupted by signal */
            return -1;
        }
        if (r == 0) break;                  /* EOF */
        off += (size_t)r;
    }
    return (ssize_t)off;
}

ssize_t write_full(int fd, const void *buf, size_t n)
{
    size_t off = 0;
    while (off < n) {
        ssize_t w = write(fd, (const char *)buf + off, n - off);
        if (w < 0) {
            if (errno == EINTR) continue;
            return -1;
        }
        off += (size_t)w;
    }
    return (ssize_t)off;
}
```

> [!warning] `EINTR` is not an error
> Signals can interrupt blocking syscalls. Retry on `EINTR` unless you installed a handler with `SA_RESTART` and know it restarted.

---

## 4. `errno`

```c
#include <errno.h>
if (read(fd, buf, n) < 0) {
    perror("read");               /* prints: read: <strerror> */
    fprintf(stderr, "%d: %s\n", errno, strerror(errno));
}
```

- `errno` is thread-local.
- It is only meaningful **after a failure**.
- Never `errno = 0` and check it after success.
- Syscalls return `-1` in libc and set `errno`; the raw kernel returns a negative errno value in `rax` (e.g. `-ENOENT`).

---

## 5. Metadata: `stat`

```c
#include <sys/stat.h>

struct stat st;
if (stat("data.txt", &st) == 0) {
    printf("size=%lld mode=%o inode=%llu links=%lu\n",
           (long long)st.st_size, st.st_mode,
           (unsigned long long)st.st_ino, (unsigned long)st.st_nlink);
}
```

`struct stat` exposes the inode: size, permissions, owner, timestamps, device, block count. See [[08-VFS-and-File-Objects]].

---

## 6. Buffered vs unbuffered

| API | Layer | Buffering |
|---|---|---|
| `read`/`write` | syscall | none (kernel page cache) |
| `fread`/`fwrite` | libc `FILE *` | user-space buffer |
| `printf` | libc | line/block buffered |
| `mmap` | page cache | none, memory access |

`printf` buffers when stdout is not a terminal (e.g. piped). Call `fflush(stdout)` or use `setvbuf`. **A crash can lose buffered output** — important in debugging.

---

## 7. `mmap`: files as memory

```c
int fd = open("file", O_RDWR);
struct stat st; fstat(fd, &st);

char *p = mmap(NULL, st.st_size, PROT_READ | PROT_WRITE,
               MAP_SHARED, fd, 0);
if (p == MAP_FAILED) { perror("mmap"); }

p[0] = 'H';                 /* writes go to the page cache */
msync(p, st.st_size, MS_SYNC);
munmap(p, st.st_size);
close(fd);
```

- `MAP_SHARED` → changes visible to others / persisted.
- `MAP_PRIVATE` → copy-on-write, changes private.
- `MAP_ANONYMOUS` → zero-filled memory, no file.
- Faults are handled by the kernel's page-fault path ([[05-Virtual-Memory-and-MMU]]).

---

## 8. Pipes and `poll`

```c
int fds[2];
pipe(fds);                   /* fds[0] read, fds[1] write */
write(fds[1], "hi", 2);
read(fds[0], buf, sizeof buf);

struct pollfd pfd = { .fd = fds[0], .events = POLLIN };
poll(&pfd, 1, 1000);         /* timeout in ms */
```

`epoll` scales to many fds:

```c
int ep = epoll_create1(0);
struct epoll_event ev = { .events = EPOLLIN, .data.fd = fd };
epoll_ctl(ep, EPOLL_CTL_ADD, fd, &ev);
epoll_wait(ep, events, 64, -1);
```

The kernel side is `fs/eventpoll.c`; the readiness callback is `file->f_op->poll`.

---

## 9. From libc to the syscall

```c
size_t n = fread(buf, 1, sizeof buf, fp);
```

```
fread → _IO_file_xsgetn → __read → syscall(SYS_read, ...)
```

Trace it:

```bash
strace -e trace=openat,read,write,close ./prog
```

You'll see the exact syscalls and return values. For raw syscalls without libc, see [[Lab-04-Syscalls-From-Scratch]].

---

## 10. Kernel side

```
read(fd, buf, n)
  → sys_read
    → ksys_read
      → vfs_read              [fs/read_write.c:556]
        → file->f_op->read_iter
          → filesystem / device
            → copy_to_user(buf, ...)
```

The `__user` annotation marks pointers that must be copied with `copy_to_user`/`copy_from_user`, never dereferenced directly. See [[04-System-Calls-and-Entry]].

---

## 11. Exercises

1. Implement `cat` with `open`/`read`/`write`.
2. Implement `cp` with `read_full`/`write_full` and `fstat`.
3. Use `mmap` to reverse a file in place.
4. Write a program that handles `EINTR` correctly.
5. Build a tiny `tail -f` using `poll` and `lseek`.
6. Compare `strace` output of `printf` vs `write`.
7. Explain why `write` can return short.

---

Next: [[11-Concurrency-in-C]] · Back: [[C-MOC]]
