/*
 * Implementation of simple partition writer that uses platform FileOperations
 * to open the partition device directly and stream the image file to it.
 * This intentionally avoids any operations on the parent whole-disk device.
 */

#include "partition_writer.h"
#include "file_operations.h"
#include <QFile>
#include <QCryptographicHash>
#include <QByteArrayView>
#include <QDebug>

namespace rpi_imager {

bool writeImageFileToPartition(const QString &partition, const QString &imagePath, bool verify, QString &errOut)
{
    if (!partition.startsWith("/dev/")) {
        errOut = "Destination must be a block device under /dev";
        return false;
    }

    QFile src(imagePath);
    if (!src.exists() || !src.open(QIODevice::ReadOnly)) {
        errOut = QString("Unable to open source image: %1").arg(imagePath);
        return false;
    }

    // Compute source hash if we will verify
    QCryptographicHash srcHash(QCryptographicHash::Sha256);
    if (verify) {
        while (!src.atEnd()) {
            QByteArray chunk = src.read(1024*1024);
            if (chunk.isEmpty()) break;
            srcHash.addData(chunk);
        }
        src.seek(0);
    }

    std::unique_ptr<FileOperations> fops = FileOperations::Create();
    if (!fops) {
        errOut = "Unable to create platform FileOperations";
        return false;
    }

    if (fops->OpenDevice(partition.toStdString()) != FileError::kSuccess) {
        errOut = QString("Unable to open partition device %1. Run as root. ").arg(partition);
        return false;
    }

    // Stream data
    const int bufSize = 1024*1024;
    QByteArray buf;
    buf.resize(bufSize);

    while (!src.atEnd()) {
        qint64 r = src.read(buf.data(), bufSize);
        if (r < 0) { errOut = "Error reading source file"; fops->Close(); return false; }
        if (r == 0) break;

        FileError wres = fops->WriteSequential(reinterpret_cast<const std::uint8_t*>(buf.constData()), static_cast<std::size_t>(r));
        if (wres != FileError::kSuccess) {
            errOut = QString("Error writing to partition device (code %1)").arg(static_cast<int>(wres));
            fops->Close();
            return false;
        }
    }

    // Flush and sync
    if (fops->Flush() != FileError::kSuccess || fops->ForceSync() != FileError::kSuccess) {
        errOut = "Failed to flush/sync writes to device";
        fops->Close();
        return false;
    }

    // Optionally verify by reading back
    if (verify) {
        QByteArray expected = srcHash.result();

        // Read back partition and hash
        if (fops->Seek(0) != FileError::kSuccess) {
            errOut = "Unable to seek partition device for verification";
            fops->Close();
            return false;
        }
        QCryptographicHash dstHash(QCryptographicHash::Sha256);
        QByteArray rbuf;
        rbuf.resize(bufSize);
        while (true) {
            std::size_t bytesRead = 0;
            FileError rres = fops->ReadSequential(reinterpret_cast<std::uint8_t*>(rbuf.data()), bufSize, bytesRead);
            if (rres != FileError::kSuccess) {
                errOut = QString("Error reading back from partition for verification (code %1)").arg(static_cast<int>(rres));
                fops->Close();
                return false;
            }
                if (bytesRead == 0) break;
                // Use QByteArrayView to avoid deprecated addData overload
                dstHash.addData(QByteArrayView(rbuf.constData(), static_cast<int>(bytesRead)));
        }

        if (dstHash.result() != expected) {
            errOut = "Verification failed: image hash does not match data written to partition";
            fops->Close();
            return false;
        }
    }

    fops->Close();
    return true;
}

} // namespace rpi_imager
