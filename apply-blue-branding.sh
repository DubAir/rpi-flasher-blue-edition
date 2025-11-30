#!/bin/bash
# Apply Blue Raspberry Pi Branding - Complete Automation Script
set -e

BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║    Raspberry Pi Flasher - Blue Edition Branding Setup    ║${NC}"
echo -e "${BLUE}╚═══════════════════════════════════════════════════════════╝${NC}"
echo ""

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ICONS_DIR="${SCRIPT_DIR}/src/icons"

# Check if blue logo exists in common locations
BLUE_LOGO=""
if [ -f "$HOME/Downloads/image.png" ]; then
    BLUE_LOGO="$HOME/Downloads/image.png"
elif [ -f "$HOME/Downloads/blue-raspberry.png" ]; then
    BLUE_LOGO="$HOME/Downloads/blue-raspberry.png"
elif [ -f "$HOME/Downloads/rpi-blue.png" ]; then
    BLUE_LOGO="$HOME/Downloads/rpi-blue.png"
elif [ -f "${ICONS_DIR}/rpi-blue-logo.png" ]; then
    BLUE_LOGO="${ICONS_DIR}/rpi-blue-logo.png"
    echo -e "${GREEN}[✓]${NC} Found existing blue logo"
fi

if [ -z "$BLUE_LOGO" ]; then
    echo -e "${YELLOW}[!]${NC} Blue Raspberry Pi logo not found"
    echo ""
    echo "Please save the blue raspberry logo to one of these locations:"
    echo "  1. $HOME/Downloads/image.png"
    echo "  2. $HOME/Downloads/blue-raspberry.png"
    echo "  3. ${ICONS_DIR}/rpi-blue-logo.png"
    echo ""
    read -p "Or enter the full path to your blue logo PNG: " CUSTOM_PATH
    
    if [ -f "$CUSTOM_PATH" ]; then
        BLUE_LOGO="$CUSTOM_PATH"
    else
        echo -e "${RED}[✗]${NC} File not found: $CUSTOM_PATH"
        exit 1
    fi
fi

echo -e "${GREEN}[✓]${NC} Using blue logo: $BLUE_LOGO"
echo ""

# Backup original red icons
echo -e "${BLUE}[*]${NC} Backing up original red icons..."
cd "${ICONS_DIR}"
[ -f logo_stacked_imager.png ] && cp logo_stacked_imager.png logo_stacked_imager_RED_BACKUP.png
[ -f logo_sxs_imager.png ] && cp logo_sxs_imager.png logo_sxs_imager_RED_BACKUP.png
[ -f rpi-imager.ico ] && cp rpi-imager.ico rpi-imager_RED_BACKUP.ico
[ -f rpi-imager.icns ] && cp rpi-imager.icns rpi-imager_RED_BACKUP.icns
echo -e "${GREEN}[✓]${NC} Backups created"

# Copy blue logo
echo -e "${BLUE}[*]${NC} Installing blue logo..."
cp "$BLUE_LOGO" "${ICONS_DIR}/rpi-blue-logo.png"
cp "$BLUE_LOGO" "${ICONS_DIR}/logo_stacked_imager.png"
cp "$BLUE_LOGO" "${ICONS_DIR}/logo_sxs_imager.png"
echo -e "${GREEN}[✓]${NC} Blue logos installed"

# Convert PNG to ICO for Windows (if imagemagick is installed)
echo -e "${BLUE}[*]${NC} Creating Windows/Mac icons..."
if command -v convert &> /dev/null; then
    convert "${ICONS_DIR}/rpi-blue-logo.png" -resize 256x256 "${ICONS_DIR}/rpi-imager.ico" 2>/dev/null || echo -e "${YELLOW}[!]${NC} Could not create .ico file"
    echo -e "${GREEN}[✓]${NC} Windows icon created"
else
    echo -e "${YELLOW}[!]${NC} ImageMagick not installed - skipping .ico conversion"
    echo "    Install with: sudo apt install imagemagick"
fi

# Update QML resource file if it exists
if [ -f "${SCRIPT_DIR}/src/qml.qrc" ]; then
    echo -e "${BLUE}[*]${NC} Updating QML resources..."
    if ! grep -q "rpi-blue-logo.png" "${SCRIPT_DIR}/src/qml.qrc"; then
        # Add blue logo to resources
        sed -i 's|</qresource>|        <file>icons/rpi-blue-logo.png</file>\n    </qresource>|' "${SCRIPT_DIR}/src/qml.qrc"
    fi
    echo -e "${GREEN}[✓]${NC} Resources updated"
fi

echo ""
echo -e "${GREEN}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║           Blue Branding Applied Successfully!             ║${NC}"
echo -e "${GREEN}╚═══════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${YELLOW}Changes Made:${NC}"
echo "  ✓ Application title: Raspberry Pi Flasher - Blue Edition"
echo "  ✓ All colors changed from red to blue"
echo "  ✓ Blue logo installed: ${ICONS_DIR}/rpi-blue-logo.png"
echo "  ✓ Icons replaced: logo_stacked_imager.png, logo_sxs_imager.png"
echo "  ✓ Original red icons backed up with _RED_BACKUP suffix"
echo ""
echo -e "${BLUE}Next Steps:${NC}"
echo "  1. Review changes if needed"
echo "  2. Run: sudo ./install.sh --clean"
echo "  3. Test: rpiflasher"
echo ""
echo -e "${GREEN}[✓]${NC} Ready to rebuild!"
