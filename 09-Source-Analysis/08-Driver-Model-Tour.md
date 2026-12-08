---
title: Driver Model Tour
tags: [source, drivers, device-model, probe]
status: evergreen
---

# 🔌 Driver Model Tour — 7.3.8

> [!abstract] Trace
> `insmod`/device discovery → bus match → `really_probe()` → driver `probe()` → resources via devres.

All line numbers from Linux 7.3.8.

---

## 1. The objects

| Object | Header:line |
|---|---|
| `struct device` | `include/linux/device.h:708` |
| `struct device_driver` | `include/linux/device/driver.h:100` |
| `struct bus_type` | `include/linux/device/bus.h:81` |
| `struct platform_driver` | `include/linux/platform_device.h:278` |

```c
struct device {
    struct kobject kobj;
    struct device *parent;
    struct bus_type *bus;
    struct device_driver *driver;
    void *platform_data;
    struct device_node *of_node;
    dev_t devt;
    struct class *class;
    void (*release)(struct device *dev);
    /* ... */
};

struct device_driver {
    const char *name;
    struct bus_type *bus;
    struct module *owner;
    int (*probe)(struct device *dev);
    void (*remove)(struct device *dev);
    const struct of_device_id *of_match_table;
    /* ... */
};
```

---

## 2. Match and probe

`drivers/base/dd.c:653`:

```c
static int really_probe(struct device *dev, const struct device_driver *drv)
{
    int ret;

    dev->driver = drv;

    ret = call_driver_probe(dev, drv);   /* dd.c:622 */
    if (ret) {
        ...
        goto probe_failed;
    }

    ret = driver_sysfs_add(dev);
    ...
    return 0;

probe_failed:
    ...
}
```

`call_driver_probe()` invokes `drv->probe(dev)` (or the bus-specific probe). If it returns `-EPROBE_DEFER`, the device is put on a deferred list and retried later.

### Match

The bus compares device IDs with driver IDs:

| Bus | Match key |
|---|---|
| platform | name, `of_match_table`, ACPI |
| PCI | vendor/device/class |
| USB | VID/PID/class |
| I2C | address + `of_match` |
| SPI | modalias |

---

## 3. Platform driver

```c
static int my_probe(struct platform_device *pdev)
{
    struct resource *res;
    void __iomem *base;
    int irq;

    res = platform_get_resource(pdev, IORESOURCE_MEM, 0);
    base = devm_ioremap_resource(&pdev->dev, res);
    if (IS_ERR(base))
        return PTR_ERR(base);

    irq = platform_get_irq(pdev, 0);
    if (irq < 0)
        return irq;

    return devm_request_threaded_irq(&pdev->dev, irq, NULL,
                                     my_thread, IRQF_ONESHOT,
                                     "mydev", pdev);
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

`module_platform_driver()` expands to init/exit that register/unregister.

---

## 4. devres

`devm_*` resources are tied to the device lifetime:

```c
devm_kzalloc(&pdev->dev, size, GFP_KERNEL);
devm_ioremap_resource(&pdev->dev, res);
devm_request_irq(&pdev->dev, irq, handler, 0, "name", dev);
devm_clk_get(&pdev->dev, "core");
devm_regulator_get(&pdev->dev, "vcc");
```

On unbind or probe failure, the kernel calls the matching release functions in reverse order. This is RAII for drivers and removes most `goto err_*` boilerplate.

Implementation: `drivers/base/devres.c`.

---

## 5. Char devices

```c
static const struct file_operations my_fops = {
    .owner          = THIS_MODULE,
    .open           = my_open,
    .read           = my_read,
    .write          = my_write,
    .unlocked_ioctl = my_ioctl,
    .mmap           = my_mmap,
    .release        = my_release,
};

static struct miscdevice my_misc = {
    .minor = MISC_DYNAMIC_MINOR,
    .name  = "mydev",
    .fops  = &my_fops,
};
misc_register(&my_misc);
```

`misc_register` is the simplest way to get a char device. For many devices, use `alloc_chrdev_region` + `cdev_init` + `cdev_add` + a `class`.

---

## 6. sysfs and debugfs

```c
static ssize_t value_show(struct device *dev,
                          struct device_attribute *attr, char *buf)
{
    return sysfs_emit(buf, "%d\n", 42);
}
static DEVICE_ATTR_RO(value);
device_create_file(dev, &dev_attr_value);

debugfs_create_u32("counter", 0444, NULL, &counter);
```

Rules:
- sysfs: one value per file, stable ABI.
- debugfs: debugging only, no ABI guarantee.
- Use `sysfs_emit()` and `sysfs_emit_at()`.

---

## 7. DMA and IOMMU

```c
dma_addr_t dma;
void *cpu = dma_alloc_coherent(dev, size, &dma, GFP_KERNEL);
/* device DMA to dma, CPU reads cpu */
dma_free_coherent(dev, size, cpu, dma);

dma_map_single(dev, buf, len, DMA_TO_DEVICE);
dma_unmap_single(dev, dma, len, DMA_TO_DEVICE);
```

The IOMMU translates device addresses, providing isolation. `dma_set_mask()` negotiates address width.

---

## 8. Device tree and ACPI

- **DT**: `compatible`, `reg`, `interrupts`, `clocks`, `phys`.
- **ACPI**: `_HID`, `_CRS`, `_DSD`.
- `of_*` and `acpi_*` APIs read properties.

```bash
ls /sys/firmware/devicetree/base
cat /proc/device-tree/model
```

---

## 9. Driver lifecycle

```mermaid
stateDiagram-v2
    [*] --> Registered: module_init
    Registered --> Matched: bus match
    Matched --> Probed: probe()
    Probed --> Bound: success
    Bound --> Unbound: remove()
    Unbound --> [*]: module_exit
    Matched --> Deferred: -EPROBE_DEFER
    Deferred --> Matched: retry
```

---

## 10. Verify

```bash
ls /sys/bus/platform/drivers/
cat /sys/bus/platform/devices/*/driver
dmesg | grep -i probe
sudo bpftrace -e 'kprobe:really_probe { printf("%s\n", str(arg1->init_name)); }'
```

---

## 11. What to notice

1. **Bus + device + driver** is the whole model.
2. `probe()` is where hardware init happens.
3. `-EPROBE_DEFER` handles dependency ordering.
4. **devres** is automatic cleanup.
5. **sysfs** is the userspace ABI; debugfs is not.

---

Next: [[09-Rust-and-BPF-in-7.3]] · Back: [[Source-Analysis-MOC]]
