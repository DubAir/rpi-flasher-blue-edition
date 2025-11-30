# Pi5 Boot Manager

A **C++17 / Qt6** application for Raspberry Pi 5 that:
- Scans NVMe/USB/SD drives for multiple operating systems
- Detects bootable OS on separate partitions
- Provides a GUI interface for OS selection
- Saves detected OS list to JSON configuration
- Supports boot chainloading (kexec integration ready)

## Features

- **Automatic OS Detection**: Scans all partitions on NVMe, USB, and SD drives
- **Multi-Boot Support**: Detects multiple operating systems on separate partitions
- **Kernel Detection**: Finds `/boot` folders and identifies kernels and initramfs
- **Dual-Mode Interface**: 
  - Qt GUI mode for HDMI display
  - Text-based mode for serial console
- **JSON Configuration**: Stores detected OS information and boot paths
- **ARM64 Optimized**: Built specifically for Raspberry Pi 5 (ARM64 architecture)

## Project Structure

```
pi5-boot-manager/
├── src/
│   ├── main.cpp              # Application entry point
│   ├── PartitionScanner.cpp  # Partition detection logic
│   ├── OSDetector.cpp        # OS identification
│   ├── BootManager.cpp       # Boot configuration management
│   ├── ConfigManager.cpp     # JSON config handling
│   ├── GUI/
│   │   └── MainWindow.cpp    # Qt GUI implementation
│   └── CLI/
│       └── TextUI.cpp        # Text-based UI
├── include/
│   ├── PartitionScanner.h
│   ├── OSDetector.h
│   ├── BootManager.h
│   ├── ConfigManager.h
│   ├── GUI/
│   │   └── MainWindow.h
│   ├── CLI/
│   │   └── TextUI.h
│   └── Types.h               # Common data structures
├── config/
│   └── default_config.json   # Default configuration
├── tests/                     # Unit tests
├── docs/                      # Documentation
├── CMakeLists.txt            # Build configuration
└── README.md
```

## Prerequisites

- CMake >= 3.22
- Qt6 (Core, Gui, Widgets, Json)
- C++17 compatible compiler (GCC/Clang)
- Linux kernel with /proc/partitions support
- ARM64 cross-compilation toolchain (for RPi development)

### Ubuntu/Debian Installation

```bash
sudo apt-get install -y \
    cmake \
    qt6-base-dev \
    qt6-tools-dev \
    build-essential
```

See `docs/QT6_BUILD.md` for detailed build instructions.

## Building

### Quick Start

```bash
# Navigate to project
cd pi5-boot-manager

# Create and configure build
mkdir build && cd build
cmake ..

# Compile
make -j$(nproc)
```

### Available Targets

```bash
# Build executable
make

# Install system-wide
sudo make install

# Clean build artifacts
make clean
```

## Running

### GUI Mode (Default)

```bash
./build/pi5-boot-manager
```

Displays:
- List of detected OS with partition info
- Detailed OS information (kernel, initramfs, filesystem)
- Boot confirmation dialog
- Real-time scan progress

### Text Mode (Coming Soon)

```bash
./build/pi5-boot-manager --text
```

### With Admin Privileges

Many operations require root/sudo:

```bash
sudo ./build/pi5-boot-manager
```

## Output Files

The application generates:

**File**: `/boot/os_list.json`  
**Format**: JSON array of detected OS entries

Example:
```json
[
  {
    "name": "Raspberry Pi OS",
    "device": "/dev/nvme0n1p2",
    "kernel": "/boot/vmlinuz-5.10.0",
    "initrd": "/boot/initrd.img-5.10.0",
    "fstype": "ext4",
    "bootable": true
  }
]
```

## Architecture

### Components

- **PartitionScanner**: Enumerates block devices and partitions
  - Uses `/proc/partitions` or `lsblk` command
  - Mounts partitions temporarily for inspection
  - Runs in background thread (non-blocking)

- **BootManagerWindow**: Qt6 GUI application
  - QListWidget for OS display
  - Real-time scan progress
  - OS detail view
  - Boot confirmation dialog

- **JsonUtils**: Configuration I/O
  - Serializes OSInfo to JSON
  - Loads OS list from JSON files
  - Pretty-printing and validation

- **OSInfo**: Data structure
  - Represents a bootable operating system
  - Contains kernel/initramfs paths
  - Filesystem type information

### Threading Model

- Main GUI thread: Handles user interaction
- Scanner thread: Background partition enumeration
- Qt signal/slot: Thread-safe communication

## Development

### Code Organization

```
include/
├── partition_scanner.h      # Partition detection interface
├── bootmanagerwindow.h      # GUI window definition
├── osinfo.h                 # Data structures
└── utils/
    └── json.h              # JSON utilities

src/
├── main.cpp                 # Entry point
├── partition_scanner.cpp    # Implementation (400+ lines)
├── bootmanagerwindow.cpp    # GUI implementation (300+ lines)
└── utils/
    └── json.cpp            # JSON handling
```

### Comprehensive Documentation

Every function includes:
- Purpose and behavior description
- Parameter documentation
- Return value documentation
- Implementation strategy comments
- Real-world usage examples

This makes the codebase **easy to extend** and **ready for future kexec integration**.

## Configuration

The application stores OS detection results in `/etc/pi5-boot-manager/os_config.json`:

```json
{
  "detected_os": [
    {
      "name": "Raspberry Pi OS",
      "partition": "/dev/nvme0n1p2",
      "kernel_path": "/boot/vmlinuz-5.10.0",
      "initramfs_path": "/boot/initrd.img-5.10.0",
      "boot_args": "root=/dev/nvme0n1p3 ro quiet"
    }
  ]
}
```

## Development

### Code Style

- Follow C++ Core Guidelines
- Use meaningful variable names
- Document complex functions
- Use snake_case for functions/variables, PascalCase for classes

### Building Tests

```bash
cd build
cmake -DBUILD_TESTS=ON ..
make
ctest
```

## Architecture

- **PartitionScanner**: Detects and enumerates disk partitions
- **OSDetector**: Identifies operating systems by examining boot files and signatures
- **BootManager**: Manages boot configuration and kernel loading
- **ConfigManager**: Handles JSON-based persistent configuration
- **GUI/MainWindow**: Qt5-based graphical interface
- **CLI/TextUI**: Text-based command-line interface

## License

[Specify your license here]

## Contributing

[Contribution guidelines here]

## Troubleshooting

### No partitions detected
- Ensure the NVMe/USB/SD drive is properly mounted
- Check permissions: may require root access
- Verify libparted is installed

### Boot fails after OS selection
- Verify kernel and initramfs paths in JSON config
- Check boot arguments are correct
- Ensure bootloader permissions

## Resources

- [Raspberry Pi 5 Documentation](https://www.raspberrypi.com/documentation/computers/raspberry-pi.html)
- [Qt5 Documentation](https://doc.qt.io/qt-5/)
- [U-Boot Documentation](https://u-boot.readthedocs.io/)
