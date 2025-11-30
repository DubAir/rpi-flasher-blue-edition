/*
 * Partition utilities: enumerate partitions and query sizes.
 */
#ifndef PARTITION_UTILS_H
#define PARTITION_UTILS_H

#include <QList>
#include <QString>

namespace rpi_imager {

// Return list of partition device paths, e.g. /dev/sda1, /dev/nvme0n1p1
QList<QString> listPartitions();

// Return size in bytes for a given partition device path. Returns 0 on error.
quint64 partitionSizeBytes(const QString &partition);

} // namespace rpi_imager

#endif // PARTITION_UTILS_H
