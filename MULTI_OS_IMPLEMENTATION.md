# Multi-OS Setup Implementation Guide
## r.piflasher Blue Edition

This document describes the Multi-OS Setup feature implementation for r.piflasher Blue Edition, a custom fork of Raspberry Pi Imager.

## Overview

The Multi-OS Setup feature allows users to:
1. Configure multiple operating systems on a single storage device
2. Automatically or manually partition the storage device
3. Install a boot manager in the first partition
4. Install multiple OS images across the remaining partitions

## Frontend Implementation (COMPLETED)

### 1. Multi-OS Setup Dialog (`src/wizard/dialogs/MultiOsSetupDialog.qml`)

A new modal dialog that appears after storage selection with two screens:

**Screen 1: Initial Choice**
- "Do you want to install multiple operating systems on this drive?"
- Options: Yes / No
- Displays drive information (name, capacity)

**Screen 2: Partition Configuration**
- Auto-partition mode:
  - User specifies number of OSes (2-10)
  - System calculates equal partition sizes
  - Reserves 2 GB for boot manager
  - Shows preview of partition layout
  
- Manual partition mode:
  - User manually configures each OS partition size
  - Validates total size doesn't exceed available space
  - First partition (2 GB) reserved for boot manager
  - Add/remove OS partitions dynamically

### 2. Storage Selection Integration (`src/wizard/StorageSelectionStep.qml`)

Modified to intercept storage selection and show Multi-OS dialog:
- Added import for dialogs directory
- `showMultiOsSetupDialog()` function launches dialog with drive info
- `calculatePartitionPlan()` function generates partition plan JSON
- Dialog appears for both system and non-system drives
- Stores configuration in WizardContainer properties

### 3. Wizard Container State (`src/wizard/WizardContainer.qml`)

Added new properties to track Multi-OS configuration:
```qml
property bool multiOsEnabled: false
property string multiOsPartitionMode: ""  // "auto" or "manual"
property int multiOsCount: 2
property var multiOsManualPartitions: []
property var partitionPlan: []  // Calculated partition plan
```

State management:
- Reset when wizard is reset
- Cleared when OS changes (invalidateOSDependentSteps)
- Cleared when writing another image
- Preserved during customization steps

## Backend Implementation (IN PROGRESS)

### Boot Manager Integration (COMPLETED)

The custom Pi5 Boot Manager has been integrated into r.piflasher Blue Edition:

**Location:** `/bootmanager/` directory in repository root
- Python-based boot manager (`boot_manager.py`)
- Configuration templates (`config/default_config.json`)
- C++ implementation files in `src/` subdirectory

**Integration Files Created:**
- `src/bootmanager_installer.h` - Boot manager installer interface
- `src/bootmanager_installer.cpp` - Boot manager installation implementation
- Added to `src/CMakeLists.txt` build configuration

**Installation Process:**
1. **Partition Creation** - First partition (2 GB, FAT32) reserved for boot manager
2. **Mount** - Temporary mount of first partition
3. **Copy Files** - `boot_manager.py` and config files copied to `/boot/firmware/`
4. **Generate Config** - Creates `boot_config.json` with OS entries from partition plan
5. **Unmount** - Clean unmount of partition

**Configuration Format:**
```json
{
  "detected_os": [
    {
      "name": "OS 1",
      "partition": "/dev/nvme0n1p2",
      "kernel_path": "/boot/vmlinuz",
      "initramfs_path": "/boot/initrd.img",
      "boot_args": "root=/dev/nvme0n1p2 ro quiet",
      "device_tree_path": "/boot/bcm2711-rpi-4-b.dtb",
      "filesystem_type": "ext4"
    }
  ],
  "default_os": "OS 1",
  "boot_timeout": 10,
  "show_menu": true
}
```

### Partition Plan Format

The frontend generates a partition plan stored in `WizardContainer.partitionPlan`:

```json
[
  {
    "label": "Boot Manager",
    "sizeGB": 2.0,
    "type": "boot"
  },
  {
    "label": "OS 1",
    "sizeGB": 15.5,
    "type": "os"
  },
  {
    "label": "OS 2",
    "sizeGB": 15.5,
    "type": "os"
  }
]
```

