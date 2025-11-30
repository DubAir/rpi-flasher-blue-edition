#!/bin/bash
# Upload r.piflasher Blue Edition to GitHub
# This script helps upload the release archive to your GitHub repository

set -e

# Colors
BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║     r.piflasher Blue Edition - GitHub Uploader           ║${NC}"
echo -e "${BLUE}╚═══════════════════════════════════════════════════════════╝${NC}"
echo ""

# Configuration
VERSION="1.0.1"
RELEASE_NAME="rpiflasher-blue-edition-v${VERSION}"
ARCHIVE_PATH="/tmp/${RELEASE_NAME}.tar.gz"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Check if archive exists
if [ ! -f "${ARCHIVE_PATH}" ]; then
    echo -e "${RED}[✗]${NC} Archive not found: ${ARCHIVE_PATH}"
    echo -e "${YELLOW}[!]${NC} Run ./create-release.sh first"
    exit 1
fi

echo -e "${GREEN}[*]${NC} Archive found: ${ARCHIVE_PATH}"
echo -e "${GREEN}[*]${NC} Size: $(du -h "${ARCHIVE_PATH}" | cut -f1)"
echo ""

# Get GitHub information
read -p "Enter your GitHub username: " GITHUB_USER
read -p "Enter your repository name (default: rpiflasher-blue-edition): " GITHUB_REPO
GITHUB_REPO=${GITHUB_REPO:-rpiflasher-blue-edition}

echo ""
echo -e "${YELLOW}Repository Information:${NC}"
echo "  Username: ${GITHUB_USER}"
echo "  Repository: ${GITHUB_REPO}"
echo "  Version: ${VERSION}"
echo ""

# Check if gh CLI is installed
if ! command -v gh &> /dev/null; then
    echo -e "${YELLOW}[!]${NC} GitHub CLI (gh) not found"
    echo ""
    echo "To install GitHub CLI:"
    echo "  Ubuntu/Debian: sudo apt install gh"
    echo "  Or visit: https://cli.github.com/"
    echo ""
    echo -e "${YELLOW}Manual Upload Instructions:${NC}"
    echo "  1. Create a new release on GitHub:"
    echo "     https://github.com/${GITHUB_USER}/${GITHUB_REPO}/releases/new"
    echo ""
    echo "  2. Upload the archive:"
    echo "     ${ARCHIVE_PATH}"
    echo ""
    echo "  3. Use this as the release description:"
    echo ""
    cat << 'EOF'
# r.piflasher Blue Edition v1.0.1

Custom Raspberry Pi Imager with Multi-OS setup and blue/white color scheme.

## 🎨 What's New in v1.0.1

- ✅ **Blue & White Theme**: Clean, professional blue/white color scheme
- ✅ **Multi-OS Setup**: Configure multiple operating systems on one drive
- ✅ **Boot Manager**: Integrated Raspberry Pi 5 boot manager
- ✅ **Partition Tools**: Advanced partition-level writing support
- ✅ **Bug Fixes**: Resolved QML loading issues

## 📦 Installation

### Quick Install
```bash
tar xzf rpiflasher-blue-edition-v1.0.1.tar.gz
cd rpiflasher-blue-edition-v1.0.1
sudo ./install.sh
```

### System Requirements
- Linux (Debian/Ubuntu recommended)
- Qt6 >= 6.8
- 500MB disk space

## 🚀 Usage

Run from terminal:
```bash
rpiflasher
```

Or search for "r.piflasher Blue Edition" in your application menu.

## 📚 Documentation

See `INSTALL_README.md` in the archive for:
- Detailed installation instructions
- Troubleshooting guide
- Feature documentation
- Uninstall procedures

## 🐛 Known Issues

- Qt Wayland plugin warning (harmless, uses X11 fallback)
- Requires `sudo` or `pkexec` for device access

## 📝 Changelog

**v1.0.1** (2025-11-28)
- Changed color scheme to blue/white
- Fixed MultiOsSetupDialog QML loading
- Made Qt6LinguistTools optional
- Improved installation process

**v1.0.0**
- Initial release
- Multi-OS setup feature
- Boot manager integration

## 📄 License

Apache License 2.0 - See LICENSE for details

## 🤝 Contributing

Issues and pull requests welcome!
EOF
    exit 0
fi

# Check if logged in to gh
if ! gh auth status &> /dev/null; then
    echo -e "${YELLOW}[!]${NC} Not logged in to GitHub CLI"
    echo -e "${GREEN}[*]${NC} Please login first:"
    gh auth login
fi

echo -e "${GREEN}[*]${NC} Creating GitHub release..."

# Create release notes file
RELEASE_NOTES="/tmp/release-notes-${VERSION}.md"
cat > "${RELEASE_NOTES}" << 'EOF'
# r.piflasher Blue Edition v1.0.1

Custom Raspberry Pi Imager with Multi-OS setup and blue/white color scheme.

## 🎨 What's New

- ✅ **Blue & White Theme**: Clean, professional blue/white color scheme  
- ✅ **Multi-OS Setup**: Configure multiple operating systems on one drive
- ✅ **Boot Manager**: Integrated Raspberry Pi 5 boot manager
- ✅ **Partition Tools**: Advanced partition-level writing support
- ✅ **Bug Fixes**: Resolved QML loading issues

## 📦 Quick Install

```bash
tar xzf rpiflasher-blue-edition-v1.0.1.tar.gz
cd rpiflasher-blue-edition-v1.0.1
sudo ./install.sh
```

See `INSTALL_README.md` for full documentation.

## 📝 Changelog

**v1.0.1** (2025-11-28)
- Changed color scheme to blue/white
- Fixed MultiOsSetupDialog QML loading
- Made Qt6LinguistTools optional
- Improved installation process
EOF

# Create release
cd "${SCRIPT_DIR}"
gh release create "v${VERSION}" \
    "${ARCHIVE_PATH}" \
    --repo "${GITHUB_USER}/${GITHUB_REPO}" \
    --title "r.piflasher Blue Edition v${VERSION}" \
    --notes-file "${RELEASE_NOTES}"

echo ""
echo -e "${GREEN}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║              Upload Completed Successfully!               ║${NC}"
echo -e "${GREEN}╚═══════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${YELLOW}Release URL:${NC}"
echo "  https://github.com/${GITHUB_USER}/${GITHUB_REPO}/releases/tag/v${VERSION}"
echo ""
echo -e "${GREEN}[✓]${NC} Release published!"
