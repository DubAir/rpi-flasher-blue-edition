#ifndef PARTITION_SCANNER_H
#define PARTITION_SCANNER_H

#include "Types.h"
#include <vector>
#include <string>

class PartitionScanner
{
public:
    PartitionScanner();
    ~PartitionScanner();

    /**
     * Scan all partitions on NVMe, USB, and SD devices
     * @return Vector of detected partitions
     */
    std::vector<PartitionInfo> scanPartitions();

    /**
     * Scan specific device (e.g., "/dev/nvme0n1")
     * @param device_path Path to the device
     * @return Vector of partitions on that device
     */
    std::vector<PartitionInfo> scanDevice(const std::string &device_path);

    /**
     * Get list of available block devices (NVMe, USB, SD)
     * @return Vector of device paths
     */
    std::vector<std::string> getBlockDevices();

    /**
     * Mount a partition at temporary location
     * @param partition_path Path to partition
     * @return Mount point path or empty string on failure
     */
    std::string mountPartition(const std::string &partition_path);

    /**
     * Unmount a partition
     * @param mount_point Mount point to unmount
     * @return true if successful, false otherwise
     */
    bool unmountPartition(const std::string &mount_point);

private:
    /**
     * Parse libparted device information
     * @param device_path Path to device
     * @return Vector of partition information
     */
    std::vector<PartitionInfo> parseDevice(const std::string &device_path);
};

#endif // PARTITION_SCANNER_H
