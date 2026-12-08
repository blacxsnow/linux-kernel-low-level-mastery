---
title: Lab 08 — Kernel Module Hello
tags: [lab, kernel, module, kbuild]
status: evergreen
difficulty: intermediate
time: 90 min
---

# 🧪 Lab 08 — Kernel Module Hello

> [!danger] Do this in a VM
> A bug in a kernel module can crash or corrupt the machine. Use QEMU/VirtualBox or a disposable VM. Never on your daily driver.

**Theory:** [[12-Kernel-Modules]], [[13-Device-Drivers]], [[02-Building-and-Configuring]]

---

## Step 1 — Prepare the VM

```bash
uname -r
sudo dnf install kernel-devel kernel-headers gcc make
# or: sudo apt install linux-headers-$(uname -r) build-essential
ls /lib/modules/$(uname -r)/build
```

## Step 2 — Write the module

```c
// SPDX-License-Identifier: GPL-2.0
#include <linux/module.h>
#include <linux/init.h>
#include <linux/kernel.h>

static int count = 1;
module_param(count, int, 0644);
MODULE_PARM_DESC(count, "How many greetings");

static int __init hello_init(void)
{
	int i;

	for (i = 0; i < count; i++)
		pr_info("hello, kernel (%d/%d)\n", i + 1, count);

	return 0;
}

static void __exit hello_exit(void)
{
	pr_info("goodbye, kernel\n");
}

module_init(hello_init);
module_exit(hello_exit);

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Your Name");
MODULE_DESCRIPTION("Minimal hello module");
MODULE_VERSION("1.0");
```

## Step 3 — Build

```make
obj-m += hello.o
KDIR ?= /lib/modules/$(shell uname -r)/build
PWD  := $(shell pwd)

all:
	$(MAKE) -C $(KDIR) M=$(PWD) modules
clean:
	$(MAKE) -C $(KDIR) M=$(PWD) clean
```

```bash
make
modinfo hello.ko
```

**Question 1:** What is `vermagic`? Why must it match?

## Step 4 — Load

```bash
sudo insmod hello.ko count=3
dmesg | tail -5
lsmod | grep hello
cat /sys/module/hello/parameters/count
```

**Question 2:** Why does `pr_info` not need a newline at the start?

## Step 5 — Unload

```bash
sudo rmmod hello
dmesg | tail -2
```

**Question 3:** Why can `rmmod` fail with `EBUSY`?

## Step 6 — Add sysfs

```c
static ssize_t count_show(struct device *dev,
                          struct device_attribute *attr, char *buf)
{
	return sysfs_emit(buf, "%d\n", count);
}
static DEVICE_ATTR_RO(count);
```

(For a module without a device, use `module_param` or create a `kobject`; for a simple demo, `debugfs_create_u32` is easier.)

```c
static struct dentry *dir;
dir = debugfs_create_dir("hello", NULL);
debugfs_create_u32("count", 0444, dir, &count);
```

**Question 4:** Where does it appear under `/sys/kernel/debug`?

## Step 7 — Cause a controlled oops (optional, VM only)

```c
static int __init boom_init(void) { *(int *)0 = 1; return 0; }
```

Observe the oops, `RIP`, and stack trace. Reboot the VM.

**Question 5:** Which `pt_regs` fields identify the fault?

## Step 8 — Out-of-tree build with the kernel tree

```bash
make -C ~/src/linux-7.3.8 M=$PWD modules
```

If the running kernel differs, boot the built kernel in QEMU with this module.

---

## Deliverable

Module source, `dmesg` output, `modinfo`, and answers.

## Stretch

- Add a module parameter that changes behaviour at load.
- Add a `debugfs` counter incremented on read.
- Write a misc char device ([[13-Device-Drivers]]).
- Sign the module and enable `CONFIG_MODULE_SIG_FORCE` in a VM.

---

Next: [[Lab-09-Tracing-with-ftrace]]
