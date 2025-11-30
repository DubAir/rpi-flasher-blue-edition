# Quick Start Guide - Virtual Testing

## Overview

This guide walks you through setting up a virtual testing environment for the Pi5 Boot Manager without risking your NVMe drive.

---

## Prerequisites

```bash
# Ubuntu/Debian
sudo apt-get install -y \
  build-essential \
  cmake \
  qt6-base-dev \
  qt6-tools-dev \
  libparted-dev \
  e2fsprogs \
  dosfstools

# Make scripts executable
chmod +x testing/setup_virtual_env.sh
chmod +x testing/test_virtual_env.sh
```

---

## Step 1: Build the Application

✅ **Already done!** Your application compiled successfully.

Verify the binary exists:
```bash
ls -lh build/pi5-boot-manager
```

Expected output:
```
-rwxr-xr-x 1 user user 2.5M Nov 10 12:00 build/pi5-boot-manager
```

---

## Step 2: Create Virtual Testing Environment

Set up a 2GB virtual disk with 4 partitions simulating an NVMe drive:

```bash
cd pi5-boot-manager

# Create virtual environment (requires sudo)
sudo testing/setup_virtual_env.sh

# Output will show:
# [SUCCESS] Virtual testing environment setup complete!
# Location: ./venv_disks/
# Mounted Partitions:
#   p1 (EFI):       /boot/ - empty
#   p2 (Raspberry): /boot/ with vmlinuz, initramfs, os-release
#   p3 (Ubuntu):    /boot/ with vmlinuz, initrd.img, os-release, grub.cfg
#   p4 (Custom):    /boot/ with kernel, initramfs, os-release
```

**What was created:**
- `venv_disks/disk.img` - 2GB virtual disk image
- 4 partitions with simulated OS installations
- Mock kernel and initramfs files for testing
- os-release files for OS detection

---

## Step 3: Verify Virtual Environment

```bash
# Check the setup
testing/test_virtual_env.sh

# Or with verbose output
testing/test_virtual_env.sh --verbose
```

Expected output:
```
[INFO] Starting Pi5 Boot Manager virtual environment tests...
[SUCCESS] Virtual environment exists
[SUCCESS] Executable exists
[SUCCESS] Partitions verified
[SUCCESS] Partition contents verified
[INFO] Testing partition scanner logic...
[SUCCESS] Partition scanner executed
[SUCCESS] OS list JSON generated
```

---

## Step 4: Test the Boot Manager

### Option A: Text Mode (Recommended for first test)

```bash
# Run in text mode (non-blocking)
sudo build/pi5-boot-manager --text

# Expected output:
# Select OS to boot:
# 1. Raspberry Pi OS     (partition 2)
# 2. Ubuntu 24.04 LTS    (partition 3)
# 3. Custom Test OS      (partition 4)
#
# Selection: [Waits for input]
```

### Option B: GUI Mode (If X11/Wayland available)

```bash
# Run GUI mode
sudo build/pi5-boot-manager

# GUI window should show:
# - List of detected OS
# - Details for selected OS
# - Boot button (simulated)
```

---

## Step 5: Understanding Virtual Disk Structure

```
Virtual Disk Layout:
┌────────────────────────────────────┐
│ Partition 1 (EFI)                  │ 256 MB
│ /dev/loop0p1 - vfat                │
├────────────────────────────────────┤
│ Partition 2 (Raspberry Pi OS)       │ 512 MB
│ /dev/loop0p2 - vfat                │
│ Contains: vmlinuz, initramfs       │
├────────────────────────────────────┤
│ Partition 3 (Ubuntu)                │ 600 MB
│ /dev/loop0p3 - ext4                │
│ Contains: vmlinuz, initrd.img       │
├────────────────────────────────────┤
│ Partition 4 (Custom OS)             │ ~500 MB
│ /dev/loop0p4 - ext4                │
│ Contains: kernel, initramfs        │
└────────────────────────────────────┘
```

**Access mounted partitions:**
```bash
# View mounted locations
ls -la venv_disks/mnt/

# p1 - EFI partition
ls venv_disks/mnt/p1/

# p2 - Raspberry Pi OS
ls venv_disks/mnt/p2/
cat venv_disks/mnt/p2/os-release

# p3 - Ubuntu
ls venv_disks/mnt/p3/
cat venv_disks/mnt/p3/os-release

# p4 - Custom OS
ls venv_disks/mnt/p4/
cat venv_disks/mnt/p4/os-release
```

---

## Step 6: Test Specific Scenarios

### Scenario 1: Verify Partition Detection

```bash
# Check what the partition scanner finds
cat venv_disks/os_list.json | python3 -m json.tool

# Expected output:
{
  "operatingSystems": [
    {
      "name": "Raspberry Pi OS",
      "device": "/dev/loop0p2",
      "kernel": "/boot/vmlinuz-raspi",
      "initramfs": "/boot/initramfs-raspi",
      "bootable": true
    },
    ...
  ]
}
```

### Scenario 2: Test OS Detection Logic

```bash
# Manually read os-release from virtual partition
cat venv_disks/mnt/p2/os-release
cat venv_disks/mnt/p3/os-release

# Boot manager should parse these and display OS names
```

### Scenario 3: Simulate Kernel Boot Parameters

