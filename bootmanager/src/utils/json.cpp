#include "utils/json.h"
#include <QFile>
#include <QJsonDocument>
#include <QDebug>

namespace JsonUtils
{

    QJsonObject osInfoToJson(const OSInfo &os)
    {
        /**
         * Convert OSInfo struct to JSON object
         * Example output:
         * {
         *   "name": "Raspberry Pi OS",
         *   "device": "/dev/nvme0n1p2",
         *   "kernel": "/boot/vmlinuz-5.10.0",
         *   "initrd": "/boot/initrd.img-5.10.0",
         *   "fstype": "ext4",
         *   "bootable": true
         * }
         */
        QJsonObject obj;
        obj["name"] = os.name;
        obj["device"] = os.device;
        obj["kernel"] = os.kernel;
        obj["initrd"] = os.initrd;
        obj["fstype"] = os.fstype;
        obj["bootable"] = os.bootable;
        return obj;
    }

    OSInfo jsonToOsInfo(const QJsonObject &obj)
    {
        /**
         * Parse JSON object into OSInfo struct
         * Handles missing fields gracefully with defaults
         */
        OSInfo os;
        os.name = obj.value("name").toString("");
        os.device = obj.value("device").toString("");
        os.kernel = obj.value("kernel").toString("");
        os.initrd = obj.value("initrd").toString("");
        os.fstype = obj.value("fstype").toString("unknown");
        os.bootable = obj.value("bootable").toBool(true);
        return os;
    }

    QJsonArray osListToJsonArray(const QVector<OSInfo> &oslist)
    {
        /**
         * Convert vector of OSInfo to JSON array
         * Example output:
         * [
         *   { "name": "OS1", "device": "/dev/nvme0n1p2", ... },
         *   { "name": "OS2", "device": "/dev/nvme0n1p3", ... }
         * ]
         */
        QJsonArray array;
        for (const auto &os : oslist)
        {
            array.append(osInfoToJson(os));
        }
        return array;
    }

    QVector<OSInfo> jsonArrayToOsList(const QJsonArray &array)
    {
        /**
         * Convert JSON array to vector of OSInfo
         * Skips invalid entries and continues with valid ones
         */
        QVector<OSInfo> oslist;
        for (const auto &value : array)
        {
            if (value.isObject())
            {
                OSInfo os = jsonToOsInfo(value.toObject());
                if (os.isValid())
                {
                    oslist.append(os);
                }
            }
        }
        return oslist;
    }

    QVector<OSInfo> loadFromFile(const QString &filepath)
    {
        /**
         * Load OS list from JSON file
         * Strategy:
         * 1. Open file for reading
         * 2. Parse JSON document
         * 3. If top-level is array, convert directly
         * 4. If top-level is object, look for "detected_os" or "os_list" field
         * 5. Return parsed OSInfo vector
         */
        QVector<OSInfo> oslist;

        QFile file(filepath);
        if (!file.open(QIODevice::ReadOnly | QIODevice::Text))
        {
            qWarning() << "Could not open file:" << filepath;
            return oslist;
        }

        QByteArray data = file.readAll();
        file.close();

        QJsonDocument doc = QJsonDocument::fromJson(data);
        if (doc.isNull())
        {
            qWarning() << "Invalid JSON in file:" << filepath;
            return oslist;
        }

        // Handle both array and object formats
        if (doc.isArray())
        {
            oslist = jsonArrayToOsList(doc.array());
        }
        else if (doc.isObject())
        {
            QJsonObject obj = doc.object();
            // Try common field names
            if (obj.contains("detected_os"))
            {
                oslist = jsonArrayToOsList(obj.value("detected_os").toArray());
            }
            else if (obj.contains("os_list"))
            {
                oslist = jsonArrayToOsList(obj.value("os_list").toArray());
            }
            else if (obj.contains("operating_systems"))
            {
                oslist = jsonArrayToOsList(obj.value("operating_systems").toArray());
            }
        }

        qInfo() << "Loaded" << oslist.size() << "OS entries from" << filepath;
        return oslist;
    }

    bool saveToFile(const QString &filepath, const QVector<OSInfo> &oslist)
    {
        /**
         * Save OS list to JSON file
         * Strategy:
         * 1. Convert OSInfo vector to JSON array
         * 2. Create JSON document
         * 3. Write to file with proper formatting
         * 4. Return success status
         */
        QJsonArray array = osListToJsonArray(oslist);
        QJsonDocument doc(array);

        QFile file(filepath);
        if (!file.open(QIODevice::WriteOnly | QIODevice::Text))
        {
            qWarning() << "Could not write to file:" << filepath;
            return false;
        }

        // Write with pretty printing (2-space indent)
        file.write(doc.toJson(QJsonDocument::Indented));
        file.close();

        qInfo() << "Saved" << oslist.size() << "OS entries to" << filepath;
        return true;
    }

} // namespace JsonUtils
