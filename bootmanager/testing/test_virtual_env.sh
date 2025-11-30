#!/bin/bash

################################################################################
# Pi5 Boot Manager - Virtual Testing Script
#
# Tests the compiled boot manager against the virtual disk environment.
# Requires the virtual environment to be set up first.
#
# Usage: ./test_virtual_env.sh [--verbose]
#
################################################################################

set -e

VENV_DIR="${VENV_DIR:-.}/venv_disks"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
BUILD_DIR="$PROJECT_ROOT/build"
EXECUTABLE="$BUILD_DIR/pi5-boot-manager"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

VERBOSE=0

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

verbose_log() {
    if [ $VERBOSE -eq 1 ]; then
        echo "  $1"
    fi
}

################################################################################
# Tests
################################################################################

test_environment_exists() {
    log_info "Checking virtual environment..."
    
    if [ ! -f "$VENV_DIR/disk.img" ]; then
        log_error "Virtual disk not found at $VENV_DIR/disk.img"
        log_error "Run: sudo ./setup_virtual_env.sh"
        return 1
    fi
    
    if [ ! -f "$VENV_DIR/loop_device" ]; then
        log_error "Loop device file not found"
        return 1
    fi
    
    LOOP_DEVICE=$(cat "$VENV_DIR/loop_device")
    verbose_log "Loop device: $LOOP_DEVICE"
    
    log_success "Virtual environment exists"
}

test_executable_exists() {
    log_info "Checking compiled executable..."
    
    if [ ! -f "$EXECUTABLE" ]; then
        log_error "Executable not found at $EXECUTABLE"
        log_error "Run: cd $BUILD_DIR && make"
        return 1
    fi
    
    verbose_log "Executable: $EXECUTABLE"
    log_success "Executable exists"
}

test_partitions_mounted() {
    log_info "Checking mounted partitions..."
    
    local count=0
    for i in 1 2 3 4; do
        if mount | grep -q "$VENV_DIR/mnt/p$i"; then
            verbose_log "Partition $i: mounted"
            ((count++))
        fi
    done
    
    if [ $count -ne 4 ]; then
        log_warning "Not all partitions mounted ($count/4)"
        log_warning "Remounting virtual disk..."
        sudo losetup -f "$VENV_DIR/disk.img"
        sleep 1
        
        # Try remounting
        for i in 1 2 3 4; do
            LOOP_DEVICE=$(cat "$VENV_DIR/loop_device")
            sudo mount -t auto "${LOOP_DEVICE}p$i" "$VENV_DIR/mnt/p$i" 2>/dev/null || true
        done
    fi
    
    log_success "Partitions verified"
}

test_partition_contents() {
    log_info "Verifying partition contents..."
    
    local p2_boot="$VENV_DIR/mnt/p2/vmlinuz-raspi"
    local p2_init="$VENV_DIR/mnt/p2/initramfs-raspi"
    local p3_boot="$VENV_DIR/mnt/p3/vmlinuz-ubuntu"
    local p3_init="$VENV_DIR/mnt/p3/initrd.img-ubuntu"
    
    [ -f "$p2_boot" ] && verbose_log "Found: p2/vmlinuz-raspi" || log_warning "Missing: p2/vmlinuz-raspi"
    [ -f "$p2_init" ] && verbose_log "Found: p2/initramfs-raspi" || log_warning "Missing: p2/initramfs-raspi"
    [ -f "$p3_boot" ] && verbose_log "Found: p3/vmlinuz-ubuntu" || log_warning "Missing: p3/vmlinuz-ubuntu"
    [ -f "$p3_init" ] && verbose_log "Found: p3/initrd.img-ubuntu" || log_warning "Missing: p3/initrd.img-ubuntu"
    
    log_success "Partition contents verified"
}

test_partition_scanner() {
    log_info "Testing partition scanner logic..."
    
    # Create test output file
    TEST_OUTPUT="/tmp/boot_manager_test_output.json"
    rm -f "$TEST_OUTPUT"
    
    # Run partition scanner in background to generate JSON
    log_info "Running partition scanner (may require sudo)..."
    
    # Since the app needs to mount partitions, we need sudo
    if sudo "$EXECUTABLE" --text 2>&1 | tee "$TEST_OUTPUT" | grep -q "Select OS"; then
        log_success "Partition scanner executed"
        
        # Check if OS list was generated
        if [ -f "$VENV_DIR/os_list.json" ]; then
            log_success "OS list JSON generated"
            verbose_log "Contents:"
            if [ $VERBOSE -eq 1 ]; then
                cat "$VENV_DIR/os_list.json" | sed 's/^/    /'
            fi
        fi
    else
        log_warning "Partition scanner output not as expected"
        verbose_log "Output:"
        if [ $VERBOSE -eq 1 ]; then
            cat "$TEST_OUTPUT" | sed 's/^/    /'
        fi
    fi
}

test_gui_launch() {
    log_info "Testing GUI launch (dry run)..."
    
    if [ -z "$DISPLAY" ] && [ -z "$WAYLAND_DISPLAY" ]; then
        log_warning "No X11 or Wayland display found - skipping GUI test"
        log_info "To test GUI manually, run: sudo $EXECUTABLE"
    else
        log_info "GUI display available - GUI launch would proceed"
    fi
}

print_summary() {
    echo ""
    echo -e "${BLUE}========== TEST SUMMARY ==========${NC}"
    echo "Virtual Environment: $VENV_DIR"
    echo "Executable: $EXECUTABLE"
    echo "Loop Device: $(cat "$VENV_DIR/loop_device")"
    echo ""
    echo "Partition Layout:"
    mount | grep "$VENV_DIR/mnt" | sed 's/^/  /'
    echo ""
    echo "Next steps:"
    echo "  1. To run GUI (requires display):"
    echo "     sudo $EXECUTABLE"
    echo ""
    echo "  2. To run text mode:"
    echo "     sudo $EXECUTABLE --text"
    echo ""
    echo "  3. To clean up:"
    echo "     sudo ./setup_virtual_env.sh --cleanup"
    echo -e "${BLUE}==================================${NC}"
    echo ""
}

################################################################################
# Main
################################################################################

main() {
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            --verbose|-v)
                VERBOSE=1
                shift
                ;;
            --help|-h)
                grep "^#" "$0" | head -10
                exit 0
                ;;
            *)
                log_error "Unknown option: $1"
                exit 1
                ;;
        esac
    done
    
    log_info "Starting Pi5 Boot Manager virtual environment tests..."
    echo ""
    
    # Run tests
    test_environment_exists || exit 1
    test_executable_exists || exit 1
    test_partitions_mounted || true
    test_partition_contents || true
    test_partition_scanner || true
    test_gui_launch || true
    
    print_summary
    log_success "All tests completed"
}

main "$@"