```bash
# View what kernel/initramfs the app would use
echo "Raspberry Pi OS would boot with:"
echo "  Kernel: $(cat venv_disks/mnt/p2/vmlinuz-raspi | head -c 50)..."
echo "  Initramfs: $(cat venv_disks/mnt/p2/initramfs-raspi | head -c 50)..."
```

---

## Step 7: Add Your Own OS to Virtual Environment

Want to test with a different OS configuration?

```bash
# Create a new partition (p5)
# 1. Unmount current setup:
sudo testing/setup_virtual_env.sh --cleanup

# 2. Modify setup_virtual_env.sh to add more partitions
# 3. Regenerate environment:
sudo testing/setup_virtual_env.sh

# 4. Add your OS structure to a partition:
sudo mkdir -p venv_disks/mnt/p5/boot
sudo cp /path/to/kernel venv_disks/mnt/p5/boot/vmlinuz
sudo cp /path/to/initramfs venv_disks/mnt/p5/boot/initramfs
sudo bash -c 'cat > venv_disks/mnt/p5/os-release' << 'EOF'
NAME="My Custom OS"
VERSION="1.0"
ID=custom
EOF

# 5. Re-run boot manager to detect new OS
sudo build/pi5-boot-manager
```

---

## Step 8: Cleanup

When done testing, remove the virtual environment:

```bash
# Clean up all virtual resources
sudo testing/setup_virtual_env.sh --cleanup

# Verify cleanup:
ls venv_disks/
# Should be empty or not exist

# Check loop devices:
losetup -a
# Should show no remaining attachments
```

---

## Troubleshooting

### Problem: "Loop device not found"

```bash
# Solution: Manually attach loop device
sudo losetup -f venv_disks/disk.img
sudo losetup -a  # Verify attachment
sudo testing/test_virtual_env.sh --verbose
```

### Problem: "Permission denied" when mounting

```bash
# Solution: Ensure you're using sudo
sudo testing/setup_virtual_env.sh
sudo build/pi5-boot-manager
```

### Problem: "Partition not recognized"

```bash
# Solution: Reload partition table
sudo partprobe $(cat venv_disks/loop_device)
sleep 2
sudo testing/test_virtual_env.sh --verbose
```

### Problem: GUI doesn't launch

```bash
# Solution: Check for display
echo $DISPLAY           # Should not be empty
echo $WAYLAND_DISPLAY   # Or check this

# If no display, use text mode instead:
sudo build/pi5-boot-manager --text
```

---

## Next Steps

### 1. Test with Real NVMe Drive

Once virtual testing is successful:

```bash
# On Raspberry Pi 5:
sudo build/pi5-boot-manager

# Verify:
# - All NVMe partitions detected
# - OS list shows actual installations
# - Boot selection works
```

### 2. Integration with RPi Imager

See: `docs/RPI_IMAGER_INTEGRATION.md` for detailed plan on:
- Modifying RPi Imager UI
- Partition-selective flashing
- Multi-boot setup from single tool

### 3. Enhance Boot Manager

Consider adding:
- Persistent boot history
- Custom boot parameters per OS
- Network boot options
- Secure boot support

---

## Architecture Reference

```
Pi5 Boot Manager
├── Partition Detection
│   ├── enumerate_partitions() [lsblk/proc]
│   └── scan_partition() [mount, /boot, os-release]
│
├── OS Detection
│   ├── Find kernel/initramfs
│   └── Read OS name from os-release
│
├── GUI/TUI Interface
│   ├── Display detected OS list
│   ├── Allow user selection
│   └── Generate boot command
│
└── JSON Configuration
    └── Store detected OS for boot manager
```

---

## File Organization

```
pi5-boot-manager/
├── build/
│   └── pi5-boot-manager (compiled binary) ← Run this
├── testing/
│   ├── setup_virtual_env.sh      ← Create virtual disk
│   └── test_virtual_env.sh       ← Verify setup
├── venv_disks/                   ← Virtual environment (created by script)
│   ├── disk.img                  ← 2GB disk image
│   ├── loop_device               ← Loop device path
│   └── mnt/
│       ├── p1/ (EFI)
│       ├── p2/ (Raspberry Pi OS)
│       ├── p3/ (Ubuntu)
│       └── p4/ (Custom OS)
└── docs/
    ├── RPI_IMAGER_INTEGRATION.md ← Next phase
    └── ...
```

---

## Quick Reference Commands

| Task | Command |
|------|---------|
| Build app | `cd build && cmake .. && make` |
| Create venv | `sudo testing/setup_virtual_env.sh` |
| Test venv | `testing/test_virtual_env.sh --verbose` |
| Run text mode | `sudo build/pi5-boot-manager --text` |
| Run GUI mode | `sudo build/pi5-boot-manager` |
| View JSON output | `cat venv_disks/os_list.json \| python3 -m json.tool` |
| Cleanup | `sudo testing/setup_virtual_env.sh --cleanup` |
| Check loop devices | `losetup -a` |

---

## Success Indicators

✅ Application compiles without errors  
✅ Virtual environment creates 4 partitions  
✅ Boot manager detects all 3 OS  
✅ JSON output shows correct paths  
✅ Text mode displays OS menu  
✅ GUI loads with OS list  
✅ Cleanup removes all artifacts  

Once all these pass, you're ready to test on real hardware! 🎉

