#include "CLI/TextUI.h"
#include <iostream>
#include <iomanip>

TextUI::TextUI()
{
    // Initialize text UI
}

TextUI::~TextUI()
{
    // Cleanup
}

int TextUI::showMenu(const std::vector<OSInfo> &os_list)
{
    clearScreen();
    printSeparator();
    std::cout << "  Raspberry Pi 5 Boot Manager - Select Operating System" << std::endl;
    printSeparator();
    std::cout << std::endl;

    if (os_list.empty())
    {
        std::cout << "No operating systems detected." << std::endl;
        return -1;
    }

    for (size_t i = 0; i < os_list.size(); ++i)
    {
        std::cout << "  [" << (i + 1) << "] " << os_list[i].name << std::endl;
    }
    std::cout << "  [0] Exit" << std::endl;
    std::cout << std::endl;

    std::string input = getUserInput();
    try
    {
        int choice = std::stoi(input);
        if (choice >= 0 && choice <= (int)os_list.size())
        {
            return choice - 1; // Return -1 for exit
        }
    }
    catch (...)
    {
        // Invalid input
    }

    std::cout << "Invalid selection." << std::endl;
    return -1;
}

void TextUI::showOSDetails(const OSInfo &os)
{
    std::cout << std::endl;
    printSeparator();
    std::cout << "  Operating System Details" << std::endl;
    printSeparator();
    std::cout << "  Name:        " << os.name << std::endl;
    std::cout << "  Partition:   " << os.partition << std::endl;
    std::cout << "  Filesystem:  " << os.filesystem_type << std::endl;
    std::cout << "  Kernel:      " << os.kernel_path << std::endl;
    std::cout << "  Initramfs:   " << os.initramfs_path << std::endl;
    std::cout << "  Boot Args:   " << os.boot_args << std::endl;
    std::cout << std::endl;
}

bool TextUI::showConfirmation(const std::string &message)
{
    std::cout << message << " (y/n): ";
    std::string input = getUserInput();
    return (input == "y" || input == "Y" || input == "yes" || input == "YES");
}

void TextUI::showStatus(const std::string &message)
{
    std::cout << "Status: " << message << std::endl;
}

void TextUI::showError(const std::string &message)
{
    std::cout << "Error: " << message << std::endl;
}

void TextUI::clearScreen()
{
    std::cout << "\033[2J\033[H"; // ANSI escape codes to clear screen
}

void TextUI::printSeparator()
{
    std::cout << "  " << std::string(50, '-') << std::endl;
}

std::string TextUI::getUserInput()
{
    std::cout << "> ";
    std::string input;
    std::getline(std::cin, input);
    return input;
}
