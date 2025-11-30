#!/bin/bash
# Portable USB Installer for Raspberry Pi Flasher - Blue Edition
# Can be run from USB stick, SD card, or any location
# Automatically detects and adapts to the environment

set -e

# Colors
BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

# Detect if running from USB/removable media
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IS_REMOVABLE=0

# Check if we're on removable media
if mount | grep -q "$(df "$SCRIPT_DIR" | tail -1 | awk '{print $1}').*type vfat\|type exfat\|type ntfs"; then
    IS_REMOVABLE=1
fi

print_banner() {
    clear
    echo -e "${BLUE}╔═══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║                                                           ║${NC}"
    echo -e "${BLUE}║      ${GREEN}Raspberry Pi Flasher - Blue Edition${BLUE}             ║${NC}"
    echo -e "${BLUE}║                                                           ║${NC}"
    echo -e "${BLUE}║           Portable USB Installation System               ║${NC}"
    echo -e "${BLUE}║                                                           ║${NC}"
    echo -e "${BLUE}╚═══════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    if [ $IS_REMOVABLE -eq 1 ]; then
        echo -e "${GREEN}[✓]${NC} Running from removable media"
    else
        echo -e "${YELLOW}[i]${NC} Running from: $SCRIPT_DIR"
    fi
    echo ""
}

check_system() {
    echo -e "${BLUE}[*]${NC} Checking system compatibility..."
    
    # Check OS
    if [ ! -f /etc/os-release ]; then
        echo -e "${RED}[✗]${NC} Not a Linux system"
        exit 1
    fi
    
    source /etc/os-release
    echo -e "${GREEN}[✓]${NC} OS: $PRETTY_NAME"
    
    # Check architecture
    ARCH=$(uname -m)
    echo -e "${GREEN}[✓]${NC} Architecture: $ARCH"
    
    if [ "$ARCH" != "x86_64" ] && [ "$ARCH" != "aarch64" ] && [ "$ARCH" != "armv7l" ]; then
        echo -e "${YELLOW}[!]${NC} Warning: Unsupported architecture - may not work"
    fi
    
    # Check if running as root
    if [ "$EUID" -ne 0 ]; then
        echo -e "${YELLOW}[!]${NC} Not running as root (will need sudo for installation)"
    else
        echo -e "${GREEN}[✓]${NC} Running with root privileges"
    fi
    
    echo ""
}

show_menu() {
    echo -e "${YELLOW}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${YELLOW}  What would you like to do?${NC}"
    echo -e "${YELLOW}═══════════════════════════════════════════════════════════${NC}"
    echo ""
    echo "  1) Install to this computer (permanent)"
    echo "  2) Run portable mode (no installation)"
    echo "  3) Install to another computer (copy to new location)"
    echo "  4) View system requirements"
    echo "  5) Exit"
    echo ""
    read -p "Enter choice [1-5]: " choice
    echo ""
}

install_permanent() {
    echo -e "${BLUE}[*]${NC} Starting permanent installation..."
    echo ""
    
    if [ "$EUID" -ne 0 ]; then
        echo -e "${YELLOW}[!]${NC} Installation requires root privileges"
        echo -e "${GREEN}[*]${NC} Restarting with sudo..."
        sudo "$0" --install-permanent
        exit $?
    fi
    
    cd "$SCRIPT_DIR"
    
    # Run the standard installer
    if [ -f ./install.sh ]; then
        ./install.sh --clean
    else
        echo -e "${RED}[✗]${NC} install.sh not found!"
        exit 1
    fi
    
    echo ""
    echo -e "${GREEN}╔═══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║              Installation Complete!                       ║${NC}"
    echo -e "${GREEN}╚═══════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo "Run from anywhere with: rpiflasher"
    echo ""
}

