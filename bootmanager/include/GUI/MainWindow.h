#ifndef MAIN_WINDOW_H
#define MAIN_WINDOW_H

#include <QMainWindow>
#include <QListWidget>
#include <QPushButton>
#include <QLabel>
#include "../Types.h"
#include <vector>

class MainWindow : public QMainWindow
{
    Q_OBJECT

public:
    MainWindow(const std::vector<OSInfo> &os_list, QWidget *parent = nullptr);
    ~MainWindow();

private slots:
    void onBootButtonClicked();
    void onRefreshButtonClicked();
    void onOSSelected(int index);

private:
    void setupUI();
    void populateOSList();
    void displayOSDetails(const OSInfo &os);

    std::vector<OSInfo> available_os;
    QListWidget *os_list_widget;
    QPushButton *boot_button;
    QPushButton *refresh_button;
    QLabel *details_label;
    QLabel *status_label;
};

#endif // MAIN_WINDOW_H
