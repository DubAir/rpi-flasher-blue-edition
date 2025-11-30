/*
 * SPDX-License-Identifier: Apache-2.0
 * Copyright (C) 2025 Raspberry Pi Ltd
 * r.piflasher Blue Edition - Boot Manager Installer
 */

#ifndef BOOTMANAGER_INSTALLER_H
#define BOOTMANAGER_INSTALLER_H

#include <QString>
#include <QVariantList>

namespace rpi_imager {

/**
 * @brief Boot Manager Installer for Multi-OS Setup
 * 
 * Installs the custom Pi5 Boot Manager to the first partition (/boot/firmware/)
 * and generates configuration files for detected OS installations.
 */
class BootManagerInstaller {
public:
    /**
     * @brief Install boot manager to the first partition
     * @param partitionDevice Path to first partition (e.g., "/dev/nvme0n1p1")
     * @param partitionPlan Array of partition configurations from QML
     * @param errorOut Error message output if installation fails
     * @return true on success, false on failure
     */
    static bool installToPartition(const QString &partitionDevice, 
                                   const QVariantList &partitionPlan,
                                   QString &errorOut);

    /**
     * @brief Generate boot manager configuration file
     * @param mountPoint Mount point of boot partition
     * @param partitionPlan Array of partition configurations
     * @param errorOut Error message output if generation fails
     * @return true on success, false on failure
     */
    static bool generateConfig(const QString &mountPoint,
                               const QVariantList &partitionPlan,
                               QString &errorOut);

    /**
     * @brief Copy boot manager files to boot partition
     * @param mountPoint Mount point of boot partition
     * @param errorOut Error message output if copy fails
     * @return true on success, false on failure
     */
    static bool copyBootManagerFiles(const QString &mountPoint,
                                    QString &errorOut);

    /**
     * @brief Mount partition temporarily for installation
     * @param partitionDevice Partition device path
     * @param mountPoint Output: where partition was mounted
     * @param errorOut Error message output
     * @return true on success, false on failure
     */
    static bool mountPartition(const QString &partitionDevice,
                               QString &mountPoint,
                               QString &errorOut);

    /**
     * @brief Unmount partition after installation
     * @param mountPoint Mount point to unmount
     * @param errorOut Error message output
     * @return true on success, false on failure
     */
    static bool unmountPartition(const QString &mountPoint,
                                QString &errorOut);

private:
    static QString getBootManagerSourcePath();
};

} // namespace rpi_imager

#endif // BOOTMANAGER_INSTALLER_H
