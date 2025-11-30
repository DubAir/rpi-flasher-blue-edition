#!/usr/bin/env python3
"""
Pi5 Boot Manager - Python Implementation
Purpose: Enumerate block devices, detect bootable OS partitions, and provide
         a text-based menu for OS selection on Raspberry Pi.

Design: Modular structure for easy C++ porting later
- list_partitions(): Enumerate all block devices and partitions
- scan_partition(): Deep-scan partition for OS detection
- build_menu(): Interactive text-based menu using curses
- Main entry point with error handling

Author: Pi5 Boot Manager Project
License: [Your License]
"""

import json
import os
import sys
import subprocess
import re
from pathlib import Path
from typing import List, Dict, Optional, Tuple
import tempfile
import logging

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)


# ============================================================================
# DATA STRUCTURES
# ============================================================================

class OSEntry:
    """Represents a detected operating system."""
    def __init__(self, name: str, partition: str, kernel: str, 
                 initrd: str, fstype: str = "unknown"):
        """
        Args:
            name: OS name (e.g., "Raspberry Pi OS")
            partition: Device path (e.g., "/dev/nvme0n1p2")
            kernel: Path to kernel image
            initrd: Path to initramfs/initrd
            fstype: Filesystem type (ext4, btrfs, etc.)
        """
        self.name = name
        self.partition = partition
        self.kernel = kernel
        self.initrd = initrd
        self.fstype = fstype

    def to_dict(self) -> Dict:
        """Convert to dictionary for JSON serialization."""
        return {
            "name": self.name,
            "partition": self.partition,
            "kernel": self.kernel,
            "initrd": self.initrd,
            "fstype": self.fstype
        }

    @staticmethod
    def from_dict(data: Dict) -> 'OSEntry':
        """Create OSEntry from dictionary."""
        return OSEntry(
            name=data.get("name", "Unknown"),
            partition=data.get("partition", ""),
            kernel=data.get("kernel", ""),
            initrd=data.get("initrd", ""),
            fstype=data.get("fstype", "unknown")
        )


class PartitionInfo:
    """Represents a partition on a block device."""
    def __init__(self, device: str, fstype: str = "unknown", size: int = 0):
        """
        Args:
            device: Device path (e.g., "/dev/nvme0n1p1")
            fstype: Filesystem type
            size: Size in bytes
        """
        self.device = device
        self.fstype = fstype
        self.size = size


# ============================================================================
# PARTITION ENUMERATION
# ============================================================================

def list_partitions() -> List[PartitionInfo]:
    """
    Enumerate all block devices and their partitions.
    
    Strategy:
    1. Try lsblk with JSON output (preferred, modern systems)
    2. Fall back to /proc/partitions parsing
    3. Filter for common storage devices (nvme, sd, vd)
    
    Returns:
        List of PartitionInfo objects
        
    Raises:
        RuntimeError: If unable to enumerate partitions
    """
    partitions = []

    # Method 1: Try lsblk -J (JSON output)
    try:
        result = subprocess.run(
            ["lsblk", "-J", "-o", "NAME,TYPE,FSTYPE,SIZE"],
            capture_output=True,
            text=True,
            timeout=5
        )
        
        if result.returncode == 0:
            partitions = _parse_lsblk_json(result.stdout)
            logger.info(f"Found {len(partitions)} partitions using lsblk")
            return partitions
    except (FileNotFoundError, subprocess.TimeoutExpired, json.JSONDecodeError) as e:
        logger.debug(f"lsblk failed ({e}), trying /proc/partitions")

    # Method 2: Fall back to /proc/partitions
    try:
        partitions = _parse_proc_partitions()
        logger.info(f"Found {len(partitions)} partitions using /proc/partitions")
        return partitions
    except Exception as e:
        logger.error(f"Failed to parse /proc/partitions: {e}")
        raise RuntimeError("Could not enumerate partitions")


def _parse_lsblk_json(json_output: str) -> List[PartitionInfo]:
    """
    Parse lsblk JSON output and extract partitions.
    
    Args:
        json_output: JSON string from lsblk
        
    Returns:
        List of PartitionInfo objects
    """
    partitions = []
    try:
        data = json.loads(json_output)
        
        # Recursively walk block device tree
        def walk_devices(devices, prefix=""):
            for device in devices:
                # Extract device name
                name = device.get("name", "")
                devpath = f"/dev/{name}"
                fstype = device.get("fstype", "unknown")
                
                # Convert size to bytes
                size_str = device.get("size", "0B")
                size = _parse_size(size_str)
                
                device_type = device.get("type", "")
                
                # Add partitions (type=="part")
                if device_type == "part":
                    partitions.append(PartitionInfo(devpath, fstype, size))
                
                # Recursively process children
                if "children" in device:
                    walk_devices(device["children"], prefix + "  ")
        
        walk_devices(data.get("blockdevices", []))
    except Exception as e:
        logger.error(f"Error parsing lsblk JSON: {e}")
    
    return partitions


