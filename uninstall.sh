#!/bin/bash
# r.piflasher Blue Edition - Uninstallation Script

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

INSTALL_DIR="/opt/rpiflasher"
DESKTOP_FILE="/usr/share/applications/rpiflasher.desktop"
ICON_FILE="/usr/share/icons/hicolor/128x128/apps/rpiflasher.png"
POLKIT_FILE="/usr/share/polkit-1/actions/com.raspberrypi.rpiflasher.policy"
SYMLINK="/usr/local/bin/rpiflasher"

print_status() {
    echo -e "${BLUE}[*]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[✓]${NC} $1"
}

print_error() {
    echo -e "${RED}[✗]${NC} $1"
}

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    print_error "This script must be run as root (use sudo)"
    exit 1
fi

echo -e "${BLUE}"
echo "╔═══════════════════════════════════════════════════════════╗"
echo "║     r.piflasher Blue Edition - Uninstall Script          ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo -e "${NC}"
echo ""

# Confirm uninstallation
read -p "Are you sure you want to uninstall r.piflasher? (y/N): " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    print_status "Uninstallation cancelled"
    exit 0
fi

echo ""
print_status "Uninstalling r.piflasher Blue Edition..."
echo ""

# Remove installation directory
if [ -d "$INSTALL_DIR" ]; then
    print_status "Removing installation directory..."
    rm -rf "$INSTALL_DIR"
    print_success "Installation directory removed"
fi

# Remove symlink
if [ -L "$SYMLINK" ]; then
    print_status "Removing symlink..."
    rm -f "$SYMLINK"
    print_success "Symlink removed"
fi

# Remove desktop entry
if [ -f "$DESKTOP_FILE" ]; then
    print_status "Removing desktop entry..."
    rm -f "$DESKTOP_FILE"
    print_success "Desktop entry removed"
fi

# Remove icon
if [ -f "$ICON_FILE" ]; then
    print_status "Removing icon..."
    rm -f "$ICON_FILE"
    print_success "Icon removed"
fi

# Remove polkit policy
if [ -f "$POLKIT_FILE" ]; then
    print_status "Removing polkit policy..."
    rm -f "$POLKIT_FILE"
    print_success "Polkit policy removed"
fi

# Update desktop database
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database /usr/share/applications 2>/dev/null || true
fi

echo ""
echo -e "${GREEN}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║        Uninstallation Completed Successfully!            ║${NC}"
echo -e "${GREEN}╚═══════════════════════════════════════════════════════════╝${NC}"
echo ""
print_success "r.piflasher Blue Edition has been removed from your system"
echo ""
