#include "GUI/MainWindow.h"
#include <QVBoxLayout>
#include <QHBoxLayout>
#include <QListWidgetItem>
#include <QMessageBox>

MainWindow::MainWindow(const std::vector<OSInfo> &os_list, QWidget *parent)
    : QMainWindow(parent), available_os(os_list)
{
    setWindowTitle("Raspberry Pi 5 Boot Manager");
    setGeometry(100, 100, 600, 400);
    setupUI();
    populateOSList();
}

MainWindow::~MainWindow()
{
    // Cleanup
}

void MainWindow::setupUI()
{
    QWidget *central = new QWidget(this);
    setCentralWidget(central);

    QVBoxLayout *main_layout = new QVBoxLayout(central);

    // Title
    QLabel *title = new QLabel("Select Operating System to Boot:", this);
    main_layout->addWidget(title);

    // OS List
    os_list_widget = new QListWidget(this);
    connect(os_list_widget, &QListWidget::itemSelectionChanged,
            this, [this]()
            {
        if (!os_list_widget->selectedItems().isEmpty()) {
            onOSSelected(os_list_widget->row(os_list_widget->selectedItems()[0]));
        } });
    main_layout->addWidget(os_list_widget);

    // Details
    details_label = new QLabel(this);
    details_label->setWordWrap(true);
    main_layout->addWidget(details_label);

    // Status
    status_label = new QLabel(this);
    status_label->setStyleSheet("color: gray;");
    main_layout->addWidget(status_label);

    // Buttons
    QHBoxLayout *button_layout = new QHBoxLayout();

    boot_button = new QPushButton("Boot Selected OS", this);
    connect(boot_button, &QPushButton::clicked, this, &MainWindow::onBootButtonClicked);
    button_layout->addWidget(boot_button);

    refresh_button = new QPushButton("Refresh", this);
    connect(refresh_button, &QPushButton::clicked, this, &MainWindow::onRefreshButtonClicked);
    button_layout->addWidget(refresh_button);

    main_layout->addLayout(button_layout);
}

void MainWindow::populateOSList()
{
    os_list_widget->clear();
    for (const auto &os : available_os)
    {
        os_list_widget->addItem(QString::fromStdString(os.name));
    }
}

void MainWindow::displayOSDetails(const OSInfo &os)
{
    QString details = QString(
                          "<b>Partition:</b> %1<br>"
                          "<b>Kernel:</b> %2<br>"
                          "<b>Initramfs:</b> %3<br>"
                          "<b>Filesystem:</b> %4")
                          .arg(QString::fromStdString(os.partition),
                               QString::fromStdString(os.kernel_path),
                               QString::fromStdString(os.initramfs_path),
                               QString::fromStdString(os.filesystem_type));

    details_label->setText(details);
}

void MainWindow::onBootButtonClicked()
{
    auto selected = os_list_widget->selectedItems();
    if (selected.isEmpty())
    {
        QMessageBox::warning(this, "No Selection", "Please select an OS to boot.");
        return;
    }

    int index = os_list_widget->row(selected[0]);
    if (index >= 0 && index < (int)available_os.size())
    {
        status_label->setText("Booting: " + QString::fromStdString(available_os[index].name) + "...");
        // TODO: Call BootManager to boot selected OS
    }
}

void MainWindow::onRefreshButtonClicked()
{
    // TODO: Refresh OS list
    status_label->setText("Refreshing...");
}

void MainWindow::onOSSelected(int index)
{
    if (index >= 0 && index < (int)available_os.size())
    {
        displayOSDetails(available_os[index]);
    }
}
