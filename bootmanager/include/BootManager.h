#ifndef BOOT_MANAGER_H
#define BOOT_MANAGER_H

#include "Types.h"
#include <string>
#include <vector>

class BootManager
{
public:
    BootManager();
    ~BootManager();

    /**
     * Initialize boot manager with detected OS list
     * @param os_list Vector of detected operating systems
     */
    void initialize(const std::vector<OSInfo> &os_list);

    /**
     * Get list of available operating systems
     * @return Vector of OSInfo structures
     */
    std::vector<OSInfo> getAvailableOS() const;

    /**
     * Boot selected operating system
     * @param os OS to boot
     * @return true if boot sequence initiated successfully
     */
    bool bootOS(const OSInfo &os);

    /**
     * Boot by OS name
     * @param os_name Name of OS to boot
     * @return true if successful
     */
    bool bootOSByName(const std::string &os_name);

    /**
     * Get default OS for automatic boot
     * @return OSInfo of default OS or empty struct if none set
     */
    OSInfo getDefaultOS() const;

    /**
     * Set default OS for automatic boot
     * @param os_name Name of OS to set as default
     */
    void setDefaultOS(const std::string &os_name);

private:
    std::vector<OSInfo> available_os;
    std::string default_os_name;

    /**
     * Execute kernel boot with initramfs and parameters
     * @param kernel_path Path to kernel
     * @param initramfs_path Path to initramfs
     * @param boot_args Kernel boot arguments
     * @param dtb_path Device tree blob path (optional)
     * @return true if boot was initiated
     */
    bool executeKexec(const std::string &kernel_path,
                      const std::string &initramfs_path,
                      const std::string &boot_args,
                      const std::string &dtb_path = "");
};

#endif // BOOT_MANAGER_H
