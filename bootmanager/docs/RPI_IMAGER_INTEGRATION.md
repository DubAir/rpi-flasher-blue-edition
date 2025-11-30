# RPi Imager Integration Plan

## Overview

This document outlines the strategy to modify RPi Imager to:
1. **Recognize partitioned NVMe/USB drives** with multiple OS partitions
2. **Detect existing OS installations** on each partition
3. **Allow selective OS flashing** to chosen partitions
4. **Integrate with Pi5 Boot Manager** for multi-boot capability

---

## Current RPi Imager Architecture

### Project Structure (rpi-imager GitHub)

```
rpi-imager/
├── src/
│   ├── main.cpp                  # Application entry point
│   ├── mainwindow.cpp/h          # Main GUI window
│   ├── imagewriter.cpp/h         # Image writing logic
│   ├── usb.cpp/h                 # USB device detection
│   └── driveformatthread.cpp     # Formatting operations
├── cmake/
│   └── CMakeLists.txt            # Build configuration
├── docs/
│   └── Building.md               # Build instructions
└── resources/
    └── images/                   # Default OS images
```

### Key Components

| Component | Purpose | File |
|-----------|---------|------|
| Main Window | UI with device/image selection | `mainwindow.cpp` |
| Image Writer | Writes image to device | `imagewriter.cpp` |
| USB Detection | Lists available drives | `usb.cpp` |
| Drive Formatting | Prepares disk for writing | `driveformatthread.cpp` |

---

## Integration Points

### 1. Partition Detection Module (NEW)

**Location**: `src/partitiondetector.cpp/h`

**Purpose**: Identify and analyze partitions on target drive

**Key Functions**:
```cpp
class PartitionDetector {
public:
    struct Partition {
        QString device;              // /dev/sda1
        QString mountPoint;          // /mnt/p1
        QString fsType;              // ext4, vfat, exfat
        qint64 size;                 // bytes
        qint64 offset;               // bytes
        bool bootable;               // MBR bootable flag
    };
    
    struct DriveAnalysis {
        QString device;              // /dev/sda
        qint64 totalSize;            // bytes
        QVector<Partition> partitions;
        QVector<DetectedOS> osInstallations;
    };
    
    // Detect all partitions on a drive
    static DriveAnalysis analyzeDrive(const QString &device);
    
    // Mount partition temporarily for analysis
    static QString mountPartition(const Partition &p);
    
    // Unmount after analysis
    static void unmountPartition(const QString &mountPoint);
    
    // Detect OS on a mounted partition
    static DetectedOS detectOS(const QString &mountPoint);
};
```

**Implementation Strategy**:
- Use libparted (already used in Pi5 Boot Manager) for partition table parsing
- Read `/etc/os-release` to identify installed OS
- Check for kernel/initramfs files in `/boot`
- Calculate available free space per partition

---

### 2. Extended Device Selector UI (MODIFIED)

**Location**: `src/mainwindow.cpp/h`

**Current State**:
```
[Select Image] 
[Select Device] ← Lists devices (e.g., /dev/sda)
[Choose OS] (conditional)
[Flash] [Cancel]
```

**New State**:
```
[Select Image]
[Select Device] ← Lists devices
    ├─ /dev/sda (500GB) - Shows partition analysis
    │   ├─ /dev/sda1 - Ubuntu 24.04 [View Details]
    │   ├─ /dev/sda2 - Raspberry Pi OS [View Details]
    │   └─ /dev/sda3 - Unallocated (100GB)
    └─ /dev/sdb (32GB) - Single partition

[Partition Selection Widget] ← New - shows available partitions
  ☐ /dev/sda1 (Ubuntu) - 50GB - Currently booting
  ☐ /dev/sda2 (RPi OS) - 100GB
  ☑ /dev/sda3 (Free) - 100GB ← Selected target
  
[Advanced Options]
  ☑ Preserve existing partitions
  ☐ Format before writing
  ☑ Create boot configuration (Pi5 Boot Manager)
  
[Flash] [Cancel]
```

