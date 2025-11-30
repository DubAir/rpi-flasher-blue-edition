╔═══════════════════════════════════════════════════════════╗
║  Raspberry Pi Flasher - Blue Edition v1.0.1              ║
║  Clean Working Archive - Ready to Build & Run            ║
╚═══════════════════════════════════════════════════════════╝

✨ WHAT'S CHANGED:
  • Color scheme: Red → Blue (#1e56ab)
  • Title: "Raspberry Pi Flasher - Blue Edition"
  • All UI elements updated to blue theme
  • Multi-OS setup with boot manager auto-install

🚀 QUICK START:

  1. Extract this archive
  2. Run installation:
     cd rpiflasher-blue-edition-v1.0.1-blue
     sudo ./install.sh --clean

  3. Launch:
     rpiflasher

📋 FEATURES:
  ✓ Blue & white color theme
  ✓ Multi-OS setup wizard
  ✓ Boot manager (auto-installs for multi-OS)
  ✓ Partition-level writing
  ✓ Custom branding ready

🔧 SYSTEM REQUIREMENTS:
  • OS: Linux (Debian/Ubuntu/Raspberry Pi OS)
  • Qt6 ≥ 6.8
  • 2GB RAM minimum
  • 500MB disk space

📦 WHAT'S INCLUDED:
  • Full source code (C++ & QML)
  • Boot manager (Python)
  • Build system (CMake)
  • Installation scripts
  • All dependencies configuration

🎨 COLOR SCHEME (Already Applied):
  • Primary: #1e56ab (blue)
  • Hover: #c7d9ea (light blue)
  • Focus: #124589 (dark blue)
  • Highlight: #4578d6 (bright blue)

⚙️ BUILD OPTIONS:
  Standard:     ./install.sh --clean
  Portable:     ./portable-installer.sh
  Development:  ./install.sh --dev

🆘 TROUBLESHOOTING:
  • "Permission denied": Use sudo ./install.sh
  • "Qt6 not found": Install qt6-base-dev
  • Clean build: sudo rm -rf build && ./install.sh --clean

📝 VERSION INFO:
  Version: 1.0.1 Blue Edition
  Base: Raspberry Pi Imager (modified)
  Date: November 2025
  License: Apache 2.0

🎯 BOOT MANAGER:
  Automatically installs when you:
  • Select "Multi-OS Setup" in UI
  • Choose multiple operating systems
  • Wizard confirms during write

No manual configuration needed!

For more details, see:
  • INSTALL_README.md - Installation guide
  • README.md - Original documentation
  • bootmanager/README.md - Boot manager info
