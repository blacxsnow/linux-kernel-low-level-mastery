---
title: Kernel Modules
tags: [kernel, modules, kbuild]
status: evergreen
---

# 🧩 Kernel Modules

> [!abstract] The one idea
> A module is an **ELF object** loaded into kernel address space at runtime. It can use only symbols the kernel exports, must match the kernel version, and runs with full privilege.

---

## 1. A minimal module

```c
// SPDX-License-Identifier: GPL-2.0
#include <linux/module.h>
#include <linux/init.h>

static int __init hello_init(void)
{
	pr_info("hello, kernel\n");
	return 0;
}

static void __exit hello_exit(void)
{
	pr_info("goodbye, kernel\n");
}

module_init(hello_init);
module_exit(hello_exit);

MODULE_LICENSE("GPL");
MODULE_AUTHOR("You");
MODULE_DESCRIPTION("Minimal module");
MODULE_VERSION("0.1");
```

`Makefile`:

```make
obj-m += hello.o
KDIR ?= /lib/modules/$(shell uname -r)/build
all:
	$(MAKE) -C $(KDIR) M=$(PWD) modules
clean:
	$(MAKE) -C $(KDIR) M=$(PWD) clean
```

Build, load, inspect:

```bash
make
sudo insmod hello.ko
dmesg | tail
lsmod | grep hello
modinfo hello.ko
sudo rmmod hello
```

---

## 2. What the loader does

`load_module()` (`kernel/module/main.c:3433`):

1. Copy the module into kernel memory.
2. Verify the ELF format and sections.
3. Check **vermagic** (kernel version, SMP, preempt, module layout).
4. Check signature (if enforced).
5. Resolve symbols against `__ksymtab` (exported symbols).
6. Allocate memory for sections, apply relocations.
7. Run `module_init` (or `init_module`).
8. Link into the module list.

Unload runs `module_exit`, then frees memory after a grace period (RCU) and checks refcounts.

---

## 3. Symbol exports

Only symbols marked `EXPORT_SYMBOL` are visible:

```c
EXPORT_SYMBOL(my_function);
EXPORT_SYMBOL_GPL(my_gpl_function);   /* GPL-only */
```

`Module.symvers` records CRCs so mismatched prototypes are caught.

> [!warning] Don't rely on non-exported symbols
> They may change or disappear. If you need one, upstream the export or rethink the design.

---

## 4. Module parameters

```c
static int count = 1;
module_param(count, int, 0644);
MODULE_PARM_DESC(count, "Number of devices");

static char *name = "foo";
module_param(name, charp, 0644);
```

Visible at `/sys/module/hello/parameters/count`. Can be set at load: `insmod hello.ko count=4`.

---

## 5. License and taint

```c
MODULE_LICENSE("GPL");
```

| License | Effect |
|---|---|
| `GPL` / `GPL v2` | access to GPL-only symbols |
| `Dual BSD/GPL` | same, dual-licensed |
| `Proprietary` | taints kernel, no GPL symbols |

Taint flags: `P` proprietary, `E` unsigned, `O` out-of-tree, `F` forced. Check `cat /proc/sys/kernel/tainted`.

---

## 6. Module signing

```bash
scripts/sign-file sha256 privkey.pem cert.pem hello.ko
```

`CONFIG_MODULE_SIG_FORCE` refuses unsigned modules. Secure Boot requires signed modules.

---

## 7. Module refcounts

```c
try_module_get(THIS_MODULE);
module_put(THIS_MODULE);
```

The kernel won't unload a module in use (`rmmod` returns `EBUSY`). `MODULE_SOFTDEP` declares dependencies; `depmod` builds `modules.dep`.

---

## 8. Initcall vs module_init

| Context | Macro | Runs |
|---|---|---|
| built-in | `module_init` → `device_initcall` | at boot |
| module | `module_init` | at load |
| exit | `module_exit` | at unload/shutdown |

`__init` marks code freed after boot; `__exit` is discarded for built-ins.

---

## 9. Modules and namespaces

Modules live in the **initial** user namespace and are global (not namespaced). Loading requires `CAP_SYS_MODULE`. This is why containers usually cannot load modules.

---

## 10. Common module APIs

| API | Use |
|---|---|
| `printk` / `pr_*` | logging |
| `kmalloc` / `kfree` | memory |
| `copy_from_user` | user data |
| `register_chrdev` / `cdev` | char device |
| `request_irq` | interrupts |
| `platform_driver_register` | platform device |
| `pci_register_driver` | PCI |
| `misc_register` | simple char device |
| `debugfs_create_*` | debug interface |
| `sysfs_create_*` | sysfs attributes |
| `IS_ERR` / `PTR_ERR` | error pointers |

---

## 11. Debugging modules

```bash
dmesg -w
cat /proc/kallsyms | grep my_symbol
cat /sys/module/hello/sections/.text
sudo cat /proc/modules
sudo bpftrace -e 'kprobe:my_function { ... }'
```

KASAN/KCSAN catch memory and race bugs. `CONFIG_DEBUG_KMEMLEAK` finds leaks.

---

## 12. Exercises

1. Build and load the hello module.
2. Add parameters and a sysfs attribute.
3. Export a symbol and call it from another module.
4. Trigger a taint with a proprietary license; observe.
5. Sign a module and enable `MODULE_SIG_FORCE` in a VM.
6. Read `load_module` and list the validation steps.

---

Next: [[13-Device-Drivers]] · Back: [[Kernel-MOC]]
