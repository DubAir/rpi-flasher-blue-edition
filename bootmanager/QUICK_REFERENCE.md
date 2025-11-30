#!/usr/bin/env bash
# Quick Reference Card - Pi5 Boot Manager Testing
# Copy & paste these commands to get started immediately

################################################################################
# PHASE 2: VIRTUAL ENVIRONMENT TESTING - QUICK START
################################################################################

# === STEP 1: CREATE VIRTUAL ENVIRONMENT ===
# Takes ~5 minutes, creates 2GB virtual disk with 4 simulated OS partitions

cd ~/vscode-projects/pi5-boot-manager
sudo testing/setup_virtual_env.sh


# === STEP 2: VERIFY SETUP ===
# Takes ~2 minutes, checks that all partitions are mounted and accessible

testing/test_virtual_env.sh --verbose


# === STEP 3: TEST TEXT MODE ===
# Takes ~5 minutes, shows boot menu with detected OS

sudo build/pi5-boot-manager --text


# === OPTIONAL: TEST GUI MODE ===
# Only if you have X11/Wayland display available

sudo build/pi5-boot-manager


# === BONUS: INSPECT GENERATED JSON ===
# View the OS list that boot manager detected

cat venv_disks/os_list.json | python3 -m json.tool


# === CLEANUP WHEN DONE ===
# Removes virtual disk and all temporary files

sudo testing/setup_virtual_env.sh --cleanup


################################################################################
# WHAT SHOULD HAPPEN
################################################################################

# Step 1 Output:
#   [SUCCESS] Virtual testing environment setup complete!
#   Location: ./venv_disks/
#   Mounted Partitions:
#     p1 (EFI):       256 MB
#     p2 (Raspberry): 512 MB with vmlinuz, initramfs
#     p3 (Ubuntu):    600 MB with vmlinuz, initrd.img
#     p4 (Custom):    500 MB with kernel, initramfs

# Step 2 Output:
#   [SUCCESS] Virtual environment exists
#   [SUCCESS] Executable exists
#   [SUCCESS] Partitions verified
#   [SUCCESS] Partition contents verified
#   [SUCCESS] OS list JSON generated
#   ✅ All tests completed

# Step 3 Output:
#   Select OS to boot:
#   1. Raspberry Pi OS     (/dev/loop0p2)
#   2. Ubuntu 24.04 LTS    (/dev/loop0p3)
#   3. Custom Test OS      (/dev/loop0p4)
#   Selection: [user enters number]


################################################################################
# TOTAL TIME: ~12 MINUTES
################################################################################
# 5 min - Create virtual disk
# 2 min - Verify setup
# 5 min - Test application
# ────────
# 12 min total

# After successful testing, you're ready to proceed to:
# Phase 3: RPi Imager Integration (see: docs/RPI_IMAGER_INTEGRATION.md)


################################################################################
# HELPFUL COMMANDS
################################################################################

# View all test files and scripts
ls -la testing/