**Code Changes Required**:
```cpp
// In mainwindow.h - Add new widgets
private:
    PartitionDetector m_partitionDetector;
    QListWidget* m_partitionList;           // NEW
    QPushButton* m_viewPartitionDetails;    // NEW
    QCheckBox* m_preservePartitions;        // NEW
    QCheckBox* m_createBootConfig;          // NEW

// In mainwindow.cpp - Add slots
private slots:
    void onDeviceSelected(const QString &device);
    void onPartitionSelected(int index);
    void onViewPartitionDetails();
    void analyzeAndDisplayPartitions(const QString &device);
```

---

### 3. Selective Flash Logic (MODIFIED)

**Location**: `src/imagewriter.cpp/h`

**Current Behavior**:
```
Device selected → Format entire drive → Write image to whole device
```

**New Behavior**:
```
Device selected 
    ├─ If single partition → Flash to whole device (backward compatible)
    └─ If multiple partitions → Show partition selector
        ├─ User selects target partition
        ├─ If "preserve partitions" checked → Write only to target partition
        │   └─ Adjust MBR/GPT to point to partition
        └─ If not checked → Format partition and write
```

**Code Changes**:
```cpp
// In imagewriter.h
class ImageWriter : public QObject {
public:
    struct WriteTarget {
        QString device;              // /dev/sda or /dev/sda1
        QString partitionDevice;     // /dev/sda1 (if partition-specific)
        bool preservePartitions;     // Keep other partitions intact
        bool formatTarget;           // Format partition before writing
        bool createBootConfig;       // Generate Pi5 Boot Manager config
    };
    
    // Write image to specific partition
    bool writeImage(const QString &imageFile, const WriteTarget &target);
    
private:
    // Adjust partition table if needed
    bool adjustPartitionTable(const WriteTarget &target);
    
    // Create boot configuration JSON
    bool generateBootConfig(const WriteTarget &target);
};
```

---

### 4. Boot Configuration Generator (NEW)

**Location**: `src/bootconfiggenerator.cpp/h`

**Purpose**: Generate Pi5 Boot Manager configuration after flashing

**Functionality**:
```cpp
class BootConfigGenerator {
public:
    // Generate boot configuration
    static bool generateConfig(
        const PartitionDetector::DriveAnalysis &analysis,
        const QString &outputFile = "/boot/os_list.json"
    );
    
private:
    // Detect all OS on drive
    static QVector<OSInfo> scanAllPartitions(
        const PartitionDetector::DriveAnalysis &analysis
    );
};
```

**Output Format** (compatible with Pi5 Boot Manager):
```json
{
  "bootManager": {
    "version": "1.0",
    "lastUpdated": "2025-11-10T12:00:00Z",
    "primaryDevice": "/dev/nvme0n1",
    "bootTimeout": 30
  },
  "operatingSystems": [
    {
      "name": "Raspberry Pi OS",
      "device": "/dev/nvme0n1p2",
      "kernel": "/boot/vmlinuz-raspi",
      "initramfs": "/boot/initramfs-raspi",
      "fstype": "vfat",
      "bootable": true
    },
    {
      "name": "Ubuntu 24.04 LTS",
      "device": "/dev/nvme0n1p3",
      "kernel": "/boot/vmlinuz-ubuntu",
      "initramfs": "/boot/initrd.img-ubuntu",
      "fstype": "ext4",
      "bootable": true
    }
  ]
}
```

---

### 5. User Workflow

#### Scenario 1: Fresh Multi-Boot Setup

```
User Action                          Application Response
──────────────────────────────────   ────────────────────────────────
1. Launch RPi Imager                 Show main window
2. Select image (Raspberry Pi OS)    Display image details
3. Select device (/dev/nvme0n1)      Analyze drive:
                                     ✓ Detect 3 partitions
                                     ✓ Show existing OS (Ubuntu)
                                     ✓ Show free partitions
4. Click "View Partition Analysis"   Show dialog:
                                     - /dev/nvme0n1p1: Ubuntu 24.04
                                     - /dev/nvme0n1p2: Free (100GB)
                                     - /dev/nvme0n1p3: Free (50GB)
5. Select partition /dev/nvme0n1p2  Highlight selected partition
6. Check "Preserve partitions"       Enable partition-safe mode
7. Check "Create boot config"        Plan to generate boot manager JSON
8. Click Flash                       
   ├─ Write image to /dev/nvme0n1p2 only
   ├─ Keep Ubuntu untouched on p1
   ├─ Generate os_list.json for boot manager
   └─ Show success message
```

