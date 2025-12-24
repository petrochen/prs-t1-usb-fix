# Installation Guide

## Prerequisites

- Sony PRS-T1 with Terminal Emulator installed
- microSD card
- Working USB (for initial file copy) OR ADB access

## Method 1: Via SD Card + Terminal Emulator

### Step 1: Prepare SD Card

Copy files to SD card:
```
SD_CARD/
└── tools/
    ├── g_android.ko
    ├── arcotg_udc.ko
    └── firewall.sh
```

### Step 2: Install Modules

Insert SD card into PRS-T1, open Terminal Emulator:

```sh
# Remount system as writable
mount -o remount,rw /system

# Copy modules
busybox cp /mnt/extsd/tools/g_android.ko /system/lib/modules/
busybox cp /mnt/extsd/tools/arcotg_udc.ko /system/lib/modules/

# Set permissions
chmod 644 /system/lib/modules/g_android.ko
chmod 644 /system/lib/modules/arcotg_udc.ko
```

### Step 3: Apply Permanent Fix

```sh
# Backup original firewall.sh
busybox cp /system/etc/firewall.sh /mnt/extsd/tools/firewall_backup.sh

# Install patched version
busybox cp /mnt/extsd/tools/firewall.sh /system/etc/firewall.sh
chmod 755 /system/etc/firewall.sh
```

### Step 4: Reboot

```sh
reboot
```

After reboot, USB should work normally.

## Method 2: Via ADB

If you have ADB access:

```sh
# From computer
adb remount
adb push modules/g_android.ko /system/lib/modules/
adb push modules/arcotg_udc.ko /system/lib/modules/
adb push scripts/firewall.sh /system/etc/firewall.sh
adb shell chmod 644 /system/lib/modules/g_android.ko
adb shell chmod 644 /system/lib/modules/arcotg_udc.ko
adb shell chmod 755 /system/etc/firewall.sh
adb reboot
```

## Verification

After reboot, verify fix is working:

```sh
# Check module MD5 (should be 02e192341bfc48929a35e52322e37a7e)
busybox md5sum /lib/modules/2.6.35.3/kernel/drivers/usb/gadget/g_android.ko

# Check USB status
cat /sys/class/android_usb/android0/state
```

## Troubleshooting

### Device still freezes
- Check if firewall.sh was copied correctly
- Verify file permissions (755)
- Check dmesg for errors: `dmesg | busybox tail -50`

### Module not found errors
- Ensure busybox is available (type `busybox`)
- Check paths are correct
- Verify SD card is mounted at /mnt/extsd

### System partition read-only
```sh
mount -o remount,rw /system
```
If this fails, you may need root access.
