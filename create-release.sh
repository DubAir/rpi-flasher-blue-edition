#!/bin/bash
# Create release package for r.piflasher Blue Edition
# This script creates a complete archive ready for distribution

set -e

# Colors
BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${BLUE}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║     r.piflasher Blue Edition - Release Creator           ║${NC}"
echo -e "${BLUE}╚═══════════════════════════════════════════════════════════╝${NC}"
echo ""

# Configuration
VERSION="1.0.1"
RELEASE_NAME="rpiflasher-blue-edition-v${VERSION}"
RELEASE_DIR="/tmp/${RELEASE_NAME}"
ARCHIVE_NAME="${RELEASE_NAME}.tar.gz"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo -e "${GREEN}[*]${NC} Preparing release ${VERSION}..."

# Clean previous build
rm -rf "${RELEASE_DIR}"
mkdir -p "${RELEASE_DIR}"

# Copy source files
echo -e "${GREEN}[*]${NC} Copying source files..."
rsync -a --exclude='build' \
         --exclude='.git' \
         --exclude='qt-build' \
         --exclude='qt-src' \
         --exclude='.vscode' \
         --exclude='*.zip' \
         --exclude='*.tar.gz' \
         "${SCRIPT_DIR}/" "${RELEASE_DIR}/"

# Create checksums
echo -e "${GREEN}[*]${NC} Generating checksums..."
cd "${RELEASE_DIR}"
find . -type f \( -name "*.cpp" -o -name "*.h" -o -name "*.qml" -o -name "*.py" \) \
    -exec sha256sum {} \; > CHECKSUMS.txt

# Create README for release
cat > "${RELEASE_DIR}/INSTALL_README.md" << 'EOF'
# r.piflasher Blue Edition - Installation Guide

## Quick Install

For most users, simply run:

```bash
sudo ./install.sh
```

## System Requirements

- **OS**: Linux (Debian/Ubuntu recommended)
- **Architecture**: x86_64 or ARM64/aarch64
- **RAM**: 2GB minimum, 4GB recommended
- **Disk Space**: 500MB for installation

## Dependencies

The installer will check and guide you to install:
- Qt6 (≥6.8): qt6-base-dev, qt6-declarative-dev, qt6-svg-dev
- Build tools: cmake, g++, make, pkg-config
- Libraries: libarchive-dev, libcurl4-openssl-dev, liblzma-dev

## Installation Options

```bash
# Standard installation
sudo ./install.sh

# Clean build (recommended after updates)
sudo ./install.sh --clean

# Debug build
sudo ./install.sh --debug

# Custom install location
sudo ./install.sh --prefix=/custom/path

# Show help
./install.sh --help
```

## Post-Installation

Run from terminal:
```bash
rpiflasher
```

Or search for "r.piflasher Blue Edition" in your application menu.

## Features

- ✅ Multi-OS Setup with automatic or manual partitioning
- ✅ Custom Raspberry Pi 5 Boot Manager integration
- ✅ Partition-level writing support
- ✅ All original Raspberry Pi Imager features
- ✅ Blue/white color scheme

## Uninstall

```bash
sudo ./uninstall.sh
```

## Verification

Verify the installation:
```bash
./verify-install.sh
```

## Troubleshooting

### Missing Qt6
If Qt6 is not found:
```bash
sudo apt update
sudo apt install qt6-base-dev qt6-declarative-dev qt6-svg-dev
```

### Build Errors
Try a clean build:
```bash
sudo ./install.sh --clean
```

### Permission Issues
Ensure you're using sudo:
```bash
sudo ./install.sh
```

## Support

For issues, documentation, or contributions, visit:
https://github.com/YOUR_USERNAME/rpiflasher-blue-edition

## License

Apache License 2.0 - See license.txt for full text
EOF

# Create version info
cat > "${RELEASE_DIR}/VERSION" << EOF
VERSION=${VERSION}
BUILD_DATE=$(date +%Y-%m-%d)
BUILD_TIME=$(date +%H:%M:%S)
GIT_COMMIT=$(cd "${SCRIPT_DIR}" && git rev-parse --short HEAD 2>/dev/null || echo "unknown")
EOF

echo -e "${GREEN}[*]${NC} Creating archive..."
cd /tmp
tar czf "${ARCHIVE_NAME}" "${RELEASE_NAME}"

# Calculate final checksum
ARCHIVE_SHA256=$(sha256sum "${ARCHIVE_NAME}" | awk '{print $1}')

echo ""
echo -e "${GREEN}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║              Release Created Successfully!                ║${NC}"
echo -e "${GREEN}╚═══════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${YELLOW}Archive Details:${NC}"
echo "  File: /tmp/${ARCHIVE_NAME}"
echo "  Size: $(du -h "/tmp/${ARCHIVE_NAME}" | cut -f1)"
echo "  SHA256: ${ARCHIVE_SHA256}"
echo ""
echo -e "${YELLOW}Next Steps:${NC}"
echo "  1. Test the archive on a clean system"
echo "  2. Upload to your repository"
echo "  3. Create a GitHub release with the archive"
echo ""
echo -e "${GREEN}[✓]${NC} Release ready for distribution!"