### Required Backend Modifications

#### 1. ImageWriter Class (`src/imagewriter.h` / `src/imagewriter.cpp`)

Add methods to access multi-OS configuration:

```cpp
Q_INVOKABLE bool isMultiOsEnabled() const;
Q_INVOKABLE QString getMultiOsPartitionMode() const;
Q_INVOKABLE int getMultiOsCount() const;
Q_INVOKABLE QVariantList getPartitionPlan() const;

// Set multi-OS configuration from QML
Q_INVOKABLE void setMultiOsConfig(bool enabled, const QString &mode, 
                                   int count, const QVariantList &plan);
```

#### 2. Download/Extract Thread Integration

Modify the write process to:

1. **Create Partition Table**
   - When multiOsEnabled is true, create GPT partition table
   - Create partitions according to partitionPlan
   - First partition: Boot Manager (2 GB, FAT32)
   - Subsequent partitions: OS images (sizes from plan, ext4/FAT32 as needed)

2. **Boot Manager Installation**
   - Download/extract boot manager image (e.g., GRUB, custom menu)
   - Install to first partition
   - Configure boot menu entries for each OS partition
   - Set default boot option

3. **OS Image Writing**
   - For single OS mode: write to entire device (existing behavior)
   - For multi-OS mode: 
     - Write first selected OS to second partition (first OS partition)
     - Store partition info for subsequent OS installations
     - User must select additional OSes and write them separately

#### 3. Boot Manager Options

Two approaches for boot manager:

**Option A: GRUB-based**
- Install GRUB bootloader to first partition
- Generate grub.cfg with menu entries
- Detect kernel/initrd in each OS partition
- Allow timeout configuration

**Option B: Custom Boot Menu**
- Minimal bootloader with simple menu
- Hard-coded partition UUIDs
- Chain-load each OS partition
- Simpler but less flexible

#### 4. Partition Writing Strategy

```cpp
// Pseudo-code for multi-OS write process

if (multiOsEnabled) {
    // 1. Create partition table on device
    createGptPartitionTable(device);
    
    // 2. Create partitions according to plan
    for (auto partition : partitionPlan) {
        createPartition(device, partition.sizeGB, partition.type);
    }
    
    // 3. Format partitions
    formatPartition(device + "p1", "fat32");  // Boot manager partition
    for (int i = 2; i <= osCount + 1; i++) {
        formatPartition(device + "p" + i, "ext4");  // OS partitions
    }
    
    // 4. Install boot manager to first partition
    installBootManager(device + "p1", partitionPlan);
    
    // 5. Write OS image to second partition (first OS)
    writeImageToPartition(device + "p2", osImagePath);
    
    // 6. Update boot configuration
    updateBootConfig(device + "p1", osCount);
    
} else {
    // Single OS mode - existing behavior
    writeImageToDevice(device, osImagePath);
}
```

#### 5. Verification Step

Enhance verification for multi-OS:
- Verify partition table creation
- Verify boot manager installation
- Verify OS image on target partition
- Verify boot configuration

### Integration Points

1. **`ImageWriter::startWrite()`**
   - Check if multiOsEnabled before starting write
   - Route to appropriate write handler

2. **`DownloadExtractThread::run()`**
   - Implement partition creation logic
   - Call boot manager installer
   - Write to specific partition instead of whole device

3. **Progress Reporting**
   - Update progress messages for multi-OS operations
   - "Creating partitions..." (5%)
   - "Installing boot manager..." (10%)
   - "Writing OS image..." (15-95%)
   - "Configuring boot loader..." (96-99%)

### Testing Checklist

- [ ] Auto-partition with 2 OSes
- [ ] Auto-partition with 5 OSes
- [ ] Manual partition with custom sizes
- [ ] Manual partition validation (exceeds capacity)
- [ ] Single OS mode (no regression)
- [ ] Boot manager installation
- [ ] Successful boot into first OS
- [ ] Boot menu appears and allows OS selection
- [ ] Write additional OS to empty partition
- [ ] NVMe drive support
- [ ] SD card support
- [ ] USB drive support

