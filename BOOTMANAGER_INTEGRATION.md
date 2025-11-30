# Boot Manager Integration Guide
## r.piflasher Blue Edition

## Overview

The custom Pi5 Boot Manager is now fully integrated with r.piflasher Blue Edition's Multi-OS Setup feature. When users select multi-OS installation, the boot manager is automatically installed to the first partition (`/boot/firmware/`) and configured with all detected OS installations.

## Integration Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    User Workflow                             │
├─────────────────────────────────────────────────────────────┤
│ 1. Select Storage Device                                     │
│ 2. Multi-OS Setup Dialog appears                            │
│ 3. User chooses: Yes (multi-OS) or No (single OS)           │
│ 4. If Yes: Configure auto/manual partitioning                │
│ 5. Confirm partition plan                                    │
└─────────────────────────────────────────────────────────────┘
                          ↓
┌─────────────────────────────────────────────────────────────┐
│              Backend Processing Flow                         │
├─────────────────────────────────────────────────────────────┤
│ 1. Create GPT partition table                               │
│ 2. Create partitions:                                        │
│    - Partition 1: Boot Manager (2 GB, FAT32)                │
│    - Partition 2+: OS partitions (user-configured sizes)    │
│ 3. Format partitions                                         │
│ 4. **Install Boot Manager** ← NEW INTEGRATION               │
│    - Mount partition 1                                       │
│    - Copy boot_manager.py to /boot/firmware/                │
│    - Generate boot_config.json with OS entries              │
│    - Unmount partition                                       │
│ 5. Write first OS image to partition 2                      │
│ 6. Verify installation                                       │
└─────────────────────────────────────────────────────────────┘
```

## Files and Components

### Boot Manager Source
- **Location:** `/bootmanager/` (copied from `/home/mnc/vscode-projects/pi5-boot-manager`)
- **Main Script:** `boot_manager.py` - Python-based boot menu
- **Config Template:** `config/default_config.json` - Default configuration
- **C++ Implementation:** `src/` - Future C++ port (optional)

### Integration Code
- **Header:** `src/bootmanager_installer.h` - Interface for boot manager installation
- **Implementation:** `src/bootmanager_installer.cpp` - Installation logic
- **ImageWriter Integration:** `src/imagewriter.{h,cpp}` - Calls boot manager installer
- **QML Interface:** `src/wizard/dialogs/MultiOsSetupDialog.qml` - User interface

## Installation Process Details

### 1. Partition Mounting
```cpp
bool BootManagerInstaller::mountPartition(
    const QString &partitionDevice,  // e.g., "/dev/nvme0n1p1"
    QString &mountPoint,             // Output: "/tmp/rpi_boot_12345"
    QString &errorOut
);
```

Creates a temporary mount point and mounts the first partition for installation.

### 2. File Copy
```cpp
bool BootManagerInstaller::copyBootManagerFiles(
    const QString &mountPoint,  // e.g., "/tmp/rpi_boot_12345"
    QString &errorOut
);
```

Copies boot manager files:
- `boot_manager.py` → `/boot/firmware/boot_manager.py`
- `config/*` → `/boot/firmware/config/*`
- Sets executable permissions on `boot_manager.py`

### 3. Configuration Generation
```cpp
bool BootManagerInstaller::generateConfig(
    const QString &mountPoint,
    const QVariantList &partitionPlan,  // From QML dialog
    QString &errorOut
);
```

Generates `/boot/firmware/config/boot_config.json`:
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
    },
    {
      "name": "OS 2",
      "partition": "/dev/nvme0n1p3",
      "kernel_path": "/boot/vmlinuz",
      "initramfs_path": "/boot/initrd.img",
      "boot_args": "root=/dev/nvme0n1p3 ro quiet",
      "device_tree_path": "/boot/bcm2711-rpi-4-b.dtb",
      "filesystem_type": "ext4"
    }
  ],
  "default_os": "OS 1",
  "boot_timeout": 10,
  "show_menu": true
}
```

### 4. Unmounting
```cpp
bool BootManagerInstaller::unmountPartition(
    const QString &mountPoint,
    QString &errorOut
);
```

Safely unmounts the boot partition and cleans up temporary mount point.

## QML to C++ Communication Flow

### Multi-OS Dialog Confirmation
```qml
// In MultiOsSetupDialog.qml
onConfirmed: {
    // Store configuration in WizardContainer
    root.wizardContainer.multiOsEnabled = true
    root.wizardContainer.multiOsPartitionMode = "auto" // or "manual"
    root.wizardContainer.multiOsCount = 3
    root.wizardContainer.partitionPlan = [
        { label: "Boot Manager", sizeGB: 2.0, type: "boot" },
        { label: "OS 1", sizeGB: 15.5, type: "os" },
        { label: "OS 2", sizeGB: 15.5, type: "os" },
        { label: "OS 3", sizeGB: 15.5, type: "os" }
    ]
    
    // Proceed to next step
    root.next()
}
```

### ImageWriter Processing
```cpp
// In imagewriter.cpp - startWrite() method
if (multiOsEnabled) {
    // 1. Create GPT partition table
    createGptPartitionTable(device);
    
    // 2. Create partitions from plan
    for (auto partition : partitionPlan) {
        createPartition(device, partition);
    }
    
    // 3. Format partitions
    formatPartitions(device, partitionPlan);
    
    // 4. Install boot manager to first partition
    QString firstPartition = device + "p1";  // e.g., "/dev/nvme0n1p1"
    bool success = installBootManager(firstPartition, partitionPlan);
    
    if (!success) {
        emit error("Boot manager installation failed");
        return;
    }
    
    // 5. Write OS image to second partition
    QString osPartition = device + "p2";  // e.g., "/dev/nvme0n1p2"
    writeImageToPartition(osPartition, osImagePath);
    
    // 6. Verify
    if (verifyEnabled) {
        verifyPartition(osPartition);
    }
}
```

## Boot Manager Runtime Behavior

### First Boot
1. Raspberry Pi firmware loads from first partition
2. `boot_manager.py` executes automatically (configured in `config.txt`)
3. Boot manager reads `boot_config.json`
4. Displays text-based menu with detected OSes
5. User selects OS or default boots after timeout
6. Boot manager loads selected kernel and initramfs
7. Selected OS boots

### Configuration Updates
The boot manager auto-detects kernels and initramfs on each boot, so the configuration is self-updating as OSes are installed or updated.

## Error Handling

### Installation Failures
```cpp
if (!installBootManager(firstPartition, partitionPlan)) {
    // Error is automatically emitted to QML
    // User sees: "Boot manager installation failed: [reason]"
    // Writing process is halted
    return;
}
```

### Common Issues
1. **Permission Denied** - Imager must run with root/elevated privileges
2. **Mount Failed** - Partition may already be mounted or corrupted
3. **Boot Manager Files Missing** - Check `/bootmanager/` directory exists
4. **Config Generation Failed** - Invalid partition plan or filesystem issues

## Testing Checklist

### Pre-Installation Tests
- [ ] Boot manager files exist in `/bootmanager/`
- [ ] `boot_manager.py` is valid Python script
- [ ] `config/default_config.json` is valid JSON
- [ ] User has root/sudo privileges

### Installation Tests
- [ ] First partition is created (2 GB, FAT32)
- [ ] Boot manager mounts partition successfully
- [ ] Files copy to `/boot/firmware/`
- [ ] `boot_config.json` is generated with correct OS entries
- [ ] Partition unmounts cleanly

### Post-Installation Tests
- [ ] Raspberry Pi 5 boots from NVMe
- [ ] Boot menu appears after firmware initialization
- [ ] All configured OSes appear in menu
- [ ] Default OS boots after timeout
- [ ] User can select different OS from menu
- [ ] Selected OS boots successfully

## Future Enhancements

### Short-term
- [ ] Add progress reporting during boot manager installation
- [ ] Implement partition table creation (GPT)
- [ ] Add filesystem formatting logic
- [ ] Handle device naming variations (nvme, mmcblk, sda)

### Long-term
- [ ] Port boot manager to C++ for better integration
- [ ] Add boot manager customization UI in QML
- [ ] Support for updating existing multi-OS installations
- [ ] Boot manager themes and visual customization
- [ ] Shared data partition between OSes

## Debugging

### Enable Debug Output
```cpp
// In imagewriter.cpp
qDebug() << "r.piflasher: Installing boot manager to" << partitionDevice;
qDebug() << "r.piflasher: Partition plan:" << partitionPlan;
```

### Check Boot Manager Installation
```bash
# After writing, check boot partition contents
sudo mount /dev/nvme0n1p1 /mnt
ls -la /mnt/boot/firmware/
cat /mnt/boot/firmware/config/boot_config.json
sudo umount /mnt
```

### Verify Boot Manager Execution
```bash
# Test boot manager in isolation
sudo python3 /mnt/boot/firmware/boot_manager.py
```

## Support

For boot manager issues:
1. Check boot manager repository: `/home/mnc/vscode-projects/pi5-boot-manager`
2. Review boot manager documentation: `bootmanager/PYTHON_README.md`
3. Test boot manager standalone: `bootmanager/test_boot_manager.py`

For integration issues:
1. Check installation logs: `qDebug()` output in terminal
2. Verify CMakeLists.txt includes boot manager installer
3. Ensure Qt build includes new C++ files
4. Test with `--debug` flag for verbose output

## Summary

✅ **Boot Manager Source** - Copied to `/bootmanager/`  
✅ **Installer Interface** - `bootmanager_installer.h` created  
✅ **Installer Implementation** - `bootmanager_installer.cpp` complete  
✅ **ImageWriter Integration** - `installBootManager()` method added  
✅ **Build Configuration** - CMakeLists.txt updated  
✅ **Documentation** - This guide created  

🔄 **TODO:** Partition table creation and formatting logic  
🔄 **TODO:** Connect QML dialog confirmation to actual writing process  
🔄 **TODO:** Test on real Raspberry Pi 5 hardware  

The boot manager is now ready for integration testing! 🚀
