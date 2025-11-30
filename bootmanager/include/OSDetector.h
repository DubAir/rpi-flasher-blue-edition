#ifndef OS_DETECTOR_H
#define OS_DETECTOR_H

#include "Types.h"
#include <vector>
#include <string>

class OSDetector
{
public:
    OSDetector();
    ~OSDetector();

    /**
     * Detect operating systems on partitions
     * @param partitions Vector of partitions to scan
     * @return Vector of detected operating systems
     */
    std::vector<OSInfo> detectOS(const std::vector<PartitionInfo> &partitions);

    /**
     * Detect single OS on a partition
     * @param partition Partition information
     * @param mount_point Where the partition is mounted
     * @return OSInfo if OS detected, empty OSInfo otherwise
     */
    OSInfo detectOSOnPartition(const PartitionInfo &partition, const std::string &mount_point);

    /**
     * Find kernel file in /boot directory
     * @param boot_path Path to /boot directory
     * @return Path to kernel or empty string if not found
     */
    std::string findKernel(const std::string &boot_path);

    /**
     * Find initramfs file in /boot directory
     * @param boot_path Path to /boot directory
     * @return Path to initramfs or empty string if not found
     */
    std::string findInitramfs(const std::string &boot_path);

    /**
     * Identify OS by examining /etc/os-release or /etc/lsb-release
     * @param mount_point Mounted partition path
     * @return OS name or "Unknown" if not identified
     */
    std::string identifyOSName(const std::string &mount_point);

private:
    /**
     * Check if directory contains /boot folder with kernels
     * @param mount_point Path to check
     * @return true if valid boot directory found
     */
    bool hasBootDirectory(const std::string &mount_point);

    /**
     * Extract value from /etc/os-release format
     * @param mount_point Root directory
     * @param key Key to search for
     * @return Value associated with key
     */
    std::string getOSReleaseValue(const std::string &mount_point, const std::string &key);
};

#endif // OS_DETECTOR_H
