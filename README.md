# r.piflasher Blue Edition v1.0.2

Custom Raspberry Pi Imager with Multi-OS Setup Support

**This is a modified fork of Raspberry Pi Imager with enhanced multi-OS capabilities and critical bug fixes.**

## Overview

r.piflasher Blue Edition extends the official Raspberry Pi Imager with:
- ✅ Multi-OS Setup support (multiple operating systems on single storage device)
- ✅ Custom Raspberry Pi 5 Boot Manager integration
- ✅ Partition-level writing capabilities
- ✅ Enhanced error handling and user feedback
- ✅ Blue & white color scheme
- ✅ Critical crash fixes for multi-OS operations

## Recent Updates (v1.0.2)

### Critical Fixes
- Fixed silent application crashes when device preparation fails
- Added clear error messages instead of silent exits
- Enhanced error reporting throughout write process
- Improved multi-OS configuration handling

### Features
- Multi-OS partition selection interface
- Boot manager auto-installation for multi-OS setups
- Partition-specific write operations
- Debug console output for troubleshooting

## Installation

### Quick Install (Linux)

```bash
# Extract the archive
tar xzf rpi-flasher-blue-edition-v1.0.2.tar.gz
cd rpi-flasher-blue-edition-v1.0.2

# Run installer
sudo ./install.sh
```

### Installation Options

```bash
# Standard installation
sudo ./install.sh

# Clean build (after updates)
sudo ./install.sh --clean

# Debug build
sudo ./install.sh --debug

# Custom location
sudo ./install.sh --prefix=/custom/path
```

## Usage

After installation, run:
```bash
rpiflasher
```

Or search for "r.piflasher Blue Edition" in your application menu.

### Debug Mode

For troubleshooting, run with debug output:
```bash
rpiflasher --debug
```

## System Requirements

- **OS**: Linux (Debian/Ubuntu recommended)
- **Architecture**: x86_64 or ARM64
- **RAM**: 2GB minimum, 4GB recommended
- **Disk Space**: 500MB for installation

### Dependencies

The installer will guide you to install:
- Qt6 (≥6.8): qt6-base-dev, qt6-declarative-dev, qt6-svg-dev
- Build tools: cmake, g++, make, pkg-config
- Libraries: libarchive-dev, libcurl4-openssl-dev, liblzma-dev

## Building from Source

### Linux

#### Get dependencies

```bash
sudo apt install --no-install-recommends \
  build-essential cmake git \
  libgnutls28-dev \
  qt6-base-dev qt6-declarative-dev qt6-svg-dev \
  libarchive-dev libcurl4-openssl-dev liblzma-dev \
  libparted-dev e2fsprogs dosfstools
```

#### Build

```bash
cd src
mkdir build
cd build
cmake .. -DCMAKE_BUILD_TYPE=Release
make -j$(nproc)
```

#### Run

```bash
./rpi-imager
```

## Multi-OS Setup

### How It Works

1. Select your storage device
2. Choose "Multi-OS Setup" when prompted
3. Select partition configuration:
   - **Auto-partition**: System automatically divides space equally
   - **Manual partitioning**: Customize each partition size
4. Confirm and begin writing
5. Select first OS to install
6. After first write, repeat process for additional OSes

### Boot Manager

The boot manager automatically installs when:
- You select "Multi-OS Setup" → "Yes"
- Multiple OS partitions are configured
- First partition (2GB) is reserved for boot manager
- Boot menu appears on device startup

## Troubleshooting

### "Permission denied"
```bash
sudo ./install.sh
# or
sudo rpiflasher
```

### "Qt6 not found"
```bash
sudo apt install qt6-base-dev qt6-declarative-dev qt6-svg-dev
```

### Clean rebuild after updates
```bash
sudo rm -rf build
sudo ./install.sh --clean
```

### Multi-OS not working?
- Verify device has sufficient space (at least 32GB recommended)
- Check device is not already partitioned
- Try running with debug flag: `rpiflasher --debug`
- Check console output for error messages

## Uninstall

