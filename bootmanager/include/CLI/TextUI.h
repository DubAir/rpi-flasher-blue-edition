#ifndef TEXT_UI_H
#define TEXT_UI_H

#include "../Types.h"
#include <vector>
#include <string>

class TextUI
{
public:
    TextUI();
    ~TextUI();

    /**
     * Display main menu and handle user selection
     * @param os_list Vector of available operating systems
     * @return Index of selected OS or -1 if cancelled
     */
    int showMenu(const std::vector<OSInfo> &os_list);

    /**
     * Display OS details
     * @param os Operating system to display
     */
    void showOSDetails(const OSInfo &os);

    /**
     * Show confirmation prompt
     * @param message Message to display
     * @return true if user confirms, false otherwise
     */
    bool showConfirmation(const std::string &message);

    /**
     * Show status message
     * @param message Message to display
     */
    void showStatus(const std::string &message);

    /**
     * Show error message
     * @param message Error message to display
     */
    void showError(const std::string &message);

    /**
     * Clear screen
     */
    void clearScreen();

private:
    /**
     * Display separator line
     */
    void printSeparator();

    /**
     * Get user input
     * @return User input string
     */
    std::string getUserInput();
};

#endif // TEXT_UI_H
