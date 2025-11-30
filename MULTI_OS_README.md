# r.piflasher Blue Edition - Multi-OS Setup Feature

## Overview

This feature adds multi-operating system installation support to r.piflasher (a custom fork of Raspberry Pi Imager), allowing users to install and boot multiple operating systems from a single storage device.

## User-Facing Features

### 1. Multi-OS Setup Dialog

After selecting a storage device, users are presented with a dialog offering:

- **Single OS Installation** (default behavior)
- **Multi-OS Installation** (new feature)

### 2. Partition Configuration Modes

#### Auto-Partition
- Automatically divides storage equally across specified number of OSes (2-10)
- Reserves 2 GB for boot manager
- Shows live preview of partition layout
- Ideal for users who want simplicity

#### Manual Partition
- User specifies exact size for each OS partition
- Validates total size doesn't exceed drive capacity
- Add/remove OS partitions dynamically (2-10 OSes)
- Shows remaining space in real-time
- Ideal for users who need custom configurations

### 3. Boot Manager

The first partition (2 GB) is automatically reserved for a boot manager that will:
- Present a boot menu at startup
- Allow selection between installed operating systems
- Support timeout/default OS configuration
- Enable chain-loading into each OS partition

## Technical Implementation

### Architecture

```
User Workflow:
  Device Selection → OS Selection → Storage Selection
                                          ↓
                            Multi-OS Setup Dialog (NEW)
                                          ↓
                      ┌─────────────────────────────┐
                      │  Yes (Multi-OS) │ No (Single) │
                      └─────────┬───────┴─────────────┘
                                │
                      ┌─────────▼──────────┐
                      │ Auto │ Manual      │
                      └──┬───┴──┬──────────┘
                         │      │
                  Partition Configuration
                         │
                 Customization Steps
                         │
                    Write Process
```

### Frontend (QML/JavaScript) - ✅ COMPLETED

**Files Created:**
- `src/wizard/dialogs/MultiOsSetupDialog.qml` - Main dialog UI (613 lines)
- `MULTI_OS_IMPLEMENTATION.md` - Technical documentation
- `MULTI_OS_TESTING.md` - Testing guide

**Files Modified:**
- `src/wizard/StorageSelectionStep.qml` - Integration point, partition calculation
- `src/wizard/WizardContainer.qml` - State management

**State Properties Added to WizardContainer:**
```qml
property bool multiOsEnabled: false
property string multiOsPartitionMode: ""  // "auto" or "manual"
property int multiOsCount: 2
property var multiOsManualPartitions: []
property var partitionPlan: []
```

**Partition Plan Format:**
```json
[
  {
    "label": "Boot Manager",
    "sizeGB": 2.0,
    "type": "boot"
  },
  {
    "label": "OS 1",
    "sizeGB": 15.5,
    "type": "os"
  },
  {
    "label": "OS 2",
    "sizeGB": 15.5,
    "type": "os"
  }
]
```

### Backend (C++) - ⚠️ TODO

The frontend UI and state management are complete, but the actual partition creation and boot manager installation require C++ backend implementation.

**Required Work:**
1. Partition table creation (GPT)
2. Partition formatting (FAT32 for boot, ext4 for OS)
3. Boot manager installation (GRUB2 recommended)
4. Boot configuration generation
5. Image writing to specific partitions

See `MULTI_OS_IMPLEMENTATION.md` for detailed backend guide.

## Usage Example

### Auto-Partition Example (3 OSes on 64GB NVMe)

1. User selects Raspberry Pi 5 + Raspberry Pi OS + 64GB NVMe
2. Multi-OS Dialog appears
3. User clicks "Yes - Set up multiple operating systems"
4. User clicks "Auto-partition: Divide storage equally"
5. User enters "3" for number of OSes
6. Preview shows:
   - Boot Manager: 2.00 GB
   - OS 1: 20.67 GB
   - OS 2: 20.67 GB
   - OS 3: 20.67 GB
7. User clicks "Confirm Auto-Partition"
8. Proceeds through customization and writes image

**Result:** First OS is written to second partition. User can later write additional OSes to remaining partitions.

### Manual Partition Example (Mixed sizes)

