#ifndef CONFIG_MANAGER_H
#define CONFIG_MANAGER_H

#include "Types.h"
#include <string>
#include <vector>

class ConfigManager
{
public:
    ConfigManager();
    ~ConfigManager();

    /**
     * Load configuration from JSON file
     * @param config_path Path to JSON configuration file
     * @return BootConfig structure or default if file not found
     */
    BootConfig loadConfig(const std::string &config_path);

    /**
     * Save configuration to JSON file
     * @param config_path Path where to save JSON
     * @param config Configuration to save
     * @return true if successful
     */
    bool saveConfig(const std::string &config_path, const BootConfig &config);

    /**
     * Parse JSON configuration string
     * @param json_string JSON content as string
     * @return Parsed BootConfig
     */
    BootConfig parseJSON(const std::string &json_string);

    /**
     * Convert BootConfig to JSON string
     * @param config Configuration to serialize
     * @return JSON string representation
     */
    std::string toJSON(const BootConfig &config);

    /**
     * Get default configuration file path
     * @return Path to default config file (typically /etc/pi5-boot-manager/os_config.json)
     */
    static std::string getDefaultConfigPath();

private:
    /**
     * Create directory if it doesn't exist
     * @param path Directory path
     * @return true if directory exists or was created
     */
    bool ensureDirectory(const std::string &path);
};

#endif // CONFIG_MANAGER_H