def _parse_proc_partitions() -> List[PartitionInfo]:
    """
    Parse /proc/partitions and extract partition devices.
    
    Example /proc/partitions format:
        major minor  #blocks  name
        
           248        0  1953514584 nvme0n1
           248        1   1048576 nvme0n1p1
           248        2  1952465920 nvme0n1p2
    
    Returns:
        List of PartitionInfo objects
    """
    partitions = []
    proc_path = "/proc/partitions"
    
    if not os.path.exists(proc_path):
        raise FileNotFoundError(f"{proc_path} not found")
    
    try:
        with open(proc_path, 'r') as f:
            lines = f.readlines()
        
        # Skip header (first line)
        for line in lines[1:]:
            parts = line.split()
            if len(parts) < 4:
                continue
            
            try:
                device_name = parts[3]
                # Filter for block devices (nvme, sd, vd, mmc)
                if any(device_name.startswith(prefix) 
                       for prefix in ['nvme', 'sd', 'vd', 'mmc']):
                    # Extract partition number to filter main devices
                    if re.search(r'(p\d+|\d+)$', device_name):
                        device_path = f"/dev/{device_name}"
                        size_kb = int(parts[2])
                        size_bytes = size_kb * 1024
                        partitions.append(PartitionInfo(device_path, "unknown", size_bytes))
            except (ValueError, IndexError):
                continue
    
    except Exception as e:
        logger.error(f"Error reading {proc_path}: {e}")
        raise
    
    return partitions


def _parse_size(size_str: str) -> int:
    """
    Parse size string like "1.5T", "500M", "1G" to bytes.
    
    Args:
        size_str: Size string (e.g., "1.5T")
        
    Returns:
        Size in bytes
    """
    units = {
        'B': 1,
        'K': 1024,
        'M': 1024**2,
        'G': 1024**3,
        'T': 1024**4,
    }
    
    match = re.match(r'([\d.]+)([KMGT]?)B?', size_str.upper())
    if match:
        value = float(match.group(1))
        unit = match.group(2) or 'B'
        return int(value * units.get(unit, 1))
    return 0


# ============================================================================
# OS DETECTION
# ============================================================================

def scan_partition(partition_info: PartitionInfo) -> Optional[OSEntry]:
    """
    Scan a single partition for bootable OS.
    
    Strategy:
    1. Create temporary mount point
    2. Mount partition (requires root/sudo)
    3. Check for /boot directory with kernel files
    4. Find kernel (vmlinuz*, kernel*, Image, etc.)
    5. Find initramfs (initrd.img*, initramfs*, etc.)
    6. Read /etc/os-release for OS name
    7. Unmount partition
    8. Return OSEntry if valid OS found
    
    Args:
        partition_info: PartitionInfo object to scan
        
    Returns:
        OSEntry if OS detected, None otherwise
    """
    try:
        # Create temporary mount point
        temp_mount = tempfile.mkdtemp(prefix="pi5-boot-")
        logger.debug(f"Created temp mount: {temp_mount}")
        
        try:
            # Attempt to mount partition
            result = subprocess.run(
                ["sudo", "mount", partition_info.device, temp_mount],
                capture_output=True,
                timeout=5
            )
            
            if result.returncode != 0:
                logger.debug(f"Could not mount {partition_info.device}")
                return None
            
            logger.debug(f"Mounted {partition_info.device} at {temp_mount}")
            
            # Check for /boot directory
            boot_path = os.path.join(temp_mount, "boot")
            if not os.path.isdir(boot_path):
                logger.debug(f"No /boot found in {partition_info.device}")
                return None
            
            # Find kernel file
            kernel = _find_kernel(boot_path)
            if not kernel:
                logger.debug(f"No kernel found in {boot_path}")
                return None
            
            # Find initramfs file
            initrd = _find_initramfs(boot_path)
            if not initrd:
                logger.debug(f"No initramfs found in {boot_path}")
                # Don't return yet - some systems boot without initramfs
            
            # Identify OS name
            os_name = _identify_os_name(temp_mount)
            
            logger.info(
                f"Detected OS: {os_name} on {partition_info.device} "
                f"(kernel: {kernel}, initrd: {initrd})"
            )
            
            return OSEntry(
                name=os_name,
                partition=partition_info.device,
                kernel=kernel,
                initrd=initrd or "",
                fstype=partition_info.fstype
            )
        
        finally:
            # Always unmount (even if previous operations failed)
            subprocess.run(
                ["sudo", "umount", temp_mount],
                capture_output=True,
                timeout=5
            )
            # Clean up temp directory
            try:
                os.rmdir(temp_mount)
            except OSError:
                pass
    
    except Exception as e:
        logger.debug(f"Error scanning {partition_info.device}: {e}")
    
    return None


