#ifndef TYPES_H
#define TYPES_H

#include <string>
#include <vector>

// Operating System information structure
struct OSInfo
{
    std::string name;             // OS name (e.g., "Raspberry Pi OS")
    std::string partition;        // Partition path (e.g., "/dev/nvme0n1p2")
    std::string kernel_path;      // Path to kernel image
    std::string initramfs_path;   // Path to initramfs
    std::string boot_args;        // Kernel boot arguments
    std::string device_tree_path; // Device tree blob path (optional)
    std::string filesystem_type;  // ext4, btrfs, etc.
};

// Partition information structure
struct PartitionInfo
{
    std::string device;            // Device name (e.g., "/dev/nvme0n1p1")
    std::string mount_point;       // Where partition is mounted
    std::string filesystem_type;   // ext4, vfat, etc.
    unsigned long long size_bytes; // Size in bytes
    bool is_boot_partition;        // Has boot flag
};

// Boot configuration
struct BootConfig
{
    std::vector<OSInfo> detected_os;
    std::string default_os; // Default OS to boot
    int boot_timeout;       // Seconds before auto-boot
    bool show_menu;         // Show boot menu on startup
};

#endif // TYPES_H
