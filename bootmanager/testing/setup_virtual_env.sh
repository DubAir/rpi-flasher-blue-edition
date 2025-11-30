#!/bin/bash

################################################################################
# Pi5 Boot Manager - Virtual Testing Environment Setup
# 
# Creates loop-backed virtual disks with multiple partitions to simulate
# an NVMe drive with multiple OS installations for testing the boot manager.
#
# Usage: sudo ./setup_virtual_env.sh [--size 2G] [--cleanup]
#
################################################################################

set -e

# Configuration
VENV_DIR="${VENV_DIR:-.}/venv_disks"
DISK_SIZE="${DISK_SIZE:-2G}"
NUM_PARTITIONS=4
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

################################################################################
# Helper Functions
################################################################################

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

check_root() {
    if [[ $EUID -ne 0 ]]; then
        log_error "This script must be run as root (use: sudo ./setup_virtual_env.sh)"
        exit 1
    fi
}

################################################################################
# Cleanup Functions
################################################################################

cleanup_environment() {
    log_info "Cleaning up virtual testing environment..."
    
    # Find and umount all loop-backed filesystems
    for mount_point in $(mount | grep "$VENV_DIR" | awk '{print $3}' | sort -r); do
        log_info "Unmounting: $mount_point"
        umount "$mount_point" 2>/dev/null || true
    done
    
    # Detach all loop devices used by our disk image
    if [ -f "$VENV_DIR/disk.img" ]; then
        LOOP_DEVICE=$(losetup -a | grep "disk.img" | cut -d: -f1 | head -1)
        if [ -n "$LOOP_DEVICE" ]; then
            log_info "Detaching loop device: $LOOP_DEVICE"
            losetup -d "$LOOP_DEVICE" 2>/dev/null || true
        fi
    fi
    
    # Remove directory if empty
    if [ -d "$VENV_DIR" ] && [ -z "$(ls -A "$VENV_DIR")" ]; then
        rmdir "$VENV_DIR"
        log_success "Cleaned up directory: $VENV_DIR"
    fi
}

################################################################################
# Main Setup Functions
################################################################################

create_virtual_disk() {
    log_info "Creating virtual disk image: $VENV_DIR/disk.img (size: $DISK_SIZE)"
    
    mkdir -p "$VENV_DIR"
    
    # Create sparse disk image
    dd if=/dev/zero of="$VENV_DIR/disk.img" bs=1M count=0 seek=${DISK_SIZE%G}000 2>/dev/null
    log_success "Disk image created"
}

partition_virtual_disk() {
    log_info "Partitioning virtual disk..."
    
    # Attach to loop device
    LOOP_DEVICE=$(losetup -f)
    log_info "Using loop device: $LOOP_DEVICE"
    losetup "$LOOP_DEVICE" "$VENV_DIR/disk.img"
    
    # Create partition table and partitions using sfdisk
    # Partition layout:
    # Partition 1: 256MB - EFI (vfat)
    # Partition 2: 512MB - Raspberry Pi OS /boot (vfat)
    # Partition 3: 600MB - Ubuntu /boot (ext4)
    # Partition 4: Remaining - Data (ext4)
    
    sfdisk "$LOOP_DEVICE" <<EOF
# partition table of $LOOP_DEVICE
unit: sectors

${LOOP_DEVICE}p1 : start=     2048, size=  524288, Id=ef00, bootable
${LOOP_DEVICE}p2 : start=  526336, size= 1048576, Id=c, bootable
${LOOP_DEVICE}p3 : start= 1574912, size= 1228800, Id=83
${LOOP_DEVICE}p4 : start= 2803712, size=        0, Id=83
EOF
    
    log_success "Partitions created"
    
    # Save loop device for later use
    echo "$LOOP_DEVICE" > "$VENV_DIR/loop_device"
}

format_partitions() {
    log_info "Formatting partitions..."
    
    LOOP_DEVICE=$(cat "$VENV_DIR/loop_device")
    
    # Reload partition table
    partprobe "$LOOP_DEVICE" 2>/dev/null || true
    sleep 1
    
    # Format partitions
    log_info "Formatting ${LOOP_DEVICE}p1 as FAT32 (EFI)..."
    mkfs.vfat -F 32 "${LOOP_DEVICE}p1" > /dev/null 2>&1
    
    log_info "Formatting ${LOOP_DEVICE}p2 as FAT32 (Raspberry Pi OS boot)..."
    mkfs.vfat -F 32 "${LOOP_DEVICE}p2" > /dev/null 2>&1
    
    log_info "Formatting ${LOOP_DEVICE}p3 as ext4 (Ubuntu boot)..."
    mkfs.ext4 -F "${LOOP_DEVICE}p3" > /dev/null 2>&1
    
    log_info "Formatting ${LOOP_DEVICE}p4 as ext4 (Data)..."
    mkfs.ext4 -F "${LOOP_DEVICE}p4" > /dev/null 2>&1
    
    log_success "All partitions formatted"
}

mount_partitions() {
    log_info "Mounting partitions..."
    
    LOOP_DEVICE=$(cat "$VENV_DIR/loop_device")
    
    # Create mount points
    mkdir -p "$VENV_DIR/mnt"/{p1,p2,p3,p4}
    
    # Mount partitions
    mount "${LOOP_DEVICE}p1" "$VENV_DIR/mnt/p1"
    mount "${LOOP_DEVICE}p2" "$VENV_DIR/mnt/p2"
    mount "${LOOP_DEVICE}p3" "$VENV_DIR/mnt/p3"
    mount "${LOOP_DEVICE}p4" "$VENV_DIR/mnt/p4"
    
    log_success "Partitions mounted at $VENV_DIR/mnt/{p1,p2,p3,p4}"
}