def _find_kernel(boot_path: str) -> Optional[str]:
    """
    Search for kernel image in /boot directory.
    
    Searches for common kernel naming patterns:
    - vmlinuz* (Linux standard)
    - kernel* (some distros)
    - Image (ARM64 standard)
    - bzImage (x86)
    
    Args:
        boot_path: Path to /boot directory
        
    Returns:
        Relative path to kernel or None
    """
    kernel_patterns = [
        'vmlinuz*',
        'kernel*',
        'Image*',
        'bzImage*',
    ]
    
    if not os.path.isdir(boot_path):
        return None
    
    try:
        for entry in os.listdir(boot_path):
            for pattern in kernel_patterns:
                # Simple glob matching
                if _match_pattern(entry, pattern):
                    kernel_path = os.path.join("/boot", entry)
                    logger.debug(f"Found kernel: {kernel_path}")
                    return kernel_path
    except Exception as e:
        logger.debug(f"Error searching for kernel in {boot_path}: {e}")
    
    return None


def _find_initramfs(boot_path: str) -> Optional[str]:
    """
    Search for initramfs/initrd image in /boot directory.
    
    Searches for common initramfs naming patterns:
    - initrd.img*
    - initramfs*
    - initrd*
    
    Args:
        boot_path: Path to /boot directory
        
    Returns:
        Relative path to initramfs or None
    """
    initramfs_patterns = [
        'initrd.img*',
        'initramfs*',
        'initrd*',
    ]
    
    if not os.path.isdir(boot_path):
        return None
    
    try:
        for entry in os.listdir(boot_path):
            for pattern in initramfs_patterns:
                if _match_pattern(entry, pattern):
                    initramfs_path = os.path.join("/boot", entry)
                    logger.debug(f"Found initramfs: {initramfs_path}")
                    return initramfs_path
    except Exception as e:
        logger.debug(f"Error searching for initramfs in {boot_path}: {e}")
    
    return None


def _identify_os_name(mount_point: str) -> str:
    """
    Identify OS name by reading /etc/os-release or /etc/lsb-release.
    
    /etc/os-release format (systemd standard):
        NAME="Debian GNU/Linux"
        VERSION_ID="11"
        ID=debian
    
    Args:
        mount_point: Mounted root filesystem path
        
    Returns:
        OS name or "Unknown" if not identified
    """
    # Try /etc/os-release first (modern standard)
    os_release_path = os.path.join(mount_point, "etc", "os-release")
    if os.path.isfile(os_release_path):
        os_name = _parse_os_release(os_release_path, "NAME")
        if os_name:
            return os_name
    
    # Fall back to /etc/lsb-release
    lsb_release_path = os.path.join(mount_point, "etc", "lsb-release")
    if os.path.isfile(lsb_release_path):
        os_name = _parse_lsb_release(lsb_release_path)
        if os_name:
            return os_name
    
    return "Unknown OS"


def _parse_os_release(filepath: str, key: str) -> Optional[str]:
    """
    Parse /etc/os-release and extract a value.
    
    Args:
        filepath: Path to /etc/os-release
        key: Key to search for (e.g., "NAME", "VERSION_ID")
        
    Returns:
        Value for key or None
    """
    try:
        with open(filepath, 'r') as f:
            for line in f:
                if line.startswith(key + "="):
                    # Extract value (remove quotes and newline)
                    value = line.split('=', 1)[1].strip()
                    value = value.strip('"\'')
                    return value
    except Exception as e:
        logger.debug(f"Error parsing {filepath}: {e}")
    
    return None


def _parse_lsb_release(filepath: str) -> Optional[str]:
    """
    Parse /etc/lsb-release and extract DISTRIB_DESCRIPTION.
    
    Args:
        filepath: Path to /etc/lsb-release
        
    Returns:
        Distribution description or None
    """
    try:
        with open(filepath, 'r') as f:
            for line in f:
                if line.startswith("DISTRIB_DESCRIPTION="):
                    value = line.split('=', 1)[1].strip()
                    value = value.strip('"\'')
                    return value
    except Exception as e:
        logger.debug(f"Error parsing {filepath}: {e}")
    
    return None


