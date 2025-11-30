/**
 * @file main.cpp
 * @brief Pi5 Boot Manager - Entry Point
 *
 * Handles command-line argument parsing and GUI initialization.
 * Supports multiple UI modes:
 * - GUI Mode: Qt6 graphical interface (default if no args)
 * - Text Mode: Console interface (for headless systems)
 *
 * Usage:
 *   pi5-boot-manager              # GUI mode
 *   pi5-boot-manager --gui        # Explicit GUI mode
 *   pi5-boot-manager --text       # Text/console mode
 *   pi5-boot-manager --help       # Show help
 */

#include "bootmanagerwindow.h"
#include <QApplication>
#include <QCommandLineParser>
#include <QDebug>
#include <iostream>

/**
 * Display help message
 */
void showHelp()
{
    std::cout << "Pi5 Boot Manager - Raspberry Pi 5 OS Boot Selector\n"
              << "\n"
              << "Usage: pi5-boot-manager [OPTIONS]\n"
              << "\n"
              << "Options:\n"
              << "  --gui, -g            Run in GUI mode (default)\n"
              << "  --text, -t           Run in text mode (console)\n"
              << "  --help, -h           Show this help message\n"
              << "  --version, -v        Show version information\n"
              << "\n"
              << "Examples:\n"
              << "  pi5-boot-manager              # Start GUI\n"
              << "  pi5-boot-manager --text      # Start text mode\n"
              << "\n"
              << "Notes:\n"
              << "  - Requires root/sudo for partition access\n"
              << "  - GUI mode requires X11/Wayland display\n"
              << "  - Text mode works over serial console\n"
              << "  - Detected OS list saved to /boot/os_list.json\n"
              << std::endl;
}

/**
 * Show version information
 */
void showVersion()
{
    std::cout << "Pi5 Boot Manager v1.0.0\n"
              << "Qt6 Edition\n"
              << "For Raspberry Pi 5 (ARM64)\n"
              << std::endl;
}

int main(int argc, char *argv[])
{
    /**
     * Main entry point
     *
     * Initialization sequence:
     * 1. Create QApplication (required for Qt)
     * 2. Parse command-line arguments
     * 3. Determine UI mode
     * 4. Launch appropriate interface
     *
     * Future work:
     * - Add text/console mode implementation
     * - Add configuration file support
     * - Add boot configuration options
     */

    // For GUI mode, we need to create QApplication early
    QApplication app(argc, argv);

    // Setup command-line parser
    QCommandLineParser parser;
    parser.setApplicationDescription("Raspberry Pi Boot Manager - Select and boot OS from multiple partitions");
    parser.addHelpOption();
    parser.addVersionOption();

    // Define command-line options
    QCommandLineOption guiOption(QStringList() << "g" << "gui",
                                 "Run in GUI mode (default)");
    QCommandLineOption textOption(QStringList() << "t" << "text",
                                  "Run in text mode (console)");

    parser.addOption(guiOption);
    parser.addOption(textOption);

    // Process arguments
    parser.process(app);

    // Determine UI mode from arguments
    bool guiMode = true; // GUI is default
    if (parser.isSet(textOption))
    {
        guiMode = false;
    }

    try
    {
        if (guiMode)
        {
            /**
             * GUI Mode
             * - Create and show main window
             * - Window handles partition scanning in background
             * - Window manages OS selection and boot
             */
            qInfo() << "Starting Pi5 Boot Manager in GUI mode";
            BootManagerWindow window;
            window.show();
            return app.exec();
        }
        else
        {
            /**
             * Text/Console Mode
             * TODO: Implement text-based UI
             * Should provide:
             * - Menu-driven OS selection
             * - Works over serial console
             * - No display/X11 required
             */
            qInfo() << "Text mode not yet implemented";
            std::cout << "Text mode is not yet implemented.\n"
                      << "Please use GUI mode or run with --help for more information.\n"
                      << std::endl;
            return 1;
        }
    }
    catch (const std::exception &e)
    {
        qCritical() << "Fatal error:" << e.what();
        std::cerr << "Fatal error: " << e.what() << std::endl;
        return 1;
    }

    return 0;
}