#### Scenario 2: Adding OS to Existing Multi-Boot

```
User Action                          Application Response
──────────────────────────────────   ────────────────────────────────
1. Device already has 2 OS
2. Select new image (Ubuntu)         
3. Select device (/dev/nvme0n1)      Analyze and show:
                                     - p1: Raspberry Pi OS (OK)
                                     - p2: Empty (Free 100GB)
                                     - p3: Empty (Free 50GB)
4. Select target partition p3        
5. Flash                             
   ├─ Write Ubuntu to p3
   ├─ Update os_list.json to add Ubuntu
   └─ Show all 3 OS now available in boot menu
```

#### Scenario 3: Backward Compatibility (Single Partition)

```
User Action                          Application Response
──────────────────────────────────   ────────────────────────────────
1. Select single-partition USB       No partition widget shown
2. Select image                      
3. Flash                             Traditional behavior:
                                     - Format entire device
                                     - Write image
                                     - No partition analysis needed
```

---

## Implementation Roadmap

### Phase 1: Foundation (Weeks 1-2)

- [ ] Create `PartitionDetector` class
  - [ ] Implement `analyzeDrive()` using libparted
  - [ ] Implement `detectOS()` from os-release
  - [ ] Add mount/unmount utilities
  
- [ ] Add libparted to CMakeLists.txt
- [ ] Write unit tests for partition detection
- [ ] Create mock partition test data

### Phase 2: UI Integration (Weeks 3-4)

- [ ] Modify `MainWindow` to show partition list
- [ ] Add partition selection widget
- [ ] Create partition details dialog
- [ ] Add advanced options (preserve, format, boot config)

### Phase 3: Smart Flashing (Weeks 4-5)

- [ ] Modify `ImageWriter` for partition-specific writes
- [ ] Implement `adjustPartitionTable()` for MBR/GPT
- [ ] Add partition preservation logic
- [ ] Test with virtual partitions

### Phase 4: Boot Manager Integration (Weeks 5-6)

- [ ] Create `BootConfigGenerator` class
- [ ] Generate os_list.json after flashing
- [ ] Write to /boot (if on primary partition)
- [ ] Validate generated JSON

### Phase 5: Testing & Polish (Weeks 6-7)

- [ ] End-to-end testing with real drives
- [ ] Test multi-boot scenarios
- [ ] Backward compatibility verification
- [ ] Documentation and user guide

---

## Technical Challenges & Solutions

### Challenge 1: Preserving Other Partitions

**Problem**: Writing to one partition shouldn't corrupt others

**Solution**:
- Use `dd` with specific seek offset: `dd if=image.bin of=/dev/sdX1 bs=4M seek=0`
- Verify partition boundaries before write
- Create backup of partition table before any write

### Challenge 2: MBR vs GPT Partition Tables

**Problem**: Different systems use different partition table formats

**Solution**:
```cpp
enum PartitionTableType { MBR, GPT };

PartitionTableType detectTableType(const QString &device) {
    // Use `gdisk -l` for GPT detection
    // Fall back to MBR for traditional systems
}
```

### Challenge 3: Bootloader Compatibility

**Problem**: U-Boot on RPi 5 may expect specific partition layout

**Solution**:
- Read U-Boot config from /boot/bootcode.bin metadata
- Query Pi5 Boot Manager's expected partition layout
- Validate before writing

### Challenge 4: Elevated Privileges

**Problem**: Mounting partitions requires root access

**Solution**:
- Use PolicyKit (org.freedesktop.Accounts.change-own-user-data)
- Request credentials once at startup
- Run privileged operations in separate thread

---

## Integration with Pi5 Boot Manager

### Boot Manager JSON Format

The generated `os_list.json` must match Pi5 Boot Manager expectations:

**JSON Schema**:
```json
{
  "operatingSystems": [
    {
      "name": "string (human-readable OS name)",
      "device": "string (/dev/sdXN)",
      "kernel": "string (path in /boot)",
      "initramfs": "string (path in /boot)",
      "fstype": "string (ext4, vfat, btrfs)",
      "bootable": "boolean"
    }
  ]
}
```

### Compatibility Checklist

- [ ] JSON format matches exactly
- [ ] Device paths are correct (e.g., `/dev/nvme0n1p2`)
- [ ] Kernel and initramfs paths are readable on target partition
- [ ] File is written to `/boot/os_list.json` on primary OS partition
- [ ] Pi5 Boot Manager can read generated JSON

---

## Code Example: Partition Detection Flow

```cpp
// In mainwindow.cpp - Handle device selection
void MainWindow::onDeviceSelected(const QString &device) {
    // Step 1: Analyze drive
    auto analysis = PartitionDetector::analyzeDrive(device);
    
    // Step 2: Check if multi-partition
    if (analysis.partitions.size() > 1) {
        // Show partition widget
        m_partitionList->clear();
        for (const auto &partition : analysis.partitions) {
            auto item = new QListWidgetItem();
            item->setText(QString("%1 (%2, %3 GB)")
                .arg(partition.device, partition.fsType)
                .arg(partition.size / (1024*1024*1024)));
            m_partitionList->addItem(item);
        }
        m_partitionWidget->show();
    } else {
        // Single partition - traditional flow
        m_partitionWidget->hide();
    }
    
    // Step 3: Show advanced options
    m_preservePartitions->setEnabled(analysis.partitions.size() > 1);
    m_createBootConfig->setEnabled(analysis.osInstallations.size() > 0);
}

// Handle flashing
void MainWindow::onFlash() {
    ImageWriter::WriteTarget target;
    
    if (m_partitionList->isVisible()) {
        // Multi-partition mode
        auto item = m_partitionList->currentItem();
        target.partitionDevice = item->text().split(" ")[0];
        target.preservePartitions = m_preservePartitions->isChecked();
    } else {
        // Traditional mode
        target.device = m_selectedDevice;
        target.preservePartitions = false;
    }
    
    target.createBootConfig = m_createBootConfig->isChecked();
    
    // Write image
    m_imageWriter->writeImage(m_selectedImage, target);
}
```

---

## Files to Create/Modify

| File | Type | Purpose |
|------|------|---------|
| `src/partitiondetector.cpp/h` | NEW | Partition analysis |
| `src/bootconfiggenerator.cpp/h` | NEW | Boot config generation |
| `src/mainwindow.cpp/h` | MODIFY | UI for partition selection |
| `src/imagewriter.cpp/h` | MODIFY | Partition-specific flashing |
| `CMakeLists.txt` | MODIFY | Add libparted dependency |
| `docs/MultiBootFlashing.md` | NEW | User documentation |
| `tests/partitiondetector_test.cpp` | NEW | Unit tests |

---

## Dependencies

### External Libraries

- **libparted** (already used in Pi5 Boot Manager) - Partition table parsing
- **nlohmann/json** (or Qt's QJsonObject) - JSON handling
- **PolicyKit** (optional) - Elevated privileges on Linux

### Qt Modules

- Qt6Core
- Qt6Gui
- Qt6Widgets
- Qt6Json

---

## References

- [libparted API Documentation](https://www.gnu.org/software/parted/api/index.html)
- [RPi Imager GitHub](https://github.com/raspberrypi/rpi-imager)
- [Pi5 Boot Manager JSON Schema](../config/default_config.json)
- [GPT vs MBR Partition Tables](https://en.wikipedia.org/wiki/Partition_table)
- [Linux Block Device Operations](https://linux.die.net/man/8/blockdev)

---

## Success Criteria

✅ RPi Imager detects and displays multi-partition drives  
✅ Users can select target partition for OS flashing  
✅ Existing partitions remain intact when "preserve" is enabled  
✅ Boot manager JSON is automatically generated  
✅ Multi-boot system boots all installed OS correctly  
✅ Backward compatible with single-partition workflows  
✅ Cross-platform support (Linux, macOS, Windows)