## User Workflow

1. User selects device (Raspberry Pi 5, etc.)
2. User selects OS (Raspberry Pi OS, Ubuntu, etc.)
3. User selects storage device (NVMe, SD card, USB)
4. **Multi-OS Setup Dialog appears**
   - User chooses Yes (multi-OS) or No (single OS)
   - If Yes:
     - Choose Auto or Manual partitioning
     - Configure number of OSes or partition sizes
     - Confirm partition plan
5. User proceeds through OS customization (hostname, WiFi, etc.)
6. Writing step:
   - Creates partitions
   - Installs boot manager
   - Writes first OS
7. User can "Write Another" to add more OSes to remaining partitions

## Boot Manager Details

### Recommended: GRUB2 Implementation

1. **First Partition Structure:**
   ```
   /boot/
     ├── grub/
     │   ├── grub.cfg          # Boot menu configuration
     │   ├── grubenv           # Boot environment variables
     │   └── [GRUB modules]
     └── EFI/
         └── BOOT/
             └── bootaa64.efi  # UEFI boot loader (ARM64)
   ```

2. **grub.cfg Template:**
   ```
   set timeout=10
   set default=0
   
   menuentry "OS 1 - Raspberry Pi OS" {
       set root=(hd0,gpt2)
       linux /boot/kernel8.img root=/dev/nvme0n1p2 rootwait
       initrd /boot/initrd.img
   }
   
   menuentry "OS 2 - Ubuntu Server" {
       set root=(hd0,gpt3)
       linux /boot/vmlinuz root=/dev/nvme0n1p3 rootwait
       initrd /boot/initrd.img
   }
   ```

3. **Installation Commands:**
   ```bash
   # Mount boot partition
   mount /dev/nvme0n1p1 /mnt/boot
   
   # Install GRUB for ARM64
   grub-install --target=arm64-efi --efi-directory=/mnt/boot \
                --boot-directory=/mnt/boot/boot --removable
   
   # Generate configuration
   grub-mkconfig -o /mnt/boot/boot/grub/grub.cfg
   ```

## Files Modified/Created

### Created:
- `src/wizard/dialogs/MultiOsSetupDialog.qml` - Main dialog UI
- `MULTI_OS_IMPLEMENTATION.md` - This documentation

### Modified:
- `src/wizard/StorageSelectionStep.qml` - Integration point, helper functions
- `src/wizard/WizardContainer.qml` - State management properties

### To Be Created (Backend):
- `src/bootmanager/` - Boot manager installation logic
  - `bootmanager_installer.h`
  - `bootmanager_installer.cpp`
  - `grub_config_generator.h`
  - `grub_config_generator.cpp`

### To Be Modified (Backend):
- `src/imagewriter.h` - Add multi-OS methods
- `src/imagewriter.cpp` - Implement multi-OS logic
- `src/downloadextractthread.h` - Partition creation support
- `src/downloadextractthread.cpp` - Multi-OS write handling
- `src/CMakeLists.txt` - Add new boot manager sources

## Notes

- The frontend implementation is complete and functional
- Backend integration requires C++ development for partition management
- Boot manager installation requires platform-specific code
- Consider supporting both GRUB (full-featured) and simple bootloader (minimal)
- Test extensively on actual Raspberry Pi hardware with NVMe drives
- Ensure existing single-OS workflow remains unchanged
- Document boot manager recovery procedure for users

## Future Enhancements

1. **OS Management After Installation:**
   - Detect existing multi-OS setup on device
   - Allow updating individual OS partitions
   - Remove/resize OS partitions

2. **Boot Manager Customization:**
   - Custom timeout values
   - Custom menu colors/themes
   - Default OS selection
   - Hide specific entries

3. **Advanced Partitioning:**
   - Shared data partition
   - Swap partition configuration
   - Custom filesystem types

4. **Multi-Image Writing:**
   - Select multiple OS images at once
   - Queue multiple writes
   - Batch installation workflow
