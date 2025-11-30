# Pi5 Boot Manager - Architecture

## System Overview

Pi5 Boot Manager is a multi-component system designed to:
1. Detect multiple operating systems on separate partitions
2. Present a user-friendly selection interface
3. Boot the selected operating system via kexec

## Component Architecture

```
┌─────────────────────────────────────────────────┐
│            Application Entry Point              │
│              (main.cpp)                         │
└────────────────┬────────────────────────────────┘
                 │
        ┌────────┴──────────┐
        │                   │
┌───────▼─────────┐  ┌──────▼────────────┐
│ PartitionScanner│  │   OSDetector      │
│                 │  │                    │
│ • Scan devices  │  │ • Find /boot dirs │
│ • Enumerate     │  │ • Identify OS     │
│   partitions    │  │ • Parse kernels   │
│ • Mount/Unmount │  │ • Locate initramfs│
└───────┬─────────┘  └──────┬────────────┘
        │                   │
        └────────┬──────────┘
                 │
        ┌────────▼──────────────┐
        │  ConfigManager        │
        │                        │
        │ • Load/Save JSON      │
        │ • Persist OS info     │
        │ • Default settings    │
        └────────┬──────────────┘
                 │
        ┌────────▼──────────────┐
        │  BootManager          │
        │                        │
        │ • Manage OS list      │
        │ • Set default OS      │
        │ • Execute kexec       │
        └────────┬──────────────┘
                 │
        ┌────────┴──────────┐
        │                   │
   ┌────▼───────┐    ┌─────▼──────┐
   │  GUI Mode  │    │ Text Mode  │
   │ MainWindow │    │  TextUI    │
   │ (Qt5)      │    │ (Console)  │
   └────────────┘    └────────────┘
```

## Module Descriptions

### PartitionScanner
**Responsibility**: Low-level partition detection and management

**Key Functions**:
- `scanPartitions()` - Enumerate all attached block devices
- `scanDevice(path)` - Deep scan of specific device
- `getBlockDevices()` - List NVMe, USB, SD devices
- `mountPartition()` - Temporary mount for OS detection
- `unmountPartition()` - Cleanup

**Dependencies**: libparted, system filesystem API

### OSDetector
**Responsibility**: Identify installed operating systems

**Key Functions**:
- `detectOS(partitions)` - Process multiple partitions
- `detectOSOnPartition()` - Single partition analysis
- `findKernel()` - Locate kernel image
- `findInitramfs()` - Locate initramfs
- `identifyOSName()` - Parse /etc/os-release

**Detection Strategy**:
1. Mount partition temporarily
2. Check for `/boot` directory
3. Search for kernel files (vmlinuz-*)
4. Search for initramfs files (initrd.img-*)
5. Read `/etc/os-release` for OS identification
6. Unmount partition

### BootManager
**Responsibility**: Boot sequence orchestration

**Key Functions**:
- `initialize(os_list)` - Load detected OS list
- `bootOS()` - Execute boot sequence
- `setDefaultOS()` - Configure automatic boot
- `executeKexec()` - System-level boot (uses kexec)

**Boot Process**:
1. Validate kernel and initramfs paths exist
2. Verify boot arguments
3. Load device tree if present
4. Invoke kexec system call
5. Hand off to kernel

### ConfigManager
**Responsibility**: Persistent configuration storage

**Key Functions**:
- `loadConfig()` - Read JSON from disk
- `saveConfig()` - Write JSON to disk
- `parseJSON()` - Deserialize configuration
- `toJSON()` - Serialize configuration

**Configuration Location**: `/etc/pi5-boot-manager/os_config.json`

### GUI/MainWindow (Qt5)
**Responsibility**: Graphical user interface

**Features**:
- OS list display (QListWidget)
- OS detail view
- Boot button with confirmation
- Status display
- Refresh functionality

**Signal/Slot Connections**:
- Selection changed → Display details
- Boot button → Confirm and boot
- Refresh button → Re-scan partitions

### CLI/TextUI
**Responsibility**: Text-based console interface

**Features**:
- Menu rendering with ANSI escape codes
- Numbered selection
- OS details display
- Confirmation prompts
- Status messages

## Data Flow

### Startup Sequence
```
main.cpp
  ↓
parseArguments()
  ↓
PartitionScanner::scanPartitions()
  ├─→ getBlockDevices()
  ├─→ scanDevice() for each
  └─→ returns PartitionInfo[]
  ↓
OSDetector::detectOS(partitions)
  ├─→ mountPartition() for each
  ├─→ detectOSOnPartition()
  │   ├─→ findKernel()
  │   ├─→ findInitramfs()
  │   └─→ identifyOSName()
  ├─→ unmountPartition() for each
  └─→ returns OSInfo[]
  ↓
ConfigManager::saveConfig()
  └─→ Store in /etc/pi5-boot-manager/os_config.json
  ↓
BootManager::initialize()
  └─→ Load OSInfo[] into memory
  ↓
Choose UI mode
  ├─→ GUI: MainWindow shows list
  └─→ Text: TextUI shows menu
```

### Boot Sequence
```
User selects OS in UI
  ↓
Confirm boot
  ↓
BootManager::bootOS(OSInfo)
  ↓
executeKexec()
  ├─→ Validate paths
  ├─→ Load kernel via kexec
  ├─→ Load initramfs
  ├─→ Set boot arguments
  └─→ Execute kexec syscall
  ↓
Kernel boots (no longer controlled by our app)
```

## Types and Data Structures

### OSInfo
```cpp
struct OSInfo {
    std::string name;                    // "Raspberry Pi OS"
    std::string partition;               // "/dev/nvme0n1p2"
    std::string kernel_path;             // "/boot/vmlinuz-5.10"
    std::string initramfs_path;          // "/boot/initrd.img"
    std::string boot_args;               // Kernel parameters
    std::string device_tree_path;        // Optional DTB file
    std::string filesystem_type;         // "ext4"
};
```

### PartitionInfo
```cpp
struct PartitionInfo {
    std::string device;                  // "/dev/nvme0n1p1"
    std::string mount_point;
    std::string filesystem_type;
    unsigned long long size_bytes;
    bool is_boot_partition;
};
```

### BootConfig
```cpp
struct BootConfig {
    std::vector<OSInfo> detected_os;
    std::string default_os;
    int boot_timeout;
    bool show_menu;
};
```

## Error Handling

- **File not found**: Gracefully skip partition or OS
- **Permission denied**: Request elevated privileges
- **Invalid JSON**: Use default configuration
- **Kexec failure**: Display error and return to menu
- **Device unavailable**: Notify user and continue

## Platform Considerations

### Raspberry Pi 5 Specific
- ARM64 (aarch64) architecture
- Device tree support required
- kexec module must be loaded
- Boot partition detection via GPT/MBR parsing
- Typical boot paths: `/boot/firmware`, `/boot`

### Cross-Platform Support
- Generic libparted support
- POSIX-compliant filesystem access
- Qt5 for portable GUI (X11/Wayland/etc)

## Security Considerations
- Requires root/elevated privileges for partition access
- Validates paths before executing kexec
- JSON config should be protected from tampering
- Kernel parameters validated before boot
