---
title: Device Drivers
tags: [kernel, drivers, device-model, probe]
status: evergreen
---

# 🔌 Device Drivers

> [!abstract] The one idea
> The Linux **device model** connects buses, devices, and drivers. A driver registers with a bus, the kernel matches it to a device, and `probe()` initialises hardware. Everything else is resource management.

---

## 1. The device model

```mermaid
flowchart TD
    BUS[bus_type] --> DEV[device]
    BUS --> DRV[device_driver]
    DEV -->|match| DRV
    DRV -->|probe| HW[hardware]
    DEV --> KOBJ[kobject → sysfs]
    DRV --> KOBJ
```

| Object | Represents |
|---|---|
| `struct bus_type` | PCI, USB, platform, I2C, SPI |
| `struct device` | a device instance |
| `struct device_driver` | a driver |
| `struct kobject` | sysfs object |
| `struct class` | device class (`/sys/class/...`) |

Matching uses IDs: PCI vendor/device, OF compatible strings, platform names, USB VID/PID, ACPI IDs.

---

## 2. Platform drivers

For memory-mapped devices described by device tree / ACPI:

```c
static int my_probe(struct platform_device *pdev)
{
    struct resource *res = platform_get_resource(pdev, IORESOURCE_MEM, 0);
    void __iomem *base = devm_ioremap_resource(&pdev->dev, res);
    int irq = platform_get_irq(pdev, 0);
    if (irq < 0) return irq;

    devm_request_threaded_irq(&pdev->dev, irq, NULL, my_thread,
                              IRQF_ONESHOT, "mydev", pdev);
    platform_set_drvdata(pdev, priv);
    return 0;
}

static const struct of_device_id my_of_match[] = {
    { .compatible = "vendor,mydevice" },
    { }
};
MODULE_DEVICE_TABLE(of, my_of_match);

static struct platform_driver my_driver = {
    .probe  = my_probe,
    .remove = my_remove,
    .driver = {
        .name = "mydevice",
        .of_match_table = my_of_match,
    },
};
module_platform_driver(my_driver);
```

`devm_*` resources are automatically freed on unbind — the driver equivalent of RAII.

---

## 3. Character devices

```c
static int my_open(struct inode *inode, struct file *file) { return 0; }
static ssize_t my_read(struct file *file, char __user *buf,
                       size_t n, loff_t *pos) { return 0; }
static long my_ioctl(struct file *file, unsigned int cmd, unsigned long arg) { return 0; }

static const struct file_operations my_fops = {
    .owner          = THIS_MODULE,
    .open           = my_open,
    .read           = my_read,
    .unlocked_ioctl = my_ioctl,
    .release        = my_release,
};

static struct miscdevice my_misc = {
    .minor = MISC_DYNAMIC_MINOR,
    .name  = "mydev",
    .fops  = &my_fops,
};
misc_register(&my_misc);
```

The device appears as `/dev/mydev`. `read`/`write`/`ioctl`/`mmap` are dispatched through `f_op`.

> [!warning] `__user` pointers
> Never dereference user buffers directly. Use `copy_to_user`/`copy_from_user` and validate `ioctl` numbers with `_IOC_TYPE`/`_IOC_NR`.

---

## 4. PCI drivers

```c
static int pci_probe(struct pci_dev *pdev, const struct pci_device_id *id)
{
    pci_enable_device(pdev);
    pci_request_regions(pdev, "mydrv");
    void __iomem *bar0 = pci_iomap(pdev, 0, 0);
    pci_set_master(pdev);
    /* DMA, IRQ */
    return 0;
}

static const struct pci_device_id ids[] = {
    { PCI_DEVICE(0x1234, 0x5678) },
    { }
};
MODULE_DEVICE_TABLE(pci, ids);

static struct pci_driver drv = {
    .name = "mydrv",
    .id_table = ids,
    .probe = pci_probe,
    .remove = pci_remove,
};
module_pci_driver(drv);
```

`lspci -nn`, `setpci`, `/sys/bus/pci/devices/`.

---

## 5. DMA

```c
dma_addr_t dma;
void *cpu = dma_alloc_coherent(dev, size, &dma, GFP_KERNEL);
/* device writes to dma; CPU reads cpu */
dma_free_coherent(dev, size, cpu, dma);

/* streaming */
dma_map_single(dev, buf, len, DMA_TO_DEVICE);
dma_unmap_single(dev, dma, len, DMA_TO_DEVICE);
```

Use `dma_alloc_coherent` for long-lived shared buffers, streaming maps for per-transfer. IOMMU provides isolation. Mind cache coherency and barriers.

---

## 6. Regmap and regmap-irq

Many devices expose register maps over I2C/SPI/MMIO. `regmap` abstracts read/write, caching, and endianness:

```c
struct regmap *map = devm_regmap_init_i2c(client, &config);
regmap_read(map, REG_STATUS, &val);
regmap_write(map, REG_CTRL, 1);
regmap_update_bits(map, REG_CTRL, BIT(0), BIT(0));
```

`regmap-irq` handles interrupt status/mask registers.

---

## 7. Device tree

ARM/RISC-V describe hardware in **DT**:

```dts
mydevice@10000000 {
    compatible = "vendor,mydevice";
    reg = <0x10000000 0x1000>;
    interrupts = <0 42 4>;
    clocks = <&clk 1>;
    status = "okay";
};
```

Compiled to `.dtb`, passed to the kernel. `of_*` APIs read properties.

---

## 8. sysfs and debugfs

```c
static ssize_t value_show(struct device *dev, struct device_attribute *a, char *buf)
{
    return sysfs_emit(buf, "%d\n", 42);
}
static DEVICE_ATTR_RO(value);
device_create_file(dev, &dev_attr_value);

debugfs_create_u32("counter", 0444, NULL, &counter);
```

`/sys` is ABI: one value per file, stable names. `debugfs` is for debugging (no ABI guarantee).

---

## 9. Power management

```c
static int my_suspend(struct device *dev) { /* save state */ return 0; }
static int my_resume(struct device *dev)  { /* restore */ return 0; }
static DEFINE_SIMPLE_DEV_PM_OPS(my_pm, my_suspend, my_resume);
```

Runtime PM: `pm_runtime_get_sync`, `pm_runtime_put_autosuspend`. Essential for mobile/embedded.

---

## 10. Driver checklist

- [ ] Use `devm_*` for resources
- [ ] Handle probe deferral (`-EPROBE_DEFER`)
- [ ] Validate all user input
- [ ] Use `copy_to/from_user`
- [ ] Request IRQ with the right flags
- [ ] Use DMA APIs, not physical addresses
- [ ] Add `MODULE_DEVICE_TABLE`
- [ ] Handle remove/unbind cleanly
- [ ] Add sysfs/debugfs only when needed
- [ ] Test with KASAN and lockdep
- [ ] Document the binding in `Documentation/devicetree/bindings/`
- [ ] Follow `Documentation/process/submitting-patches.rst`

---

## 11. Exercises

1. Write a misc char device with read/write/ioctl.
2. Add a sysfs attribute that reports a counter.
3. Write a platform driver matching a DT node.
4. Use `devm` everywhere and verify cleanup on unbind.
5. Trace `probe` with `bpftrace`.
6. Read `drivers/base/dd.c` and explain `really_probe`.

---

Next: [[14-Networking-Stack]] · Back: [[Kernel-MOC]]
