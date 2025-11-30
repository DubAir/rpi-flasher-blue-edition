#include "BootManager.h"
#include <iostream>
#include <algorithm>

BootManager::BootManager()
{
    // Initialize boot manager
}

BootManager::~BootManager()
{
    // Cleanup
}

void BootManager::initialize(const std::vector<OSInfo> &os_list)
{
    available_os = os_list;
}

std::vector<OSInfo> BootManager::getAvailableOS() const
{
    return available_os;
}

bool BootManager::bootOS(const OSInfo &os)
{
    return executeKexec(os.kernel_path, os.initramfs_path, os.boot_args, os.device_tree_path);
}

bool BootManager::bootOSByName(const std::string &os_name)
{
    auto it = std::find_if(available_os.begin(), available_os.end(),
                           [&os_name](const OSInfo &os)
                           { return os.name == os_name; });
    if (it != available_os.end())
    {
        return bootOS(*it);
    }
    return false;
}

OSInfo BootManager::getDefaultOS() const
{
    for (const auto &os : available_os)
    {
        if (os.name == default_os_name)
        {
            return os;
        }
    }
    return OSInfo();
}

void BootManager::setDefaultOS(const std::string &os_name)
{
    default_os_name = os_name;
}

bool BootManager::executeKexec(const std::string &kernel_path,
                               const std::string &initramfs_path,
                               const std::string &boot_args,
                               const std::string &dtb_path)
{
    // TODO: Implement kexec system call to load and boot kernel
    return false;
}
