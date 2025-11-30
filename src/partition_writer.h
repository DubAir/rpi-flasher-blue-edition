/*
 * Partition writer helper: write an image file to a partition device safely.
 */
#ifndef PARTITION_WRITER_H
#define PARTITION_WRITER_H

#include <QString>

namespace rpi_imager {

// Write local image file at imagePath to partition device path (e.g. /dev/sda1).
// If verify is true, perform a SHA256 verification by reading back the partition.
// Returns true on success; on failure, errOut contains a human-readable message.
bool writeImageFileToPartition(const QString &partition, const QString &imagePath, bool verify, QString &errOut);

} // namespace rpi_imager

#endif // PARTITION_WRITER_H
