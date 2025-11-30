#ifndef OSINFO_H
#define OSINFO_H

#include <QString>

/**
 * @struct OSInfo
 * @brief Represents a detected bootable operating system
 *
 * Contains all information needed to identify and boot an OS from a partition.
 */
struct OSInfo
{
    QString name;   ///< OS name (e.g., "Raspberry Pi OS", "Kali Linux")
    QString device; ///< Partition device path (e.g., "/dev/nvme0n1p2")
    QString kernel; ///< Absolute path to kernel image (e.g., "/boot/vmlinuz")
    QString initrd; ///< Absolute path to initramfs (e.g., "/boot/initrd.img")
    QString fstype; ///< Filesystem type (e.g., "ext4", "btrfs")
    bool bootable;  ///< Whether this OS can be booted

    /**
     * Default constructor
     */
    OSInfo()
        : name(""), device(""), kernel(""), initrd(""), fstype("unknown"), bootable(false)
    {
    }

    /**
     * Parametrized constructor
     * @param n OS name
     * @param d Device path
     * @param k Kernel path
     * @param i Initramfs path
     * @param f Filesystem type
     * @param b Bootable flag
     */
    OSInfo(const QString &n, const QString &d, const QString &k,
           const QString &i, const QString &f = "unknown", bool b = true)
        : name(n), device(d), kernel(k), initrd(i), fstype(f), bootable(b)
    {
    }

    /**
     * Check if this OSInfo is valid (has required fields)
     * @return true if valid, false otherwise
     */
    bool isValid() const
    {
        return !name.isEmpty() && !device.isEmpty() && !kernel.isEmpty();
    }

    /**
     * Get a display string for the OS
     * Format: "OS Name (device)"
     * @return Formatted display string
     */
    QString displayString() const
    {
        return QString("%1 (%2)").arg(name, device);
    }
};

#endif // OSINFO_H
