#ifndef JSON_UTILS_H
#define JSON_UTILS_H

#include "osinfo.h"
#include <QVector>
#include <QString>
#include <QJsonObject>
#include <QJsonArray>

/**
 * @namespace JsonUtils
 * @brief Utilities for JSON serialization/deserialization of OS information
 *
 * Handles conversion between OSInfo objects and JSON format.
 * Uses Qt's native QJson classes for parsing and generation.
 */
namespace JsonUtils
{

    /**
     * Convert an OSInfo object to a QJsonObject
     * @param os The OSInfo to convert
     * @return QJsonObject representation
     */
    QJsonObject osInfoToJson(const OSInfo &os);

    /**
     * Convert a QJsonObject to an OSInfo object
     * @param obj The JSON object to convert
     * @return Parsed OSInfo object
     */
    OSInfo jsonToOsInfo(const QJsonObject &obj);

    /**
     * Convert a vector of OSInfo to a QJsonArray
     * @param oslist Vector of OSInfo objects
     * @return QJsonArray representation
     */
    QJsonArray osListToJsonArray(const QVector<OSInfo> &oslist);

    /**
     * Convert a QJsonArray to a vector of OSInfo
     * @param array The JSON array to convert
     * @return Vector of parsed OSInfo objects
     */
    QVector<OSInfo> jsonArrayToOsList(const QJsonArray &array);

    /**
     * Load OS list from JSON file
     * @param filepath Path to JSON file (e.g., "/boot/os_list.json")
     * @return Vector of OSInfo objects, empty if file not found or invalid
     */
    QVector<OSInfo> loadFromFile(const QString &filepath);

    /**
     * Save OS list to JSON file
     * @param filepath Path where to save JSON file
     * @param oslist Vector of OSInfo objects to save
     * @return true if successful, false otherwise
     */
    bool saveToFile(const QString &filepath, const QVector<OSInfo> &oslist);

} // namespace JsonUtils

#endif // JSON_UTILS_H
