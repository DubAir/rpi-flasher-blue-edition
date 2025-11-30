# Pi5 Boot Manager - Python Implementation

A standalone Python 3 script for detecting and selecting bootable operating systems on Raspberry Pi 5.

## Features

- **Partition Enumeration**: Uses `lsblk` or `/proc/partitions` to discover all block devices
- **OS Detection**: Scans each partition for `/boot` folder and kernel/initramfs files
- **OS Identification**: Reads `/etc/os-release` or `/etc/lsb-release` for OS names
- **Interactive Menu**: Text-based menu with curses support (arrow keys, enter to select)
- **JSON Configuration**: Saves detected OS list to `/boot/os_list.json`
- **Modular Design**: Functions organized for easy porting to C++

## Requirements

- Python 3.6+
- Root/sudo access (for mounting partitions)
- `lsblk` command (usually pre-installed on Linux)
- `curses` module (standard on Unix-like systems)

### Installation

No external dependencies beyond Python standard library.

```bash
# On Ubuntu/Debian (if curses not available)
sudo apt-get install python3-curses
```

## Usage

### Basic Execution

```bash
# Requires sudo for partition mounting
sudo python3 boot_manager.py
```

### What It Does

1. **Enumerates** all block devices (NVMe, USB, SD)
2. **Scans** each partition for bootable OS
3. **Saves** detected OS list to `/boot/os_list.json`
4. **Shows** interactive menu for OS selection
5. **Simulates** boot (production code will use kexec)

### Interactive Menu

```
============================================================
Select Operating System
============================================================
  [1] Raspberry Pi OS (64-bit) (/dev/nvme0n1p2)
  [2] Kali Linux (/dev/nvme0n1p3)
  [3] MX Linux (/dev/nvme0n1p4)
  [0] Quit
============================================================
↑/↓: Navigate | ENTER: Select | Q: Quit
```

- **UP/DOWN arrows** - Navigate between OS options
- **ENTER** - Boot selected OS
- **Q or ESC** - Quit without booting

## Output Format

### os_list.json

```json
[
  {
    "name": "Raspberry Pi OS (64-bit)",
    "partition": "/dev/nvme0n1p2",
    "kernel": "/boot/vmlinuz-5.10.0",
    "initrd": "/boot/initrd.img-5.10.0",
    "fstype": "ext4"
  },
  {
    "name": "Kali Linux",
    "partition": "/dev/nvme0n1p3",
    "kernel": "/boot/vmlinuz-5.10.0",
    "initrd": "/boot/initramfs-5.10.0",
    "fstype": "ext4"
  }
]
```

## Code Structure

### Module Functions

#### `list_partitions()` → List[PartitionInfo]
Enumerate block devices using lsblk or /proc/partitions.

#### `scan_partition(PartitionInfo)` → Optional[OSEntry]
Deep-scan a single partition for bootable OS.
- Mounts partition temporarily
- Searches for /boot directory
- Finds kernel and initramfs files
- Reads OS identification
- Unmounts partition

#### `detect_bootable_os(List[PartitionInfo])` → List[OSEntry]
Scan all partitions and aggregate results.

#### `build_menu(List[OSEntry])` → Optional[OSEntry]
Display curses-based interactive menu.

#### `boot_os(OSEntry)` → bool
Execute boot (currently simulated, ready for kexec integration).

### Data Classes

```python
class OSEntry:
    name: str           # "Raspberry Pi OS"
    partition: str      # "/dev/nvme0n1p2"
    kernel: str        # "/boot/vmlinuz-5.10.0"
    initrd: str        # "/boot/initrd.img-5.10.0"
    fstype: str        # "ext4"

class PartitionInfo:
    device: str        # "/dev/nvme0n1p1"
    fstype: str        # "ext4"
    size: int          # 1953514584 (bytes)
```

## Logging

Output uses Python's logging module:

```
INFO:root:Found 12 partitions using lsblk
DEBUG:root:Mounted /dev/nvme0n1p2 at /tmp/pi5-boot-abcdef
INFO:root:Found kernel: /boot/vmlinuz-5.10.0
INFO:root:Found initramfs: /boot/initrd.img-5.10.0
INFO:root:Detected OS: Raspberry Pi OS on /dev/nvme0n1p2
```

Control log level by modifying `logging.basicConfig()` in script.

## Limitations & Future Work

### Current Limitations
- **Simulation only** - Boot process not yet implemented
- **Requires sudo** - For partition mounting
- **Linux-only** - Uses /proc filesystem
- **Single kernel search** - Returns first match, not most recent

### Planned Improvements
1. **Kexec integration** - Actual kernel booting
2. **Boot timeout** - Auto-boot default OS after delay
3. **Kernel version selection** - Pick specific kernel version
4. **ARM-specific detection** - Device tree blob support
5. **Cache OS list** - Avoid re-scanning frequently
6. **Web UI** - Optional web-based interface

## Porting to C++

This script is designed for easy C++ translation:

| Python Function | C++ Equivalent |
|---|---|
| `list_partitions()` | PartitionScanner::scanPartitions() |
| `scan_partition()` | OSDetector::detectOSOnPartition() |
| `build_menu()` | TextUI::showMenu() or MainWindow |
| `boot_os()` | BootManager::bootOS() |
| `save_os_list()` | ConfigManager::saveConfig() |

**Key C++ patterns already established**:
- Same function signatures and return types
- Matching data structures (OSEntry = OSInfo)
- Similar error handling approach
- Modular single-responsibility design

## Troubleshooting

### "Permission denied" errors
```bash
# Run with sudo
sudo python3 boot_manager.py
```

### "lsblk: command not found"
```bash
# Install lsblk
sudo apt-get install util-linux
```

### Menu doesn't render properly
- Falls back to simple text menu automatically
- Set terminal to at least 60x20 characters

### No OS detected
- Check that kernel files exist in `/boot/` (e.g., `vmlinuz-*`)
- Manually verify with: `ls -la /boot/vmlinuz* /boot/initrd*`
- Check partition is readable: `sudo ls /dev/nvme0n1p*`

## Performance

- **Enumeration**: ~100ms (lsblk) vs ~500ms (/proc/partitions)
- **Per partition scan**: ~2-5 seconds (mount + search + unmount)
- **Full detection**: ~20-40 seconds for 8 partitions

*Times vary based on storage speed and partition count.*

## License

[Your License]

## Contributing

[Contribution guidelines]

## See Also

- **C++ Implementation**: `/home/mnc/vscode-projects/pi5-boot-manager/`
- **Architecture**: `docs/ARCHITECTURE.md`
- **Building**: `docs/BUILDING.md`
