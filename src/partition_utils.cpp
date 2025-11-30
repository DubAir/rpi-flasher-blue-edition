/*
 * Implementation of simple partition enumeration helpers using /sys and /proc.
 */

#include "partition_utils.h"
#include <QDir>
#include <QFile>
#include <QTextStream>
#include <QRegularExpression>

namespace rpi_imager {

QList<QString> listPartitions()
{
    QList<QString> result;

    const QDir sysBlockDir("/sys/block");
    if (!sysBlockDir.exists())
        return result;

    const QStringList blocks = sysBlockDir.entryList(QDir::Dirs | QDir::NoDotAndDotDot);

    for (const QString &b : blocks) {
        QDir devdir(sysBlockDir.filePath(b));
        const QStringList children = devdir.entryList(QDir::Dirs | QDir::NoDotAndDotDot);
        for (const QString &c : children) {
            // skip control entries
            if (c == QLatin1String("device") || c == QLatin1String("holders") || c == QLatin1String("slaves"))
                continue;

            // partition names usually start with parent name
            if (c.startsWith(b)) {
                QString devnode = QLatin1String("/dev/") + c;
                QFile f(devnode);
                if (f.exists()) result.append(devnode);
            }
        }
    }

    return result;
}

quint64 partitionSizeBytes(const QString &partition)
{
    // Expect partition like /dev/sda1 or /dev/mmcblk0p1 or /dev/nvme0n1p1
    if (!partition.startsWith("/dev/"))
        return 0;

    QString dev = partition.mid(5); // strip /dev/

    // Find parent device
    // parent is prefix of partition name: e.g., sda <- sda1, mmcblk0 <- mmcblk0p1
    // Try all sysfs parent candidates under /sys/block
    QDir sysBlockDir("/sys/block");
    if (!sysBlockDir.exists()) return 0;

    const QStringList blocks = sysBlockDir.entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    for (const QString &b : blocks) {
        if (dev.startsWith(b)) {
            // read size file in /sys/block/<parent>/<partition>/size
            QString sizePath = QStringLiteral("/sys/block/%1/%2/size").arg(b, dev);
            QFile f(sizePath);
            if (!f.open(QIODevice::ReadOnly | QIODevice::Text))
                return 0;
            QTextStream in(&f);
            QString s = in.readLine().trimmed();
            f.close();
            bool ok = false;
            quint64 sectors = s.toULongLong(&ok);
            if (!ok) return 0;
            // read logical_block_size from parent
            quint64 lbs = 512;
            QString lbspath = QStringLiteral("/sys/block/%1/queue/logical_block_size").arg(b);
            QFile lbp(lbspath);
            if (lbp.open(QIODevice::ReadOnly | QIODevice::Text)) {
                QTextStream lin(&lbp);
                QString lbsStr = lin.readLine().trimmed();
                lbp.close();
                bool ok2 = false;
                quint64 lbsVal = lbsStr.toULongLong(&ok2);
                if (ok2 && lbsVal > 0) lbs = lbsVal;
            }
            return sectors * lbs;
        }
    }

    return 0;
}

} // namespace rpi_imager