create_os_structures() {
    log_info "Creating OS boot structures..."
    
    # Partition 1: EFI partition (leave mostly empty for now)
    mkdir -p "$VENV_DIR/mnt/p1/EFI/BOOT"
    echo "EFI Boot Partition" > "$VENV_DIR/mnt/p1/README.txt"
    
    # Partition 2: Raspberry Pi OS /boot
    log_info "Setting up Raspberry Pi OS on partition 2..."
    mkdir -p "$VENV_DIR/mnt/p2/boot"
    
    # Create mock kernel and initramfs
    echo "Raspberry Pi OS kernel binary" > "$VENV_DIR/mnt/p2/vmlinuz-raspi"
    echo "Raspberry Pi OS initramfs" > "$VENV_DIR/mnt/p2/initramfs-raspi"
    
    # Create os-release
    cat > "$VENV_DIR/mnt/p2/os-release" <<'OSREL'
NAME="Raspberry Pi OS"
VERSION="bookworm"
ID=raspberrypi
PRETTY_NAME="Raspberry Pi OS (bookworm)"
OSREL
    
    # Create device tree files (optional but realistic)
    mkdir -p "$VENV_DIR/mnt/p2/dtbs"
    echo "Device tree binary" > "$VENV_DIR/mnt/p2/dtbs/bcm2712-rpi-5-b.dtb"
    
    # Partition 3: Ubuntu /boot (ext4)
    log_info "Setting up Ubuntu on partition 3..."
    mkdir -p "$VENV_DIR/mnt/p3/boot"
    
    # Create mock kernel and initramfs
    echo "Ubuntu kernel binary" > "$VENV_DIR/mnt/p3/vmlinuz-ubuntu"
    echo "Ubuntu initramfs" > "$VENV_DIR/mnt/p3/initrd.img-ubuntu"
    
    # Create os-release
    cat > "$VENV_DIR/mnt/p3/os-release" <<'OSREL'
NAME="Ubuntu"
VERSION="24.04 LTS"
ID=ubuntu
PRETTY_NAME="Ubuntu 24.04 LTS"
OSREL
    
    # Create GRUB config for realism
    mkdir -p "$VENV_DIR/mnt/p3/boot/grub"
    echo "GRUB bootloader" > "$VENV_DIR/mnt/p3/boot/grub/grub.cfg"
    
    # Partition 4: Additional OS or data
    log_info "Setting up test data on partition 4..."
    mkdir -p "$VENV_DIR/mnt/p4/boot"
    
    echo "Custom OS kernel" > "$VENV_DIR/mnt/p4/kernel"
    echo "Custom OS initramfs" > "$VENV_DIR/mnt/p4/initramfs"
    
    cat > "$VENV_DIR/mnt/p4/os-release" <<'OSREL'
NAME="Custom Test OS"
VERSION="1.0"
ID=custom
PRETTY_NAME="Custom Test OS v1.0"
OSREL
    
    log_success "OS boot structures created"
}

sync_and_display_info() {
    log_info "Syncing filesystem..."
    sync
    
    log_success "Virtual testing environment setup complete!"
    
    echo ""
    echo -e "${BLUE}========== VIRTUAL ENVIRONMENT INFO ==========${NC}"
    echo "Location: $VENV_DIR/"
    echo "Disk Image: $VENV_DIR/disk.img"
    echo "Loop Device: $(cat "$VENV_DIR/loop_device")"
    echo ""
    echo "Mounted Partitions:"
    mount | grep "$VENV_DIR/mnt" | awk '{print "  "$3" - "$1" ("$5")"}'
    echo ""
    echo "Partition Contents:"
    echo "  p1 (EFI):       /boot/ - empty"
    echo "  p2 (Raspberry): /boot/ with vmlinuz, initramfs, os-release"
    echo "  p3 (Ubuntu):    /boot/ with vmlinuz, initrd.img, os-release, grub.cfg"
    echo "  p4 (Custom):    /boot/ with kernel, initramfs, os-release"
    echo ""
    echo -e "${YELLOW}To clean up later, run:${NC}"
    echo "  sudo ./setup_virtual_env.sh --cleanup"
    echo -e "${BLUE}=============================================${NC}"
    echo ""
}

################################################################################
# Main Script
################################################################################

main() {
    # Parse arguments
    CLEANUP=0
    while [[ $# -gt 0 ]]; do
        case $1 in
            --cleanup)
                CLEANUP=1
                shift
                ;;
            --size)
                DISK_SIZE="$2"
                shift 2
                ;;
            --help|-h)
                grep "^#" "$0" | head -20
                exit 0
                ;;
            *)
                log_error "Unknown option: $1"
                exit 1
                ;;
        esac
    done
    
    check_root
    
    if [ $CLEANUP -eq 1 ]; then
        cleanup_environment
        exit 0
    fi
    
    # Check dependencies
    for cmd in losetup sfdisk mkfs.vfat mkfs.ext4 partprobe; do
        if ! command -v "$cmd" &> /dev/null; then
            log_error "Required command not found: $cmd"
            exit 1
        fi
    done
    
    # Setup environment
    create_virtual_disk
    partition_virtual_disk
    format_partitions
    mount_partitions
    create_os_structures
    sync_and_display_info
}

# Run main function
main "$@"
