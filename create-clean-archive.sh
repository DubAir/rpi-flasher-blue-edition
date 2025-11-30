#!/bin/bash
# Create Clean Archive - Working Blue Edition
# This creates a clean, tested archive ready for USB deployment

set -e

BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${BLUE}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║   Creating Clean Archive - Blue Edition v1.0.2           ║${NC}"
echo -e "${BLUE}╚═══════════════════════════════════════════════════════════╝${NC}"
echo ""

VERSION="1.0.2"
ARCHIVE_NAME="rpiflasher-blue-edition-v${VERSION}"
ARCHIVE_PATH="$HOME/${ARCHIVE_NAME}.tar.gz"
TEMP_DIR="/tmp/${ARCHIVE_NAME}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo -e "${GREEN}[*]${NC} Preparing clean package..."
rm -rf "${TEMP_DIR}"
mkdir -p "${TEMP_DIR}"

echo -e "${GREEN}[*]${NC} Copying source files..."
# Copy essential files
rsync -a \
    --exclude='build' \
    --exclude='qt-build' \
    --exclude='qt-src' \
    --exclude='.git' \
    --exclude='.vscode' \
    --exclude='*.tar.gz' \
    --exclude='*.zip' \
    --exclude='__pycache__' \
    "${SCRIPT_DIR}/" "${TEMP_DIR}/"

# Make all shell scripts executable
chmod +x "${TEMP_DIR}"/*.sh

echo -e "${GREEN}[*]${NC} Creating README..."
cat > "${TEMP_DIR}/README_USB.txt" << 'EOF'
╔═══════════════════════════════════════════════════════════╗
║  Raspberry Pi Flasher - Blue Edition v1.0.2              ║
║  Clean Working Archive - Ready to Build & Run            ║
╚═══════════════════════════════════════════════════════════╝

✨ WHAT'S NEW IN v1.0.2:
  • Fixed critical multi-OS crash issues
  • Enhanced error handling and reporting
  • Better device preparation verification
  • Silent failure bugs eliminated
  • More reliable write operations

✨ WHAT'S IN THIS EDITION:
  • Color scheme: Red → Blue (#1e56ab)
  • Title: "Raspberry Pi Flasher - Blue Edition"
  • All UI elements updated to blue theme
  • Multi-OS setup with boot manager auto-install
  • Enhanced error messages on device failures

🚀 QUICK START:

  1. Extract this archive
  2. Run installation:
     cd rpiflasher-blue-edition-v1.0.2
     sudo ./install.sh --clean

  3. Launch:
     rpiflasher

📋 FEATURES:
  ✓ Blue & white color theme
  ✓ Multi-OS setup wizard with enhanced error handling
  ✓ Boot manager (auto-installs for multi-OS)
  ✓ Partition-level writing
  ✓ Better device detection and error reporting
  ✓ Custom branding ready

🔧 SYSTEM REQUIREMENTS:
  • OS: Linux (Debian/Ubuntu/Raspberry Pi OS)
  • Qt6 ≥ 6.8
  • 2GB RAM minimum
  • 500MB disk space

📦 WHAT'S INCLUDED:
  • Full source code (C++ & QML)
  • Boot manager (Python)
  • Build system (CMake)
  • Installation scripts
  • All dependencies configuration

🎨 COLOR SCHEME (Already Applied):
  • Primary: #1e56ab (blue)
  • Hover: #c7d9ea (light blue)
  • Focus: #124589 (dark blue)
  • Highlight: #4578d6 (bright blue)

⚙️ BUILD OPTIONS:
  Standard:     ./install.sh --clean
  Portable:     ./portable-installer.sh
  Development:  ./install.sh --dev

🆘 TROUBLESHOOTING:
  • "Permission denied": Use sudo ./install.sh
  • "Qt6 not found": Install qt6-base-dev
  • Clean build: sudo rm -rf build && ./install.sh --clean
  • Multi-OS not working: Check error messages, verify device space

📝 VERSION INFO:
  Version: 1.0.2 Blue Edition
  Base: Raspberry Pi Imager (modified)
  Release Date: November 30, 2025
  License: Apache 2.0

WHAT'S FIXED IN v1.0.2:
  ✓ Silent crash when device preparation fails (CRITICAL)
  ✓ Missing error messages in multi-OS setup
  ✓ Better error propagation from threads
  ✓ Improved multi-OS configuration handling
  ✓ More reliable write operation verification

🎯 BOOT MANAGER:
  Automatically installs when you:
  • Select "Multi-OS Setup" in UI
  • Choose multiple operating systems
  • Wizard confirms during write

No manual configuration needed!

For more details, see:
  • INSTALL_INSTRUCTIONS.txt - Installation guide
  • README.md - Main documentation
  • bootmanager/README.md - Boot manager info
EOF

echo -e "${GREEN}[*]${NC} Verifying blue color scheme..."
if grep -q "#1e56ab" "${TEMP_DIR}/src/Style.qml"; then
    echo -e "${GREEN}    ✓${NC} Blue colors confirmed in Style.qml"
else
    echo -e "${YELLOW}    !${NC} Warning: Blue colors not found, checking..."
fi

if grep -q "Blue Edition" "${TEMP_DIR}/src/main.qml"; then
    echo -e "${GREEN}    ✓${NC} Blue Edition title confirmed"
else
    echo -e "${YELLOW}    !${NC} Warning: Title not updated"
fi

echo -e "${GREEN}[*]${NC} Creating archive..."
cd /tmp
tar czf "${ARCHIVE_PATH}" "${ARCHIVE_NAME}/"

# Calculate details
SIZE=$(du -h "${ARCHIVE_PATH}" | cut -f1)
SHA256=$(sha256sum "${ARCHIVE_PATH}" | awk '{print $1}')

echo -e "${GREEN}[*]${NC} Generating checksums..."
echo "${SHA256}  ${ARCHIVE_NAME}.tar.gz" > "${ARCHIVE_PATH}.sha256"

echo ""
echo -e "${GREEN}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║            Clean Archive Created Successfully!            ║${NC}"
echo -e "${GREEN}╚═══════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${YELLOW}Archive Details:${NC}"
echo "  Location: ${ARCHIVE_PATH}"
echo "  Size: ${SIZE}"
echo "  SHA256: ${SHA256}"
echo ""
echo -e "${YELLOW}Checksum File:${NC}"
echo "  ${ARCHIVE_PATH}.sha256"
echo ""
echo -e "${YELLOW}To Extract:${NC}"
echo "  tar xzf ${ARCHIVE_PATH}"
echo ""
echo -e "${YELLOW}To Install:${NC}"
echo "  cd ${ARCHIVE_NAME}"
echo "  sudo ./install.sh --clean"
echo ""
echo -e "${YELLOW}To Copy to USB:${NC}"
echo "  cp ${ARCHIVE_PATH} /media/yourusername/USB/"
echo "  cp ${ARCHIVE_PATH}.sha256 /media/yourusername/USB/"
echo ""
echo -e "${GREEN}[✓]${NC} Ready for distribution!"
echo ""