def _match_pattern(name: str, pattern: str) -> bool:
    """
    Simple glob pattern matching for filenames.
    
    Args:
        name: Filename to test
        pattern: Pattern with * wildcard
        
    Returns:
        True if name matches pattern
    """
    # Convert glob pattern to regex
    regex_pattern = pattern.replace('*', '.*')
    return bool(re.match(f"^{regex_pattern}$", name))


# ============================================================================
# BOOT DETECTION AND AGGREGATION
# ============================================================================

def detect_bootable_os(partitions: List[PartitionInfo]) -> List[OSEntry]:
    """
    Scan all partitions and build list of bootable OS.
    
    Args:
        partitions: List of PartitionInfo objects to scan
        
    Returns:
        List of detected OSEntry objects
    """
    os_list = []
    
    for partition in partitions:
        logger.info(f"Scanning partition: {partition.device}")
        os_entry = scan_partition(partition)
        
        if os_entry:
            os_list.append(os_entry)
    
    logger.info(f"Total bootable OS detected: {len(os_list)}")
    return os_list


# ============================================================================
# JSON CONFIGURATION MANAGEMENT
# ============================================================================

def save_os_list(os_list: List[OSEntry], output_path: str = "/boot/os_list.json") -> bool:
    """
    Save detected OS list to JSON file.
    
    Args:
        os_list: List of OSEntry objects
        output_path: Where to save JSON (default: /boot/os_list.json)
        
    Returns:
        True if successful, False otherwise
    """
    try:
        # Convert to list of dictionaries
        os_dicts = [os_entry.to_dict() for os_entry in os_list]
        
        # Create directory if needed
        os.makedirs(os.path.dirname(output_path) or ".", exist_ok=True)
        
        # Write with sudo if needed (for /boot access)
        with open(output_path, 'w') as f:
            json.dump(os_dicts, f, indent=2)
        
        logger.info(f"Saved OS list to {output_path}")
        return True
    
    except Exception as e:
        logger.error(f"Failed to save OS list: {e}")
        return False


def load_os_list(input_path: str = "/boot/os_list.json") -> List[OSEntry]:
    """
    Load OS list from JSON file.
    
    Args:
        input_path: Path to JSON file
        
    Returns:
        List of OSEntry objects or empty list if file not found
    """
    try:
        if not os.path.isfile(input_path):
            logger.warning(f"OS list file not found: {input_path}")
            return []
        
        with open(input_path, 'r') as f:
            os_dicts = json.load(f)
        
        os_list = [OSEntry.from_dict(d) for d in os_dicts]
        logger.info(f"Loaded {len(os_list)} OS entries from {input_path}")
        return os_list
    
    except Exception as e:
        logger.error(f"Failed to load OS list: {e}")
        return []


# ============================================================================
# TEXT-BASED MENU (CURSES)
# ============================================================================

def build_menu(os_list: List[OSEntry]) -> Optional[OSEntry]:
    """
    Display interactive text-based menu using curses module.
    
    Features:
    - Arrow keys (UP/DOWN) to navigate
    - ENTER to select
    - Q/ESC to quit
    - Display OS name with partition info
    
    Args:
        os_list: List of OSEntry objects to display
        
    Returns:
        Selected OSEntry or None if cancelled
    """
    if not os_list:
        print("No bootable OS found.")
        return None
    
    try:
        import curses
    except ImportError:
        logger.warning("curses not available, falling back to simple menu")
        return _build_simple_menu(os_list)
    
    def run_menu(stdscr):
        """Run the curses-based menu."""
        curses.curs_set(0)  # Hide cursor
        stdscr.nodelay(1)   # Non-blocking input
        stdscr.timeout(100)
        
        selected_index = 0
        
        while True:
            stdscr.clear()
            height, width = stdscr.getmaxyx()
            
            # Title
            title = "Select Operating System"
            stdscr.addstr(0, (width - len(title)) // 2, title,
                         curses.A_BOLD | curses.A_UNDERLINE)
            
            # Display OS list
            for i, os_entry in enumerate(os_list):
                y = 2 + i
                if y >= height - 2:
                    break
                
                # Highlight selected entry
                attr = curses.A_REVERSE if i == selected_index else curses.A_NORMAL
                
                # Format: [index] OS Name (partition)
                display_str = f"  [{i+1}] {os_entry.name} ({os_entry.partition})"
                stdscr.addstr(y, 0, display_str[:width-1], attr)
            
            # Footer
            footer = "↑/↓: Navigate | ENTER: Select | Q: Quit"
            stdscr.addstr(height - 1, 0, footer[:width-1],
                         curses.A_DIM)
            
            stdscr.refresh()
            
            # Handle input
            try:
                ch = stdscr.getch()
                
                if ch == ord('q') or ch == ord('Q') or ch == 27:  # Q or ESC
                    return None
                elif ch == curses.KEY_UP:
                    selected_index = (selected_index - 1) % len(os_list)
                elif ch == curses.KEY_DOWN:
                    selected_index = (selected_index + 1) % len(os_list)
                elif ch == ord('\n') or ch == curses.KEY_ENTER:
                    return os_list[selected_index]
            except:
                pass
    
    try:
        selected = curses.wrapper(run_menu)
        return selected
    except Exception as e:
        logger.error(f"Curses menu error: {e}")
        return _build_simple_menu(os_list)


