# PRS-T1 USB Problem Technical Analysis

## Hardware Overview

```
Sony PRS-T1 (PRST1)
├── SoC: Freescale i.MX508 (ARM Cortex-A8 @ 800MHz)
├── RAM: 256MB
├── Storage: 2GB internal NAND
├── Display: 6" E-Ink Pearl (800x600)
└── USB: OTG via Freescale ARC USB controller
```

## USB Driver Stack

```
User Space
    │
    ▼
┌─────────────────┐
│    switcher     │  /system/bin/switcher - manages USB modes
└────────┬────────┘
         │
Kernel Space
         │
    ▼────┴────▼
┌─────────────────┐
│   g_android.ko  │  Composite USB gadget (MTP, MSC, ADB)
└────────┬────────┘
         │
┌─────────────────┐
│  arcotg_udc.ko  │  Freescale ARC OTG USB Device Controller
└────────┬────────┘
         │
    Hardware
```

## The Problem

### Symptom
Device freezes when USB cable connected. No mass storage, no charging.

### Root Cause
Kernel module version mismatch (modversions CRC).

The Linux kernel uses CONFIG_MODVERSIONS to track ABI compatibility.
Each exported symbol gets a CRC checksum. When loading a module,
the kernel verifies CRCs match.

```
g_android.ko in ramdisk:    CRC mismatch with kernel
g_android.ko in 1.0.05:     CRC matches kernel
```

### How It Happened
1. Ramdisk was created with one kernel build
2. Running kernel is from a different build
3. Symbol versions don't match
4. Module loads but causes instability

## Module Loading Order

```
Boot sequence:
1. Bootloader loads kernel + ramdisk
2. Kernel mounts ramdisk as /
3. init.rc runs init scripts
4. firewall.sh executes (iptables setup)
5. switcher daemon starts
6. switcher loads USB modules from /lib/modules/

Module search path:
/lib/modules/2.6.35.3/    <- ramdisk (checked first)
/system/lib/modules/      <- system partition (checked second)
```

The broken `g_android.ko` lives in ramdisk, which is loaded first.

## The Fix

### Why firewall.sh?
- Runs early in boot (before switcher)
- Has write access to ramdisk (mounted rw at this point)
- Executes on every boot
- Survives system updates that don't touch ramdisk

### The Code
```sh
# Add to /system/etc/firewall.sh (before iptables rules):
busybox cp /system/lib/modules/g_android.ko \
           /lib/modules/2.6.35.3/kernel/drivers/usb/gadget/g_android.ko
```

### Why It Works
1. firewall.sh copies correct module to ramdisk location
2. When switcher tries to load g_android.ko, it finds the correct one
3. Module loads successfully, USB works

## Module Details

### g_android.ko (USB Gadget)
Composite USB gadget driver providing:
- Mass Storage Class (MSC) - file transfer
- Media Transfer Protocol (MTP) - optional
- Android Debug Bridge (ADB) - debugging

### arcotg_udc.ko (USB Device Controller)
Low-level driver for Freescale ARC OTG USB controller.
Handles actual USB hardware communication.

## Diagnostic Commands

```sh
# Check loaded modules
lsmod | busybox grep android

# Check module info
busybox modinfo /lib/modules/2.6.35.3/kernel/drivers/usb/gadget/g_android.ko

# Check kernel log for USB errors
dmesg | busybox grep -i usb

# Check switcher status
ps | busybox grep switcher

# USB gadget sysfs
ls /sys/class/android_usb/
cat /sys/class/android_usb/android0/functions
```

## Alternative Solutions

### 1. Rebuild ramdisk (Complex)
- Extract ramdisk from boot partition
- Replace g_android.ko
- Repack and flash

### 2. FTDI recovery (Last resort)
- Connect via FTDI serial adapter
- Boot to recovery
- Flash corrected firmware

### 3. firewall.sh patch (This solution)
- Simple one-line addition
- No firmware modification
- Survives reboots
