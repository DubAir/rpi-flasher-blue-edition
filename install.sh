#!/bin/bash
# r.piflasher Blue Edition - Easy Installation Script
# This script automates the build and installation process

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script configuration
INSTALL_DIR="/opt/rpiflasher"
DESKTOP_FILE="/usr/share/applications/rpiflasher.desktop"
ICON_FILE="/usr/share/icons/hicolor/128x128/apps/rpiflasher.png"
BUILD_TYPE="Release"
CLEAN_BUILD=0

# Print colored message
print_status() {
    echo -e "${BLUE}[*]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[✓]${NC} $1"
}

print_error() {
    echo -e "${RED}[✗]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[!]${NC} $1"
}

# Print banner
print_banner() {
    echo -e "${BLUE}"
    echo "╔═══════════════════════════════════════════════════════════╗"
    echo "║     r.piflasher Blue Edition - Installation Script       ║"
    echo "║       Custom Raspberry Pi Imager with Multi-OS Setup     ║"
    echo "╚═══════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

# Check if running as root
check_root() {
    if [ "$EUID" -ne 0 ]; then
        print_error "This script must be run as root (use sudo)"
        exit 1
    fi
}

# Parse command line arguments
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --clean)
                CLEAN_BUILD=1
                print_status "Clean build enabled"
                shift
                ;;
            --debug)
                BUILD_TYPE="Debug"
                print_status "Debug build enabled"
                shift
                ;;
            --prefix=*)
                INSTALL_DIR="${1#*=}"
                print_status "Custom install directory: $INSTALL_DIR"
                shift
                ;;
            --help)
                echo "Usage: sudo ./install.sh [OPTIONS]"
                echo ""
                echo "Options:"
                echo "  --clean          Clean build directory before building"
                echo "  --debug          Build in debug mode instead of release"
                echo "  --prefix=PATH    Install to custom directory (default: /opt/rpiflasher)"
                echo "  --help           Show this help message"
                exit 0
                ;;
            *)
                print_error "Unknown option: $1"
                echo "Use --help for usage information"
                exit 1
                ;;
        esac
    done
}

