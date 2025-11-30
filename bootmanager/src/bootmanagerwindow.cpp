#include "bootmanagerwindow.h"
#include "utils/json.h"
#include <QVBoxLayout>
#include <QHBoxLayout>
#include <QListWidgetItem>
#include <QMessageBox>
#include <QWidget>
#include <QDebug>

BootManagerWindow::BootManagerWindow(QWidget *parent)
    : QMainWindow(parent), m_osListWidget(nullptr), m_bootButton(nullptr), m_refreshButton(nullptr), m_detailsLabel(nullptr), m_statusLabel(nullptr), m_progressLabel(nullptr), m_scanner(nullptr)
{
    setWindowTitle("Raspberry Pi Boot Manager");
    setGeometry(100, 100, 700, 500);

    // Setup UI
    setupUI();

    // Create partition scanner
    m_scanner = new PartitionScanner(this);
    connect(m_scanner, &PartitionScanner::scanFinished, this, &BootManagerWindow::onScanFinished);
    connect(m_scanner, &PartitionScanner::scanError, this, &BootManagerWindow::onScanError);
    connect(m_scanner, &PartitionScanner::scanProgress, this, &BootManagerWindow::onScanProgress);

    // Start initial scan on application startup
    m_statusLabel->setText("Scanning for operating systems...");
    setScanningState(true);
    m_scanner->startScan();
}

BootManagerWindow::~BootManagerWindow()
{
}

void BootManagerWindow::setupUI()
{
    /**
     * Build the GUI layout
     * Structure:
     * - Title label
     * - OS list (QListWidget)
     * - OS details (QLabel)
     * - Status/Progress (QLabel)
     * - Boot button
     * - Refresh button
     */
    QWidget *centralWidget = new QWidget(this);
    setCentralWidget(centralWidget);

    QVBoxLayout *mainLayout = new QVBoxLayout(centralWidget);

    // Title
    QLabel *titleLabel = new QLabel("Select Operating System to Boot:");
    titleLabel->setStyleSheet("font-weight: bold; font-size: 12pt;");
    mainLayout->addWidget(titleLabel);

    // OS List
    m_osListWidget = new QListWidget(this);
    m_osListWidget->setMinimumHeight(150);
    connect(m_osListWidget, &QListWidget::itemSelectionChanged,
            this, &BootManagerWindow::onOSSelected);
    mainLayout->addWidget(m_osListWidget);

    // Details
    m_detailsLabel = new QLabel(this);
    m_detailsLabel->setWordWrap(true);
    m_detailsLabel->setStyleSheet("background-color: #f0f0f0; padding: 8px; border-radius: 4px;");
    mainLayout->addWidget(m_detailsLabel);

    // Status
    m_statusLabel = new QLabel(this);
    m_statusLabel->setStyleSheet("color: #666666; font-size: 10pt;");
    mainLayout->addWidget(m_statusLabel);

    // Progress
    m_progressLabel = new QLabel(this);
    m_progressLabel->setStyleSheet("color: #0066cc; font-size: 10pt;");
    mainLayout->addWidget(m_progressLabel);

    // Buttons
    QHBoxLayout *buttonLayout = new QHBoxLayout();

    m_bootButton = new QPushButton("Boot Selected OS", this);
    m_bootButton->setMinimumHeight(40);
    m_bootButton->setStyleSheet("font-weight: bold; font-size: 11pt;");
    connect(m_bootButton, &QPushButton::clicked, this, &BootManagerWindow::onBootClicked);
    buttonLayout->addWidget(m_bootButton);

    m_refreshButton = new QPushButton("Refresh", this);
    m_refreshButton->setMinimumHeight(40);
    connect(m_refreshButton, &QPushButton::clicked, [this]()
            {
        m_osListWidget->clear();
        m_detailsLabel->clear();
        m_statusLabel->setText("Scanning for operating systems...");
        setScanningState(true);
        m_scanner->startScan(); });
    buttonLayout->addWidget(m_refreshButton);

    mainLayout->addLayout(buttonLayout);

    // Set initial state
    setScanningState(true);
}

void BootManagerWindow::populateOSList()
{
    /**
     * Populate the QListWidget with detected OS entries
     * Display format: "OS Name (partition device)"
     */
    m_osListWidget->clear();

    if (m_oslist.isEmpty())
    {
        m_osListWidget->addItem("No bootable OS detected");
        return;
    }

    for (const auto &os : m_oslist)
    {
        m_osListWidget->addItem(os.displayString());
    }

    // Auto-select first item
    if (m_osListWidget->count() > 0)
    {
        m_osListWidget->setCurrentRow(0);
        onOSSelected();
    }
}

void BootManagerWindow::onOSSelected()
{
    /**
     * Handle OS selection change
     * Display details of the newly selected OS
     */
    displayOSDetails();
}