# View all documentation
ls -la *.md docs/*.md

# Check if loop devices are attached
losetup -a

# View mounted virtual partitions
mount | grep venv_disks

# Manually inspect partition contents
cat venv_disks/mnt/p2/os-release    # Raspberry Pi OS
cat venv_disks/mnt/p3/os-release    # Ubuntu
cat venv_disks/mnt/p4/os-release    # Custom

# View JSON in pretty format
cat venv_disks/os_list.json | python3 -m json.tool

# Check application binary size and date
ls -lh build/pi5-boot-manager


################################################################################
# TROUBLESHOOTING QUICK FIXES
################################################################################

# Problem: "Permission denied"
# Fix: Make sure you're using sudo
sudo testing/setup_virtual_env.sh

# Problem: "Loop device not found"
# Fix: Check if already attached, reattach if needed
losetup -a
sudo losetup -f venv_disks/disk.img

# Problem: Partitions not showing up
# Fix: Cleanup and start over
sudo testing/setup_virtual_env.sh --cleanup
sudo testing/setup_virtual_env.sh

# Problem: "GUI not available"
# Fix: Use text mode instead
sudo build/pi5-boot-manager --text

# Problem: Want to manually inspect virtual disk
# Fix: Look at mounted partitions
ls venv_disks/mnt/p2/
ls venv_disks/mnt/p3/
ls venv_disks/mnt/p4/


################################################################################
# WHAT EACH SCRIPT DOES
################################################################################

# setup_virtual_env.sh:
#   • Creates sparse 2GB disk image
#   • Attaches to loop device
#   • Creates 4 partitions
#   • Formats filesystems (vfat, ext4)
#   • Mounts all partitions
#   • Creates mock OS structures (kernel, initramfs, os-release files)
#   • Completely safe - isolated in venv_disks/

# test_virtual_env.sh:
#   • Checks virtual environment exists
#   • Verifies executable compiled
#   • Validates all partitions mounted
#   • Checks partition contents present
#   • Runs partition scanner test
#   • Shows what was detected

# pi5-boot-manager (binary):
#   • Detects all partitions
#   • Scans each partition for /boot
#   • Identifies OS from /etc/os-release
#   • Generates os_list.json
#   • Shows GUI or text menu for user selection


################################################################################
# DOCUMENTATION QUICK LINKS
################################################################################

START HERE:
  • VIRTUAL_TESTING_QUICKSTART.md      - Testing guide with all details
  • TESTING_READY.md                   - Quick summary of what to do
  • STATUS_REPORT.md                   - Complete status overview

TECHNICAL:
  • docs/ARCHITECTURE.md               - How everything works
  • docs/QT6_BUILD.md                 - Build troubleshooting
  • DEVELOPMENT_ROADMAP.md             - Full project plan

NEXT PHASE:
  • docs/RPI_IMAGER_INTEGRATION.md    - RPi Imager modifications (detailed)


################################################################################
# SUCCESS INDICATORS (YOU'LL SEE THESE)
################################################################################

✅ Virtual disk created: venv_disks/disk.img exists (2GB)
✅ Partitions mounted: venv_disks/mnt/{p1,p2,p3,p4} exist
✅ OS detected: oslist.json shows 3-4 OS entries
✅ Text menu works: Application shows "Select OS to boot:"
✅ JSON valid: Can parse with: cat venv_disks/os_list.json | python3 -m json.tool

If all these pass, you're ready for Phase 3! 🎉


################################################################################
# NEXT STEPS AFTER TESTING
################################################################################

Once virtual environment testing is successful:

1. Read: docs/RPI_IMAGER_INTEGRATION.md
   └─ Understand the design for RPi Imager modifications

2. Clone RPi Imager repository:
   $ git clone https://github.com/raspberrypi/rpi-imager.git

3. Study RPi Imager source:
   └─ Understand partition detection and image writing logic

4. Plan PartitionDetector class:
   └─ Design new component for partition analysis

5. Prepare to modify UI:
   └─ Design partition selection widget

Your journey to multi-boot Raspberry Pi 5 starts now! 🚀


################################################################################
# PROJECT STRUCTURE REMINDER
################################################################################

pi5-boot-manager/
├── build/pi5-boot-manager           # ← This is what you'll run
├── testing/
│   ├── setup_virtual_env.sh        # ← Run this first
│   └── test_virtual_env.sh         # ← Then this
├── venv_disks/                     # ← Created by setup script
│   └── mnt/{p1,p2,p3,p4}          # ← Mounted partitions
├── docs/
│   ├── ARCHITECTURE.md
│   ├── QT6_BUILD.md
│   └── RPI_IMAGER_INTEGRATION.md   # ← Read after testing
├── src/                            # ← C++ implementation
├── include/                        # ← Headers
└── config/                         # ← Configuration files

Good luck! 🚀