run_portable() {
    echo -e "${BLUE}[*]${NC} Running in portable mode..."
    echo ""
    
    cd "$SCRIPT_DIR"
    
    # Check if already built
    if [ ! -f ./build/rpi-imager ]; then
        echo -e "${YELLOW}[!]${NC} Application not built yet"
        echo -e "${BLUE}[*]${NC} Building now (this may take a few minutes)..."
        
        if [ "$EUID" -ne 0 ]; then
            echo -e "${YELLOW}[!]${NC} Build requires root privileges"
            sudo bash -c "cd '$SCRIPT_DIR' && mkdir -p build && cd build && cmake ../src && make -j\$(nproc)"
        else
            mkdir -p build && cd build && cmake ../src && make -j$(nproc)
        fi
    fi
    
    echo -e "${GREEN}[*]${NC} Starting Raspberry Pi Flasher..."
    echo ""
    
    # Run with proper privileges
    if [ "$EUID" -ne 0 ]; then
        echo -e "${YELLOW}[!]${NC} Need root access for device operations"
        sudo DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY ./build/rpi-imager
    else
        DISPLAY=${DISPLAY:-:0} ./build/rpi-imager
    fi
}

copy_to_location() {
    echo -e "${BLUE}[*]${NC} Copy to new location..."
    echo ""
    read -p "Enter destination path (e.g., /media/usb/rpiflasher): " dest_path
    
    if [ -z "$dest_path" ]; then
        echo -e "${RED}[✗]${NC} No path specified"
        return
    fi
    
    echo -e "${BLUE}[*]${NC} Copying to: $dest_path"
    mkdir -p "$dest_path"
    rsync -av --progress "$SCRIPT_DIR/" "$dest_path/" \
        --exclude='build' \
        --exclude='.git' \
        --exclude='*.o'
    
    chmod +x "$dest_path/portable-installer.sh"
    
    echo -e "${GREEN}[✓]${NC} Copied successfully!"
    echo ""
    echo "To run from new location:"
    echo "  cd $dest_path"
    echo "  ./portable-installer.sh"
    echo ""
}

show_requirements() {
    echo -e "${YELLOW}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${YELLOW}  System Requirements${NC}"
    echo -e "${YELLOW}═══════════════════════════════════════════════════════════${NC}"
    echo ""
    echo "Minimum Requirements:"
    echo "  • OS: Linux (Debian/Ubuntu recommended)"
    echo "  • Architecture: x86_64 or ARM64"
    echo "  • RAM: 2GB minimum, 4GB recommended"
    echo "  • Disk: 500MB for installation"
    echo ""
    echo "Dependencies (auto-checked during install):"
    echo "  • Qt6 (≥6.8): qt6-base-dev, qt6-declarative-dev, qt6-svg-dev"
    echo "  • Build: cmake, g++, make, pkg-config"
    echo "  • Libraries: libarchive-dev, libcurl4-openssl-dev, liblzma-dev"
    echo ""
    echo "Features:"
    echo "  ✓ Multi-OS Setup with auto/manual partitioning"
    echo "  ✓ Boot Manager automatically installs for multi-OS"
    echo "  ✓ Partition-level writing"
    echo "  ✓ Blue & White theme"
    echo ""
    read -p "Press Enter to continue..."
    echo ""
}

# Handle command line arguments
if [ "$1" == "--install-permanent" ]; then
    print_banner
    check_system
    install_permanent
    exit 0
fi

# Main menu loop
while true; do
    print_banner
    check_system
    show_menu
    
    case $choice in
        1)
            install_permanent
            break
            ;;
        2)
            run_portable
            read -p "Press Enter to continue..."
            ;;
        3)
            copy_to_location
            read -p "Press Enter to continue..."
            ;;
        4)
            show_requirements
            ;;
        5)
            echo -e "${GREEN}[✓]${NC} Goodbye!"
            exit 0
            ;;
        *)
            echo -e "${RED}[✗]${NC} Invalid choice"
            sleep 2
            ;;
    esac
done