void BootManagerWindow::displayOSDetails()
{
    /**
     * Display detailed information about selected OS
     * Shows: kernel path, initramfs path, partition, filesystem type
     */
    OSInfo os = getSelectedOS();

    if (!os.isValid())
    {
        m_detailsLabel->setText("Select an OS to view details.");
        return;
    }

    QString details = QString(
                          "<b>Operating System Details:</b><br><br>"
                          "<b>Name:</b> %1<br>"
                          "<b>Partition:</b> %2<br>"
                          "<b>Filesystem:</b> %3<br>"
                          "<b>Kernel:</b> %4<br>"
                          "<b>Initramfs:</b> %5")
                          .arg(
                              os.name,
                              os.device,
                              os.fstype,
                              os.kernel,
                              os.initrd.isEmpty() ? "(none)" : os.initrd);

    m_detailsLabel->setText(details);
}

OSInfo BootManagerWindow::getSelectedOS() const
{
    /**
     * Get the currently selected OS from the list
     */
    int row = m_osListWidget->currentRow();
    if (row >= 0 && row < m_oslist.size())
    {
        return m_oslist.at(row);
    }
    return OSInfo();
}

void BootManagerWindow::onBootClicked()
{
    /**
     * Handle Boot button click
     * 1. Get selected OS
     * 2. Show confirmation dialog
     * 3. Print boot information to stdout
     * TODO: Implement actual kexec boot when ready
     */
    OSInfo os = getSelectedOS();

    if (!os.isValid())
    {
        QMessageBox::warning(this, "No Selection", "Please select an OS to boot.");
        return;
    }

    // Show confirmation dialog
    QString confirmText = QString(
                              "Boot the following operating system?\n\n"
                              "Name: %1\n"
                              "Partition: %2\n"
                              "Kernel: %3")
                              .arg(os.name, os.device, os.kernel);

    QMessageBox::StandardButton reply = QMessageBox::question(
        this,
        "Confirm Boot",
        confirmText,
        QMessageBox::Yes | QMessageBox::No);

    if (reply != QMessageBox::Yes)
    {
        return;
    }

    // Print boot information to stdout
    // This is where real kernel loading would occur
    qInfo() << "===== BOOT SELECTION =====";
    qInfo() << "Selected OS:" << os.name;
    qInfo() << "Partition:" << os.device;
    qInfo() << "Kernel:" << os.kernel;
    qInfo() << "Initramfs:" << (os.initrd.isEmpty() ? "(none)" : os.initrd);
    qInfo() << "==========================";

    qInfo() << "[SIMULATION] In production, kexec would load the kernel now";
    qInfo() << "[SIMULATION] Boot not actually executed in simulation mode";

    // Update status
    m_statusLabel->setText(QString("Boot simulation: Selected %1").arg(os.name));
}

void BootManagerWindow::onScanFinished(const QVector<OSInfo> &oslist)
{
    /**
     * Handle completion of partition scan
     * 1. Store results
     * 2. Populate UI
     * 3. Save to JSON
     * 4. Update status
     */
    m_oslist = oslist;

    qInfo() << "Scan complete. Found" << oslist.size() << "bootable OS";

    if (oslist.isEmpty())
    {
        m_statusLabel->setText("No bootable operating systems found.");
        m_detailsLabel->setText(
            "<b>No OS Detected</b><br><br>"
            "Make sure:<br>"
            "- NVMe/USB/SD drive is connected<br>"
            "- /boot directory exists with kernel files<br>"
            "- Run with sudo for partition access");
    }
    else
    {
        m_statusLabel->setText(QString("Found %1 bootable OS").arg(oslist.size()));
    }

    // Save to JSON
    bool saved = JsonUtils::saveToFile("/boot/os_list.json", oslist);
    if (saved)
    {
        qInfo() << "OS list saved to /boot/os_list.json";
    }
    else
    {
        qWarning() << "Could not save OS list to /boot/os_list.json"
                   << "(might not have write permission)";
    }

    populateOSList();
    setScanningState(false);
}

void BootManagerWindow::onScanError(const QString &message)
{
    /**
     * Handle scan error
     * Display error message and allow retry
     */
    qWarning() << "Scan error:" << message;
    m_statusLabel->setText(QString("Error: %1").arg(message));
    m_detailsLabel->setText(message);
    setScanningState(false);
}

void BootManagerWindow::onScanProgress(const QString &message, int current, int total)
{
    /**
     * Handle progress updates during scan
     * Show current operation and progress
     */
    m_progressLabel->setText(QString("%1 (%2/%3)").arg(message, QString::number(current), QString::number(total)));
}

void BootManagerWindow::setScanningState(bool scanning)
{
    /**
     * Update UI to reflect scanning state
     * Disable buttons during scan to prevent conflicts
     */
    m_bootButton->setEnabled(!scanning);
    m_refreshButton->setEnabled(!scanning);
    m_osListWidget->setEnabled(!scanning);
}
