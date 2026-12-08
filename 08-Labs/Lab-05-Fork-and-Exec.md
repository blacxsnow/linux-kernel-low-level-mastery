---
title: Lab 05 — Fork and Exec
tags: [lab, process, fork, exec, pipe]
status: evergreen
difficulty: intermediate
time: 2 h
---

# 🧪 Lab 05 — Fork and Exec

> [!abstract] Goal
> Build a mini shell: `fork`, `execvp`, `waitpid`, pipes, and redirection. Understand zombie processes and exit status.

**Theory:** [[05-Processes-Fork-Exec-Exit]], [[02-Processes-and-Threads]]

---

## Step 1 — Fork basics

```c
#include <stdio.h>
#include <unistd.h>
#include <sys/wait.h>

int main(void) {
    pid_t pid = fork();
    if (pid < 0) { perror("fork"); return 1; }
    if (pid == 0) {
        printf("child: pid=%d ppid=%d\n", getpid(), getppid());
        _exit(42);
    }
    int status;
    waitpid(pid, &status, 0);
    printf("parent: child exited %d\n", WEXITSTATUS(status));
}
```

**Question 1:** Why `_exit` and not `exit` in the child?

## Step 2 — Exec

```c
if (pid == 0) {
    execlp("ls", "ls", "-l", NULL);
    perror("exec");
    _exit(127);
}
```

**Question 2:** What happens to the child's address space on `exec`? What stays the same?

## Step 3 — Zombies

```c
pid_t pid = fork();
if (pid == 0) _exit(0);
sleep(30);   /* parent does not wait → zombie */
```

```bash
ps -eo pid,ppid,stat,comm | grep defunct
cat /proc/<pid>/status | grep State
```

**Question 3:** Why is a zombie needed at all?

## Step 4 — Pipes

```c
int fd[2];
pipe(fd);
if (fork() == 0) {
    close(fd[0]);
    dup2(fd[1], STDOUT_FILENO);
    close(fd[1]);
    execlp("ls", "ls", NULL);
    _exit(127);
}
close(fd[1]);
char buf[4096];
ssize_t n;
while ((n = read(fd[0], buf, sizeof buf)) > 0)
    write(STDOUT_FILENO, buf, n);
close(fd[0]);
wait(NULL);
```

**Question 4:** Why close the unused ends?

## Step 5 — Mini shell

```c
for (;;) {
    printf("$ ");
    char line[256];
    if (!fgets(line, sizeof line, stdin)) break;
    line[strcspn(line, "\n")] = 0;
    if (!strcmp(line, "exit")) break;

    pid_t pid = fork();
    if (pid == 0) {
        execlp(line, line, NULL);
        perror(line);
        _exit(127);
    }
    int st;
    waitpid(pid, &st, 0);
}
```

**Question 5:** Add `|` support with two pipes and two children.

## Step 6 — Redirection

```c
int fd = open("out.txt", O_WRONLY|O_CREAT|O_TRUNC, 0644);
dup2(fd, STDOUT_FILENO);
close(fd);
```

**Question 6:** Why `dup2` instead of assigning `STDOUT_FILENO`?

## Step 7 — Measure

```bash
strace -f -e trace=clone,execve,wait4,exit_group ./shell
perf stat -e task-clock,context-switches ./shell
```

---

## Deliverable

A working mini shell supporting `cmd`, `cmd | cmd`, and `cmd > file`, plus answers.

## Stretch

- Add `&` background jobs and `jobs`/`fg`.
- Handle `SIGINT` (Ctrl-C) without killing the shell.
- Use `posix_spawn` and compare.

---

Next: [[Lab-06-Threads-and-Races]]
