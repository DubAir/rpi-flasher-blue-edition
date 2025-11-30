#!/bin/bash
# Create Portable USB Package for Raspberry Pi Flasher - Blue Edition
# This creates a complete package ready for USB/SD card deployment

set -e

BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${BLUE}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║   Creating Portable USB Package - Blue Edition           ║${NC}"
echo -e "${BLUE}╚═══════════════════════════════════════════════════════════╝${NC}"
echo ""

VERSION="1.0.1-blue"
PACKAGE_NAME="rpiflasher-portable-${VERSION}"
PACKAGE_DIR="/tmp/${PACKAGE_NAME}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo -e "${GREEN}[*]${NC} Preparing portable package..."
rm -rf "${PACKAGE_DIR}"
mkdir -p "${PACKAGE_DIR}"

# Copy all source files
echo -e "${GREEN}[*]${NC} Copying source files..."
rsync -a --exclude='build' \
         --exclude='.git' \
         --exclude='qt-build' \
         --exclude='qt-src' \
         --exclude='.vscode' \
         --exclude='*.zip' \
         --exclude='*.tar.gz' \
         "${SCRIPT_DIR}/" "${PACKAGE_DIR}/"

# Make scripts executable
chmod +x "${PACKAGE_DIR}"/*.sh

# Create USB-specific README
cat > "${PACKAGE_DIR}/USB_README.txt" << 'EOF'
╔═══════════════════════════════════════════════════════════╗
║  Raspberry Pi Flasher - Blue Edition (Portable USB)      ║
╚═══════════════════════════════════════════════════════════╝

🎉 PORTABLE INSTALLER - Run from USB/SD Card!

✨ FEATURES:
  • Multi-OS Setup (automatic or manual partitioning)
  • Boot Manager (auto-installs for multi-OS configurations)
  • Partition-level writing
  • Blue & White theme
  • Portable - no installation required!

📋 QUICK START:

  1. Simply run:
     ./portable-installer.sh

  2. Choose your option:
     • Install permanently to computer
     • Run portable (no installation)
     • Copy to another location

🔧 BOOT MANAGER:
  The boot manager automatically installs when you:
  • Select "Multi-OS Setup" option
  • Choose multiple OS installations
  • Confirmed by the wizard during write process

💾 TO COPY TO SD CARD / NVME:
  1. Run: ./portable-installer.sh
  2. Select option 3 (Copy to another location)
  3. Enter: /media/yourusername/sdcard/rpiflasher
  4. The entire package copies over
  5. Run from the new location!

📚 SYSTEM REQUIREMENTS:
  • Linux (Debian/Ubuntu recommended)
  • Qt6 (≥6.8)
  • 500MB disk space
  • Root access for device operations

🚀 RUNNING FROM SD/NVME:
  cd /media/your-sd-card/rpiflasher
  ./portable-installer.sh

📝 FILES INCLUDED:
  • portable-installer.sh - Main menu system
  • install.sh - Permanent installer
  • create-blue-logo.sh - Logo generator
  • apply-blue-branding.sh - Branding tool
  • bootmanager/ - Boot manager (auto-installs)
  • src/ - Full source code

🎨 BRANDING:
  All red elements changed to blue!
  Title: "Raspberry Pi Flasher - Blue Edition"

⚠️ NOTES:
  • Requires root (sudo) for device access
  • Boot manager installs automatically for multi-OS
  • Can run directly from USB without installation
  • Completely portable and self-contained

🆘 SUPPORT:
  For issues or questions, see INSTALL_README.md

Created: $(date)
Version: 1.0.1 Blue Edition
EOF

# Create autorun script for convenience
cat > "${PACKAGE_DIR}/AUTORUN.sh" << 'EOF'
#!/bin/bash
# Quick Launch Script
cd "$(dirname "$0")"
./portable-installer.sh
EOF
chmod +x "${PACKAGE_DIR}/AUTORUN.sh"

# Create checksums
echo -e "${GREEN}[*]${NC} Generating checksums..."
cd "${PACKAGE_DIR}"
find . -type f \( -name "*.cpp" -o -name "*.h" -o -name "*.qml" -o -name "*.py" -o -name "*.sh" \) \
    -exec sha256sum {} \; > CHECKSUMS.txt

# Create the portable archive
echo -e "${GREEN}[*]${NC} Creating portable archive..."
cd /tmp
tar czf "${PACKAGE_NAME}.tar.gz" "${PACKAGE_NAME}"

# Calculate size and checksum
SIZE=$(du -h "${PACKAGE_NAME}.tar.gz" | cut -f1)
SHA256=$(sha256sum "${PACKAGE_NAME}.tar.gz" | awk '{print $1}')

echo ""
echo -e "${GREEN}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║         Portable USB Package Created Successfully!        ║${NC}"
echo -e "${GREEN}╚═══════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${YELLOW}Package Details:${NC}"
echo "  File: /tmp/${PACKAGE_NAME}.tar.gz"
echo "  Size: ${SIZE}"
echo "  SHA256: ${SHA256}"
echo ""
echo -e "${YELLOW}To Copy to USB/SD:${NC}"
echo "  1. Insert USB stick or SD card"
echo "  2. Run:"
echo "     tar xzf /tmp/${PACKAGE_NAME}.tar.gz -C /media/yourusername/usbstick/"
echo "  3. Safely eject USB/SD"
echo "  4. On target system:"
echo "     cd /media/usbstick/${PACKAGE_NAME}"
echo "     ./portable-installer.sh"
echo ""
echo -e "${YELLOW}Features:${NC}"
echo "  ✓ Runs directly from USB/SD (no installation needed)"
echo "  ✓ Boot manager auto-installs for multi-OS setups"
echo "  ✓ Complete blue branding"
echo "  ✓ User-friendly menu system"
echo "  ✓ Copy to multiple locations"
echo ""
echo -e "${GREEN}[✓]${NC} Ready for portable deployment!"