def _build_simple_menu(os_list: List[OSEntry]) -> Optional[OSEntry]:
    """
    Fallback simple menu without curses.
    
    Args:
        os_list: List of OSEntry objects
        
    Returns:
        Selected OSEntry or None
    """
    print("\n" + "=" * 60)
    print("Select Operating System")
    print("=" * 60)
    
    for i, os_entry in enumerate(os_list):
        print(f"  [{i+1}] {os_entry.name} ({os_entry.partition})")
    print(f"  [0] Quit")
    print("=" * 60)
    
    while True:
        try:
            choice = input("Enter selection (1-{}) or 0 to quit: ".format(len(os_list)))
            choice_num = int(choice)
            
            if choice_num == 0:
                return None
            elif 1 <= choice_num <= len(os_list):
                return os_list[choice_num - 1]
            else:
                print("Invalid selection. Try again.")
        except ValueError:
            print("Invalid input. Enter a number.")


# ============================================================================
# BOOT EXECUTION (PLACEHOLDER)
# ============================================================================

def boot_os(os_entry: OSEntry) -> bool:
    """
    Boot selected operating system.
    
    For now: Simulates boot by printing selection.
    Future: Implement kexec system call to boot kernel.
    
    Args:
        os_entry: OSEntry to boot
        
    Returns:
        True if boot succeeded (or simulated), False otherwise
    """
    print("\n" + "=" * 60)
    print("BOOT SELECTION")
    print("=" * 60)
    print(f"Selected OS:   {os_entry.name}")
    print(f"Partition:     {os_entry.partition}")
    print(f"Kernel:        {os_entry.kernel}")
    print(f"Initramfs:     {os_entry.initrd}")
    print(f"Filesystem:    {os_entry.fstype}")
    print("=" * 60)
    print("\n[SIMULATION MODE] - Boot not implemented yet")
    print("In production, this would call kexec to boot the kernel.\n")
    
    logger.info(f"Boot selected: {os_entry.name} from {os_entry.partition}")
    return True


# ============================================================================
# MAIN ENTRY POINT
# ============================================================================

def main():
    """Main entry point for boot manager."""
    print("Pi5 Boot Manager - Starting...")
    
    try:
        # Step 1: Enumerate partitions
        print("\n[1/4] Enumerating block devices and partitions...")
        partitions = list_partitions()
        print(f"Found {len(partitions)} partitions")
        
        if not partitions:
            print("ERROR: No partitions found!")
            return 1
        
        # Step 2: Detect bootable OS
        print("\n[2/4] Scanning for bootable operating systems...")
        os_list = detect_bootable_os(partitions)
        print(f"Detected {len(os_list)} bootable OS")
        
        if not os_list:
            print("ERROR: No bootable OS found!")
            return 1
        
        # Step 3: Save OS list to JSON
        print("\n[3/4] Saving OS list to /boot/os_list.json...")
        output_path = "/boot/os_list.json"
        if not save_os_list(os_list, output_path):
            print(f"WARNING: Could not save to {output_path}, trying temp location...")
            output_path = "/tmp/os_list.json"
            save_os_list(os_list, output_path)
        
        # Step 4: Display menu and get selection
        print("\n[4/4] Launching OS selection menu...")
        selected_os = build_menu(os_list)
        
        if selected_os:
            # Boot selected OS
            boot_os(selected_os)
        else:
            print("Boot cancelled.")
        
        return 0
    
    except KeyboardInterrupt:
        print("\n\nInterrupted by user.")
        return 1
    except Exception as e:
        logger.error(f"Fatal error: {e}", exc_info=True)
        print(f"\nERROR: {e}")
        return 1


if __name__ == "__main__":
    sys.exit(main())
