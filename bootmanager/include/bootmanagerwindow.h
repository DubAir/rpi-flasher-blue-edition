#ifndef BOOTMANAGERWINDOW_H
#define BOOTMANAGERWINDOW_H

#include "osinfo.h"
#include "partition_scanner.h"
#include <QMainWindow>
#include <QListWidget>
#include <QPushButton>
#include <QLabel>
#include <QVector>

/**
 * @class BootManagerWindow
 * @brief Main GUI window for Raspberry Pi Boot Manager
 *
 * Features:
 * - Displays list of detected operating systems
 * - Shows partition and OS details
 * - Boot button to select and boot an OS
 * - Progress indicator during scanning
 * - Error messages for failed operations
 *
 * The window starts a background partition scan on startup.
 */
class BootManagerWindow : public QMainWindow
{
    Q_OBJECT

public:
    /**
     * Constructor
     * @param parent QWidget parent
     */
    explicit BootManagerWindow(QWidget *parent = nullptr);

    /**
     * Destructor
     */
    ~BootManagerWindow();

private slots:
    /**
     * Handle scan completion
     * Called when PartitionScanner finishes scanning
     * @param oslist Vector of detected OS entries
     */
    void onScanFinished(const QVector<OSInfo> &oslist);

    /**
     * Handle scan errors
     * Called when PartitionScanner encounters an error
     * @param message Error description
     */
    void onScanError(const QString &message);

    /**
     * Handle scan progress updates
     * Called periodically during scan
     * @param message Current operation
     * @param current Current item number
     * @param total Total items
     */
    void onScanProgress(const QString &message, int current, int total);

    /**
     * Handle OS selection change
     * Called when user selects a different OS in the list
     */
    void onOSSelected();

    /**
     * Handle Boot button click
     * Shows confirmation dialog and boots selected OS
     */
    void onBootClicked();

private:
    /**
     * Setup the user interface
     * Creates all widgets and layouts
     */
    void setupUI();

    /**
     * Populate the OS list widget with detected operating systems
     */
    void populateOSList();

    /**
     * Display details of selected OS
     * Shows kernel path, initramfs, partition, etc.
     */
    void displayOSDetails();

    /**
     * Update UI state based on scan status
     * Enables/disables buttons during scan
     * @param scanning true if scan in progress, false otherwise
     */
    void setScanningState(bool scanning);

    // UI Components
    QListWidget *m_osListWidget;  ///< List of detected OS
    QPushButton *m_bootButton;    ///< Boot selected OS button
    QPushButton *m_refreshButton; ///< Re-scan partitions button
    QLabel *m_detailsLabel;       ///< OS details display
    QLabel *m_statusLabel;        ///< Status/progress display
    QLabel *m_progressLabel;      ///< Progress indicator

    // Data
    QVector<OSInfo> m_oslist;    ///< Currently detected OS list
    PartitionScanner *m_scanner; ///< Background partition scanner

    /**
     * Get currently selected OS from list
     * @return Selected OSInfo or empty OSInfo if none selected
     */
    OSInfo getSelectedOS() const;
};

#endif // BOOTMANAGERWINDOW_H