```bash
sudo ./uninstall.sh
```

## Features

- ✅ Multi-OS Setup with automatic or manual partitioning
- ✅ Custom Raspberry Pi 5 Boot Manager integration
- ✅ Partition-level writing support
- ✅ All original Raspberry Pi Imager features
- ✅ Blue/white color scheme
- ✅ Enhanced error handling
- ✅ Debug console output
- ✅ Portable package support

## Version History

### v1.0.2 (November 30, 2025)
- Fixed critical silent crash issues
- Enhanced error handling and user feedback
- Improved multi-OS configuration support
- Added debug console logging

### v1.0.1
- Initial Blue Edition release
- Multi-OS setup interface
- Boot manager integration
- Custom color scheme

## License

Apache License 2.0 (inherited from Raspberry Pi Imager)

## Contributing

This is a custom fork. For official Raspberry Pi Imager, visit:
https://github.com/raspberrypi/rpi-imager

## Support

For issues with this custom fork:
1. Check the documentation files in this directory
2. Run with `--debug` flag and check console output
3. Review error messages in the UI
4. Verify device is connected and not in use

## Acknowledgments

Based on Raspberry Pi Imager by Raspberry Pi Ltd
Enhanced with multi-OS capabilities and custom branding

---

**Ready to use!** Extract, install, and start flashing multiple OS images.


To build the entire system, you must first build our customised embedded qt:

```sh
./qt/build-qt-embedded.sh
```

Then build the embedded AppImage:

```sh
./create-embedded.sh
```

Package the appImage for use with pi-gen-micro and other Debian systems:

```sh
dpkg-buildpackage -uc -us --profile=embedded
```

And finally, import your new embedded imager into pi-gen-micro for packaging:

```sh
rm ${pi-gen-micro-root}/packages/rpi-imager-embedded*.deb
cp ../rpi-imager-embedded*.deb ${pi-gen-micro-root}/packages/
pushd ${pi-gen-micro-root}/packages/ && dpkg-scanpackages . /dev/null | gzip -9c > Packages.gz && popd
```

## Other notes

### Custom repository

If the application is started with "--repo [your own URL]" it will use a custom image repository.
So can simply create another 'start menu shortcut' to the application with that parameter to use the application with your own images.

### Anonymous metrics (telemetry)

#### Why and what

In order to understand usage of the application (e.g. uptake of Raspberry Pi Imager versions and which images and operating systems are most popular), Raspberry Pi Imager collects anonymous metrics (telemetry) by default. These metrics are used to prioritise and justify work on the Raspberry Pi Imager, and contain the following information:

- The URL of the OS you have selected
- The category of the OS you have selected
- The observed name of the OS you have selected
- The version of Raspberry Pi Imager
- A flag to say if Raspberry Pi Imager is being used on the Desktop or as part of the Network Installer
- The host operating system version (e.g. Windows 11)
- The host operating system architecture (e.g. arm64, x86_64)
- The host operating system locale name (e.g. en-GB)

If the Raspberry Pi Imager is being run a part of the Network Installer, Imager will also collect the revision of Raspberry Pi it is running on.

#### Where is it stored

This web service is hosted by [Heroku](https://www.heroku.com) and only stores an incrementing counter using a [Redis Sorted Set](https://redis.io/topics/data-types#sorted-sets) for each URL, operating system name and category per day in the `eu-west-1` region and does not associate any personal data with those counts. This allows us to query the number of downloads over time and nothing else.

The last 1,500 requests to the service are logged for one week before expiring as this is the [minimum log retention period for Heroku](https://devcenter.heroku.com/articles/logging#log-history-limits).

#### Viewing the data

As the data is stored in aggregate form, only aggregate data is available to any viewer. See what we see at: [rpi-imager-stats](https://rpi-imager-stats.raspberrypi.com)

#### Opting out

The most convenient way to opt-out of anonymous metric collection is via the Raspberry Pi Imager UI:

- Select "App Options"
- Untoggle "Enable anonymous statistics (telemetry) collection"
- Press "Save"