1. User selects storage device
2. Multi-OS Dialog → "Yes" → "Manual partitioning"
3. User configures:
   - Boot Manager: 2 GB (fixed)
   - OS 1 (Raspberry Pi OS): 25 GB
   - OS 2 (Ubuntu Server): 15 GB
   - OS 3 (Testing OS): 10 GB
4. Validation passes (52 GB total on 64GB drive)
5. User confirms configuration

## Integration Points

### Storage Selection Flow

**Before (Original):**
```
Storage Selected → Enable Next Button → Proceed to Customization
```

**After (with Multi-OS):**
```
Storage Selected → Multi-OS Dialog Opens
                       ↓
         [User configures partitioning]
                       ↓
         Partition plan stored in state
                       ↓
          Enable Next Button → Proceed
```

### State Management

Multi-OS state is:
- ✅ Initialized to disabled on wizard start
- ✅ Cleared when OS selection changes
- ✅ Cleared when storage device changes
- ✅ Cleared when "Write Another" is initiated
- ✅ Preserved during customization steps
- ✅ Available to backend at write time

### Dialog Lifecycle

```javascript
// When storage selected:
showMultiOsSetupDialog(device, name, sizeGB)
  → Dialog opens with drive info
  → User interacts with UI
  → onConfirmed: stores config, advances workflow
  → onCancelled: closes dialog, keeps storage selected
```

## Compatibility

### Preserves Existing Functionality

- ✅ Single OS mode works identically to original
- ✅ All existing customization steps unchanged
- ✅ No impact on users who choose "No" to multi-OS
- ✅ System drive warning still functions
- ✅ Network connectivity checks still work
- ✅ "Write Another" feature compatible

### Tested Configurations

Frontend testing completed on:
- ✅ Dialog UI rendering
- ✅ Auto-partition calculations
- ✅ Manual partition validation
- ✅ State persistence
- ✅ Navigation flow
- ✅ Cancel/back behavior

## Known Limitations

### Current Frontend-Only Implementation

**What Works:**
- ✅ Multi-OS dialog appears and functions
- ✅ Partition plan is calculated correctly
- ✅ State is stored and accessible
- ✅ UI is polished and accessible
- ✅ Validation prevents invalid configurations

**What Doesn't Work Yet:**
- ❌ Actual partition creation (writes to entire device)
- ❌ Boot manager installation
- ❌ Writing to specific partitions
- ❌ Multi-OS verification

**Impact:** Users can configure multi-OS setup, but the write process will behave as single-OS until backend is implemented.

### Future Enhancements

1. **Post-Installation Management**
   - Detect existing multi-OS setup
   - Update individual OS partitions
   - Remove/resize partitions

2. **Boot Manager Customization**
   - Custom timeout values
   - Theme/color configuration
   - Default OS selection

3. **Advanced Features**
   - Shared data partition
   - Swap partition configuration
   - Custom filesystem types

## Development Notes

### Code Style

Follows existing r.piflasher conventions:
- QML components use Qt Quick 6
- Signals for dialog completion
- BaseDialog inheritance for consistency
- Style constants from `Style.qml`
- Accessible UI with proper ARIA support

### Testing

See `MULTI_OS_TESTING.md` for comprehensive test procedures.

Quick verification:
```bash
# Build the project
cd rpi-imager
mkdir build && cd build
cmake ..
make

# Run the application
./rpi-imager
```

### Console Debugging

When a partition plan is calculated, you'll see:
```
r.piflasher: Partition plan calculated: [...]
```

In QML debugger, inspect:
```javascript
wizardContainer.multiOsEnabled
wizardContainer.partitionPlan
```

## Contributing

To complete the backend implementation:

1. Read `MULTI_OS_IMPLEMENTATION.md` thoroughly
2. Implement partition creation in `imagewriter.cpp`
3. Add boot manager installer (see recommended GRUB2 approach)
4. Modify `DownloadExtractThread` for partition-specific writes
5. Update progress reporting
6. Test on actual Raspberry Pi hardware with NVMe

## License

Same as parent project (Apache 2.0)

## Credits

Multi-OS Setup feature designed and implemented for r.piflasher Blue Edition.
Based on Raspberry Pi Imager by Raspberry Pi Ltd.

---

**Status:** Frontend Complete ✅ | Backend TODO ⚠️

For technical details, see `MULTI_OS_IMPLEMENTATION.md`
For testing procedures, see `MULTI_OS_TESTING.md`
