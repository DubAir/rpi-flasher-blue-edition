/*
 * SPDX-License-Identifier: Apache-2.0
 * Copyright (C) 2025 Raspberry Pi Ltd
 * r.piflasher Blue Edition - Boot Manager Installer Implementation
 */

#include "bootmanager_installer.h"
#include <QFile>
#include <QDir>
#include <QProcess>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QTemporaryDir>
#include <QDebug>
#include <QCoreApplication>

namespace rpi_imager {

QString BootManagerInstaller::getBootManagerSourcePath()
{
    // Boot manager files are located in the bootmanager/ directory
    // relative to the application directory
    QString appDir = QCoreApplication::applicationDirPath();
    QString bootMgrPath = appDir + "/../bootmanager";
    
    // Check if we're running from build directory
    if (!QDir(bootMgrPath).exists()) {
        // Try relative to source directory
        bootMgrPath = appDir + "/../../bootmanager";
    }
    
    qDebug() << "Boot manager source path:" << bootMgrPath;
    return bootMgrPath;
}

bool BootManagerInstaller::mountPartition(const QString &partitionDevice,
                                         QString &mountPoint,
                                         QString &errorOut)
{
    // Create temporary mount point
    QTemporaryDir tempDir;
    if (!tempDir.isValid()) {
        errorOut = "Failed to create temporary directory for mounting";
        return false;
    }
    
    // Make directory persistent by moving it to /tmp
    QString tempPath = QString("/tmp/rpi_boot_") + QString::number(QCoreApplication::applicationPid());
    QDir().mkpath(tempPath);
    mountPoint = tempPath;
    
    // Mount the partition
    QProcess mount;
    mount.start("mount", QStringList() << partitionDevice << mountPoint);
    mount.waitForFinished(10000);
    
    if (mount.exitCode() != 0) {
        errorOut = QString("Failed to mount %1: %2").arg(partitionDevice, QString(mount.readAllStandardError()));
        QDir().rmdir(mountPoint);
        return false;
    }
    
    qDebug() << "Mounted" << partitionDevice << "at" << mountPoint;
    return true;
}

bool BootManagerInstaller::unmountPartition(const QString &mountPoint,
                                           QString &errorOut)
{
    QProcess umount;
    umount.start("umount", QStringList() << mountPoint);
    umount.waitForFinished(10000);
    
    if (umount.exitCode() != 0) {
        errorOut = QString("Failed to unmount %1: %2").arg(mountPoint, QString(umount.readAllStandardError()));
        return false;
    }
    
    // Remove temporary mount point
    QDir().rmdir(mountPoint);
    
    qDebug() << "Unmounted" << mountPoint;
    return true;
}

bool BootManagerInstaller::copyBootManagerFiles(const QString &mountPoint,
                                                QString &errorOut)
{
    QString sourcePath = getBootManagerSourcePath();
    
    if (!QDir(sourcePath).exists()) {
        errorOut = QString("Boot manager source directory not found: %1").arg(sourcePath);
        return false;
    }
    
    // Create boot/firmware directory structure if it doesn't exist
    QString bootFirmwarePath = mountPoint + "/boot/firmware";
    QDir().mkpath(bootFirmwarePath);
    
    // Copy boot_manager.py
    QString bootManagerPy = sourcePath + "/boot_manager.py";
    QString destPy = bootFirmwarePath + "/boot_manager.py";
    
    if (!QFile::exists(bootManagerPy)) {
        errorOut = QString("Boot manager script not found: %1").arg(bootManagerPy);
        return false;
    }
    
    if (QFile::exists(destPy)) {
        QFile::remove(destPy);
    }
    
    if (!QFile::copy(bootManagerPy, destPy)) {
        errorOut = QString("Failed to copy boot_manager.py to %1").arg(destPy);
        return false;
    }
    
    // Make it executable
    QFile::setPermissions(destPy, QFile::ReadOwner | QFile::WriteOwner | QFile::ExeOwner |
                                   QFile::ReadGroup | QFile::ExeGroup |
                                   QFile::ReadOther | QFile::ExeOther);
    
    qDebug() << "Copied boot manager to" << destPy;
    
    // Copy config directory
    QString configSrc = sourcePath + "/config";
    QString configDest = bootFirmwarePath + "/config";
    
    if (QDir(configSrc).exists()) {
        QDir().mkpath(configDest);
        
        QDir configDir(configSrc);
        QStringList configFiles = configDir.entryList(QDir::Files);
        
        for (const QString &file : configFiles) {
            QString srcFile = configSrc + "/" + file;
            QString dstFile = configDest + "/" + file;
            
            if (QFile::exists(dstFile)) {
                QFile::remove(dstFile);
            }
            
            if (!QFile::copy(srcFile, dstFile)) {
                qWarning() << "Failed to copy config file:" << file;
            }
        }
        
        qDebug() << "Copied config files to" << configDest;
    }
    
    return true;
}

bool BootManagerInstaller::generateConfig(const QString &mountPoint,
                                         const QVariantList &partitionPlan,
                                         QString &errorOut)
{
    QString configPath = mountPoint + "/boot/firmware/config/boot_config.json";
    
    // Build JSON configuration
    QJsonObject config;
    QJsonArray detectedOS;
    
    int osIndex = 1;
    for (const QVariant &part : partitionPlan) {
        QVariantMap partMap = part.toMap();
        QString type = partMap.value("type").toString();
        
        if (type == "os") {
            QString label = partMap.value("label").toString();
            double sizeGB = partMap.value("sizeGB").toDouble();
            
            // Generate partition device path (will be updated by boot manager at runtime)
            QString partitionPath = QString("/dev/nvme0n1p%1").arg(osIndex + 1); // +1 for boot manager partition
            
            QJsonObject osEntry;
            osEntry["name"] = label;
            osEntry["partition"] = partitionPath;
            osEntry["kernel_path"] = "/boot/vmlinuz"; // Will be auto-detected
            osEntry["initramfs_path"] = "/boot/initrd.img"; // Will be auto-detected
            osEntry["boot_args"] = QString("root=%1 ro quiet").arg(partitionPath);
            osEntry["device_tree_path"] = "/boot/bcm2711-rpi-4-b.dtb";
            osEntry["filesystem_type"] = "ext4";
            
            detectedOS.append(osEntry);
            osIndex++;
        }
    }
    
    config["detected_os"] = detectedOS;
    config["default_os"] = detectedOS.size() > 0 ? detectedOS[0].toObject()["name"].toString() : "Unknown";
    config["boot_timeout"] = 10; // 10 seconds default timeout
    config["show_menu"] = true;
    
    // Write JSON to file
    QJsonDocument doc(config);
    QFile configFile(configPath);
    
    // Ensure directory exists
    QDir().mkpath(QFileInfo(configPath).absolutePath());
    
    if (!configFile.open(QIODevice::WriteOnly)) {
        errorOut = QString("Failed to create config file: %1").arg(configPath);
        return false;
    }
    
    configFile.write(doc.toJson(QJsonDocument::Indented));
    configFile.close();
    
    qDebug() << "Generated boot configuration at" << configPath;
    qDebug() << "Configuration:" << doc.toJson();
    
    return true;
}

bool BootManagerInstaller::installToPartition(const QString &partitionDevice,
                                             const QVariantList &partitionPlan,
                                             QString &errorOut)
{
    qDebug() << "Installing boot manager to" << partitionDevice;
    qDebug() << "Partition plan:" << partitionPlan;
    
    QString mountPoint;
    
    // Step 1: Mount the partition
    if (!mountPartition(partitionDevice, mountPoint, errorOut)) {
        return false;
    }
    
    // Step 2: Copy boot manager files
    if (!copyBootManagerFiles(mountPoint, errorOut)) {
        unmountPartition(mountPoint, errorOut);
        return false;
    }
    
    // Step 3: Generate configuration
    if (!generateConfig(mountPoint, partitionPlan, errorOut)) {
        unmountPartition(mountPoint, errorOut);
        return false;
    }
    
    // Step 4: Unmount the partition
    if (!unmountPartition(mountPoint, errorOut)) {
        return false;
    }
    
    qDebug() << "Boot manager installation complete!";
    return true;
}

} // namespace rpi_imager