# Check dependencies
check_dependencies() {
    print_status "Checking dependencies..."
    
    local missing_deps=()
    
    # Check for required build tools
    command -v cmake >/dev/null 2>&1 || missing_deps+=("cmake")
    command -v g++ >/dev/null 2>&1 || missing_deps+=("g++")
    command -v make >/dev/null 2>&1 || missing_deps+=("build-essential")
    command -v pkg-config >/dev/null 2>&1 || missing_deps+=("pkg-config")
    
    # Check for Qt6
    if ! pkg-config --exists Qt6Core 2>/dev/null; then
        print_warning "Qt6 not found in pkg-config, checking for qmake6..."
        if ! command -v qmake6 >/dev/null 2>&1; then
            missing_deps+=("qt6-base-dev")
        fi
    fi
    
    # Check for Qt6 additional modules
    pkg-config --exists Qt6Quick 2>/dev/null || missing_deps+=("qt6-declarative-dev")
    pkg-config --exists Qt6Svg 2>/dev/null || missing_deps+=("qt6-svg-dev")
    pkg-config --exists Qt6Network 2>/dev/null || missing_deps+=("qt6-base-dev")
    
    # Optional but recommended: Qt6 Linguist Tools for translations
    if ! pkg-config --exists Qt6LinguistTools 2>/dev/null; then
        print_warning "Qt6LinguistTools not found - translations will be disabled"
        print_warning "Install qt6-l10n-tools for translation support (optional)"
    fi
    
    # Check for other required libraries
    pkg-config --exists libarchive 2>/dev/null || missing_deps+=("libarchive-dev")
    pkg-config --exists libcurl 2>/dev/null || missing_deps+=("libcurl4-openssl-dev")
    pkg-config --exists liblzma 2>/dev/null || missing_deps+=("liblzma-dev")
    
    if [ ${#missing_deps[@]} -gt 0 ]; then
        print_error "Missing dependencies detected!"
        echo ""
        echo "Please install the following packages:"
        echo ""
        echo "  sudo apt update"
        echo "  sudo apt install -y ${missing_deps[*]}"
        echo ""
        exit 1
    fi
    
    print_success "All dependencies satisfied"
}

# Clean build directory
clean_build() {
    if [ $CLEAN_BUILD -eq 1 ] && [ -d "build" ]; then
        print_status "Cleaning build directory..."
        rm -rf build
        print_success "Build directory cleaned"
    fi
}

# Build the application
build_app() {
    print_status "Building r.piflasher Blue Edition..."
    
    # Create build directory
    mkdir -p build
    cd build
    
    # Configure with CMake
    print_status "Configuring with CMake..."
    cmake ../src \
        -DCMAKE_BUILD_TYPE=$BUILD_TYPE \
        -DCMAKE_INSTALL_PREFIX=$INSTALL_DIR \
        || {
            print_error "CMake configuration failed"
            exit 1
        }
    
    # Build
    print_status "Compiling (this may take a few minutes)..."
    make -j$(nproc) || {
        print_error "Build failed"
        exit 1
    }
    
    cd ..
    print_success "Build completed successfully"
}

# Install the application
install_app() {
    print_status "Installing r.piflasher Blue Edition..."
    
    # Create installation directory
    mkdir -p "$INSTALL_DIR"
    
    # Install binary
    print_status "Installing binary..."
    install -m 755 build/rpi-imager "$INSTALL_DIR/rpiflasher"
    
    # Copy boot manager
    print_status "Installing boot manager..."
    cp -r bootmanager "$INSTALL_DIR/"
    chmod +x "$INSTALL_DIR/bootmanager/boot_manager.py"
    
    # Create symlink in /usr/local/bin for easy access
    print_status "Creating symlink..."
    ln -sf "$INSTALL_DIR/rpiflasher" /usr/local/bin/rpiflasher
    
    print_success "Application installed to $INSTALL_DIR"
}

# Install desktop entry
install_desktop_entry() {
    print_status "Installing desktop entry..."
    
    # Create desktop file
    cat > "$DESKTOP_FILE" << EOF
[Desktop Entry]
Name=r.piflasher Blue Edition
Comment=Custom Raspberry Pi Imager with Multi-OS Setup
Exec=pkexec $INSTALL_DIR/rpiflasher
Icon=rpiflasher
Terminal=false
Type=Application
Categories=Utility;System;
Keywords=raspberry;pi;imager;flash;sd;nvme;multi-os;
StartupNotify=true
EOF
    
    chmod 644 "$DESKTOP_FILE"
    
    # Install icon (if exists)
    if [ -f "src/icons/rpi-imager.png" ]; then
        mkdir -p "$(dirname "$ICON_FILE")"
        cp "src/icons/rpi-imager.png" "$ICON_FILE"
        print_success "Desktop entry installed"
    elif [ -f "debian/rpi-imager.png" ]; then
        mkdir -p "$(dirname "$ICON_FILE")"
        cp "debian/rpi-imager.png" "$ICON_FILE"
        print_success "Desktop entry installed"
    else
        print_warning "Icon not found, desktop entry created without icon"
    fi
    
    # Update desktop database
    if command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database /usr/share/applications 2>/dev/null || true
    fi
}

# Create polkit policy for privileged access
install_polkit_policy() {
    print_status "Installing polkit policy..."
    
    local policy_file="/usr/share/polkit-1/actions/com.raspberrypi.rpiflasher.policy"
    
    cat > "$policy_file" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE policyconfig PUBLIC
 "-//freedesktop//DTD PolicyKit Policy Configuration 1.0//EN"
 "http://www.freedesktop.org/standards/PolicyKit/1.0/policyconfig.dtd">
<policyconfig>
  <action id="com.raspberrypi.rpiflasher">
    <description>Run r.piflasher Blue Edition</description>
    <message>Authentication is required to write images to storage devices</message>
    <defaults>
      <allow_any>auth_admin</allow_any>
      <allow_inactive>auth_admin</allow_inactive>
      <allow_active>auth_admin_keep</allow_active>
    </defaults>
    <annotate key="org.freedesktop.policykit.exec.path">$INSTALL_DIR/rpiflasher</annotate>
    <annotate key="org.freedesktop.policykit.exec.allow_gui">true</annotate>
  </action>
</policyconfig>
EOF
    
    chmod 644 "$policy_file"
    print_success "Polkit policy installed"
}

# Print installation summary
print_summary() {
    echo ""
    echo -e "${GREEN}╔═══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║           Installation Completed Successfully!           ║${NC}"
    echo -e "${GREEN}╚═══════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo "Installation Details:"
    echo "  • Binary installed to: $INSTALL_DIR/rpiflasher"
    echo "  • Boot manager: $INSTALL_DIR/bootmanager/"
    echo "  • Symlink created: /usr/local/bin/rpiflasher"
    echo "  • Desktop entry: $DESKTOP_FILE"
    echo ""
    echo "How to run:"
    echo "  • From terminal: rpiflasher"
    echo "  • From GUI: Search for 'r.piflasher Blue Edition' in application menu"
    echo "  • From file manager: Right-click and select 'Open with r.piflasher'"
    echo ""
    echo "Features:"
    echo "  ✓ Multi-OS Setup with auto/manual partitioning"
    echo "  ✓ Custom Pi5 Boot Manager integration"
    echo "  ✓ Partition-level writing support"
    echo "  ✓ All original Raspberry Pi Imager features"
    echo ""
    print_success "Ready to flash! 🚀"
    echo ""
}

# Main installation process
main() {
    print_banner
    
    # Parse command line arguments
    parse_args "$@"
    
    # Check if running as root
    check_root
    
    # Get the actual user who invoked sudo
    ACTUAL_USER="${SUDO_USER:-$USER}"
    
    print_status "Installing as root for user: $ACTUAL_USER"
    echo ""
    
    # Check dependencies
    check_dependencies
    echo ""
    
    # Clean build if requested
    clean_build
    
    # Build the application
    build_app
    echo ""
    
    # Install the application
    install_app
    echo ""
    
    # Install desktop entry
    install_desktop_entry
    echo ""
    
    # Install polkit policy
    install_polkit_policy
    echo ""
    
    # Print summary
    print_summary
}

# Run main function with all arguments
main "$@"
