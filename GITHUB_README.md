# r.piflasher Blue Edition 🔵

A custom Raspberry Pi Imager with **Multi-OS Setup** capability and a clean **blue & white theme**.

[![License](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](https://opensource.org/licenses/Apache-2.0)
[![Platform](https://img.shields.io/badge/Platform-Linux-blue)](https://www.linux.org/)
[![Qt](https://img.shields.io/badge/Qt-6.8+-blue)](https://www.qt.io/)

## ✨ Features

- 🎨 **Blue & White Theme**: Professional color scheme replacing the original red
- 🖥️ **Multi-OS Setup**: Configure multiple operating systems on a single drive
- 🔧 **Boot Manager Integration**: Raspberry Pi 5 boot manager built-in
- 💾 **Partition-Level Writing**: Advanced partition management
- ⚡ **All Original Features**: Full Raspberry Pi Imager functionality

## 📸 Screenshots

<!-- Add screenshots here -->

## 📦 Download & Install

### Download Latest Release

**[Download v1.0.1](https://github.com/DubAir/rpiflasher-blue-edition/releases/latest)** (4.6 MB)

### Quick Install

```bash
# Extract the archive
tar xzf rpiflasher-blue-edition-v1.0.1.tar.gz
cd rpiflasher-blue-edition-v1.0.1

# Run the installer
sudo ./install.sh
```

### Install Options

```bash
# Standard installation
sudo ./install.sh

# Clean build (after updates)
sudo ./install.sh --clean

# Debug mode
sudo ./install.sh --debug

# Custom location
sudo ./install.sh --prefix=/custom/path

# Help
./install.sh --help
```

## 🚀 Usage

After installation, run:

```bash
rpiflasher
```

Or search for **"r.piflasher Blue Edition"** in your application menu.

## 💻 System Requirements

- **OS**: Linux (Debian/Ubuntu recommended)
- **Architecture**: x86_64 or ARM64
- **RAM**: 2GB minimum, 4GB recommended
- **Disk Space**: 500MB for installation

### Dependencies

The installer will guide you to install:
- Qt6 (≥6.8): `qt6-base-dev`, `qt6-declarative-dev`, `qt6-svg-dev`
- Build tools: `cmake`, `g++`, `make`, `pkg-config`
- Libraries: `libarchive-dev`, `libcurl4-openssl-dev`, `liblzma-dev`

## 🔧 Building from Source

```bash
# Clone the repository
git clone https://github.com/DubAir/rpiflasher-blue-edition.git
cd rpiflasher-blue-edition

# Install dependencies (Ubuntu/Debian)
sudo apt update
sudo apt install -y cmake g++ make pkg-config \
    qt6-base-dev qt6-declarative-dev qt6-svg-dev \
    libarchive-dev libcurl4-openssl-dev liblzma-dev

# Build and install
sudo ./install.sh
```

## 📚 Documentation

- [Installation Guide](INSTALL_README.md)
- [Multi-OS Setup Guide](MULTI_OS_README.md)
- [Implementation Details](MULTI_OS_IMPLEMENTATION.md)
- [Testing Guide](MULTI_OS_TESTING.md)

## 🆚 What's Different?

### vs. Original Raspberry Pi Imager

| Feature | Original | Blue Edition |
|---------|----------|--------------|
| Color Scheme | Red & White | **Blue & White** ✨ |
| Multi-OS Setup | ❌ | **✅ Auto & Manual** |
| Boot Manager | ❌ | **✅ Pi5 Integrated** |
| Partition Writing | Limited | **✅ Full Support** |

## 🐛 Known Issues

- Qt Wayland plugin warning (harmless, uses X11 fallback)
- Requires `sudo` or `pkexec` for device access
- Translations disabled (optional Qt6LinguistTools)

## 📝 Changelog

### v1.0.1 (2025-11-28)
- ✅ Changed color scheme to blue/white
- ✅ Fixed MultiOsSetupDialog QML loading
- ✅ Made Qt6LinguistTools optional
- ✅ Improved installation process

### v1.0.0
- 🎉 Initial release
- 🚀 Multi-OS setup feature
- 🔧 Boot manager integration

## 🗑️ Uninstall

```bash
sudo ./uninstall.sh
```

## 🤝 Contributing

Contributions welcome! Please:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing`)
5. Open a Pull Request

## 📄 License

Apache License 2.0 - See [license.txt](license.txt) for details.

Based on [Raspberry Pi Imager](https://github.com/raspberrypi/rpi-imager) by Raspberry Pi Ltd.

## 🙏 Acknowledgments

- Raspberry Pi Foundation for the original imager
- Qt Project for the framework
- All contributors and testers

## 📧 Support

- **Issues**: [GitHub Issues](https://github.com/DubAir/rpiflasher-blue-edition/issues)
- **Discussions**: [GitHub Discussions](https://github.com/DubAir/rpiflasher-blue-edition/discussions)

---

Made with 💙 by the community
