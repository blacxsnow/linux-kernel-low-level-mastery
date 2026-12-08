---
title: Your First C Program
tags: [c, beginner, toolchain]
status: evergreen
---

# 👋 Your First C Program

> [!abstract] Goal
> Understand every byte and every stage between `hello.c` and a running process.

---

## 1. The program

```c
/* hello.c — compile: gcc -std=c17 -Wall -Wextra -O2 -g hello.c -o hello */
#include <stdio.h>

int main(void)
{
    printf("hello, machine\n");
    return 0;
}
```

Run:

```bash
gcc -std=c17 -Wall -Wextra -O2 -g hello.c -o hello
./hello
echo $?        # exit status = 0
```

---

## 2. What each token means

| Token | Meaning |
|---|---|
| `#include <stdio.h>` | paste the declarations of `printf` etc. |
| `int main(void)` | entry point; returns status to the OS |
| `printf` | libc function that formats and calls `write(2)` |
| `\n` | newline byte `0x0A` |
| `return 0` | success; becomes the process exit code |

`main` is not the true entry point — the C runtime (`_start`) calls it after `__libc_start_main` initialises libc. See [[02-ELF-and-Linking]].

---

## 3. The four compilation stages

```bash
gcc -E hello.c -o hello.i    # 1. preprocess
gcc -S hello.c -o hello.s    # 2. compile to asm
gcc -c hello.c -o hello.o    # 3. assemble
gcc hello.o -o hello         # 4. link
```

### 1. Preprocess
Expands `#include`, `#define`, conditionals. Output is still C, but huge (`stdio.h` pulls in thousands of lines).

```bash
gcc -E hello.c | wc -l       # ~800+ lines
```

### 2. Compile
Parses C, builds an AST, optimises, emits assembly. `-O2` enables inlining, vectorisation, and dead-code elimination.

### 3. Assemble
Turns assembly into machine code in an **object file** (ELF relocatable). Symbols are unresolved.

### 4. Link
Resolves symbols against libc and startup files, lays out sections, produces an executable.

> [!tip] See exactly what the linker does
> `gcc -v hello.c -o hello` prints the full `cc1`, `as`, and `collect2`/`ld` command lines.

---

## 4. Look inside

```bash
file hello
readelf -h hello
objdump -d hello | sed -n '/<main>:/,+20p'
```

You should see `main` load `0x...(%rip)` (the string), call `puts` (the compiler turned `printf` with a constant string and newline into `puts`), and return 0.

```asm
0000000000001149 <main>:
    1149:  f3 0f 1e fa           endbr64
    114d:  48 8d 05 b0 0e 00 00  lea    0xeb0(%rip),%rax
    1154:  48 89 c7              mov    %rax,%rdi
    1157:  e8 f4 fe ff ff        call   1050 <puts@plt>
    115c:  b8 00 00 00 00        mov    $0x0,%eax
    1161:  c3                    ret
```

`endbr64` is the CET (Control-flow Enforcement Technology) landing pad. `puts@plt` goes through the Procedure Linkage Table — see [[02-ELF-and-Linking]].

---

## 5. Make it a Makefile

```make
CC      := gcc
CFLAGS  := -std=c17 -Wall -Wextra -Wpedantic -O2 -g
TARGET  := hello

all: $(TARGET)

$(TARGET): hello.c
	$(CC) $(CFLAGS) $< -o $@

clean:
	rm -f $(TARGET)

.PHONY: all clean
```

> [!warning] Recipes need a real TAB
> Make's recipe lines start with a tab character, not spaces.

---

## 6. Debug it

```bash
gcc -g -O0 hello.c -o hello
gdb ./hello
(gdb) break main
(gdb) run
(gdb) next
(gdb) info registers
(gdb) disassemble /m main
(gdb) quit
```

Or use `strace` to watch the syscalls:

```bash
strace -f ./hello
```

Look for `write(1, "hello, machine\n", 15) = 15` and `exit_group(0)`.

---

## 7. Common first errors

| Error | Cause |
|---|---|
| `undefined reference to 'printf'` | forgot `#include <stdio.h>` or link order |
| `expected ';'` | missing semicolon on the previous line |
| `implicit declaration of function` | missing prototype (C99+ warning/error) |
| `Segmentation fault` | dereferenced bad pointer, or `scanf("%d", x)` instead of `&x` |
| `warning: unused variable` | remove it or use `(void)var;` |

> [!warning] Always compile with warnings on
> `-Wall -Wextra` catches the majority of beginner bugs. Add `-Werror` in CI.

---

## 8. Exercises

1. Print your name, the size of an `int`, and the value of `__STDC_VERSION__`.
2. Compile with `-O0` and `-O2`; diff the assembly.
3. Run under `strace`; identify every syscall.
4. Break it: call `printf` without including `stdio.h`; read the diagnostic.
5. Use `gdb` to print the value of `argc` and `argv[0]` in `main(int argc, char **argv)`.

---

Next: [[02-Types-and-Representation]] · Back: [[C-MOC]]
