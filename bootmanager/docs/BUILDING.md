# Building Pi5 Boot Manager

## Prerequisites

### On Ubuntu/Debian (x86/x64)

```bash
# Update package manager
sudo apt-get update

# Install build tools
sudo apt-get install -y \
    cmake \
    build-essential \
    qt5-qmake \
    qt5-default \
    libqt5gui5 \
    libqt5core5a \
    libqt5widgets5 \
    libparted-dev
```

### For ARM64 Cross-Compilation (for RPi 5)

```bash
# Install cross-compilation toolchain
sudo apt-get install -y \
    g++-aarch64-linux-gnu \
    gcc-aarch64-linux-gnu \
    binutils-aarch64-linux-gnu
```

## Native Build

```bash
# Navigate to project directory
cd pi5-boot-manager

# Create build directory
mkdir -p build
cd build

# Configure with CMake
cmake ..

# Build
make -j$(nproc)

# Run tests (optional)
ctest
```

## Cross-Compilation for ARM64 (Raspberry Pi 5)

```bash
cd pi5-boot-manager
mkdir -p build
cd build

# Configure for ARM64 cross-compilation
cmake \
    -DCMAKE_SYSTEM_NAME=Linux \
    -DCMAKE_SYSTEM_PROCESSOR=aarch64 \
    -DCMAKE_C_COMPILER=aarch64-linux-gnu-gcc \
    -DCMAKE_CXX_COMPILER=aarch64-linux-gnu-g++ \
    -DCMAKE_FIND_ROOT_PATH=/usr/aarch64-linux-gnu \
    ..

# Build
make -j$(nproc)
```

## Installation

```bash
# Native installation
sudo make install

# This will:
# - Install binary to /usr/local/bin/pi5-boot-manager
# - Install config to /etc/pi5-boot-manager/
```

## Running

### GUI Mode
```bash
pi5-boot-manager --gui
```

### Text Mode (Serial Console)
```bash
pi5-boot-manager --text
```

### Auto Mode (Default)
```bash
pi5-boot-manager
```

## Troubleshooting

### CMake not finding Qt5
- Ensure Qt5 is installed: `sudo apt-get install qt5-default`
- Set Qt5 path: `cmake -DQt5_DIR=/usr/lib/x86_64-linux-gnu/cmake/Qt5 ..`

### libparted not found
- Install: `sudo apt-get install libparted-dev`

### Permission denied when running
- May require root: `sudo ./pi5-boot-manager`

## Development Build with Debug Info

```bash
cd build
cmake -DCMAKE_BUILD_TYPE=Debug ..
make
```

## Cleaning Build Artifacts

```bash
cd pi5-boot-manager
rm -rf build
```
