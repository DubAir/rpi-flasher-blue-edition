# Multi-OS Setup Testing Guide
## r.piflasher Blue Edition

## Prerequisites
- Built version of r.piflasher with Multi-OS feature
- Test storage device (NVMe/SD/USB) - **Use a device with no important data**
- Multiple OS images for testing

## Manual Testing Procedure

### Test 1: Single OS Mode (Regression Test)
**Purpose:** Ensure existing single-OS workflow still works

1. Launch r.piflasher
2. Select Device → Raspberry Pi 5
3. Select OS → Raspberry Pi OS (64-bit)
4. Select Storage → Test NVMe drive
5. **Multi-OS Setup Dialog should appear**
6. Click "No - Install a single operating system"
7. Proceed through customization (hostname, WiFi, etc.)
8. Click "Next" and verify write starts normally
9. ✅ **PASS if:** Write completes successfully, no errors

### Test 2: Auto-Partition with 2 OSes
**Purpose:** Test basic auto-partitioning

1. Launch r.piflasher
2. Select Device → Raspberry Pi 5
3. Select OS → Raspberry Pi OS (64-bit)
4. Select Storage → Test NVMe drive (32GB recommended)
5. **Multi-OS Setup Dialog appears**
6. Click "Yes - Set up multiple operating systems"
7. Click "Auto-partition: Divide storage equally"
8. Keep default "2" operating systems
9. Verify partition preview shows:
   - Boot Manager: 2.00 GB
   - OS 1: ~15.00 GB
   - OS 2: ~15.00 GB
10. Click "Confirm Auto-Partition"
11. Proceed through customization
12. Click "Next" to start write
13. ✅ **PASS if:** Dialog closes, storage is selected, Next button is enabled

### Test 3: Auto-Partition with 5 OSes
**Purpose:** Test auto-partitioning with multiple OSes

1. Repeat Test 2 steps 1-7
2. Enter "5" in the OS count field
3. Verify partition preview updates with 5 OS partitions
4. Click "Confirm Auto-Partition"
5. ✅ **PASS if:** Partition sizes are calculated correctly (total ≤ drive capacity)

### Test 4: Manual Partition - Valid Configuration
**Purpose:** Test manual partition configuration

1. Launch r.piflasher
2. Select Device, OS, Storage (32GB drive)
3. Multi-OS Dialog → "Yes"
4. Click "Manual partitioning: Set partition sizes myself"
5. Verify Boot Manager shows 2 GB (reserved, non-editable)
6. Set OS 1 size: 10 GB
7. Set OS 2 size: 15 GB
8. Verify validation message shows remaining space
9. Click "Confirm Manual Partitions"
10. ✅ **PASS if:** Configuration accepted, dialog closes

### Test 5: Manual Partition - Invalid Configuration (Exceeds Capacity)
**Purpose:** Test partition size validation

1. Launch r.piflasher
2. Select Device, OS, Storage (32GB drive)
3. Multi-OS Dialog → "Yes" → "Manual partitioning"
4. Set OS 1 size: 20 GB
5. Set OS 2 size: 20 GB
6. Verify error message: "Total size exceeds available space"
7. Verify "Confirm Manual Partitions" button is **disabled**
8. Reduce OS 2 size to 10 GB
9. Verify button becomes **enabled**
10. ✅ **PASS if:** Validation prevents exceeding capacity

### Test 6: Manual Partition - Add/Remove Partitions
**Purpose:** Test dynamic partition management

1. Launch r.piflasher
2. Multi-OS Dialog → "Yes" → "Manual partitioning"
3. Default shows 2 OS partitions
4. Click "+ Add OS Partition"
5. Verify OS 3 appears with default 10 GB
6. Click "Remove" on OS 2
7. Verify OS 2 is removed, OS 3 becomes OS 2
8. Add partitions until reaching 10 total
9. Verify "+ Add OS Partition" button disappears at limit
10. ✅ **PASS if:** Add/remove works correctly, limits enforced

### Test 7: Cancel During Multi-OS Setup
**Purpose:** Test cancellation behavior

1. Launch r.piflasher
2. Select Device, OS, Storage
3. Multi-OS Dialog appears
4. Click "CANCEL"
5. Verify dialog closes
6. Verify storage is still selected (Next button should be enabled)
7. ✅ **PASS if:** Cancelling doesn't break the workflow

### Test 8: Back Navigation in Multi-OS Dialog
**Purpose:** Test navigation within dialog

1. Launch r.piflasher
2. Multi-OS Dialog → "Yes"
3. Partition config screen appears
4. Click "Auto-partition"
5. Verify auto config UI appears
6. Click "← Back"
7. Verify returns to partition mode selection
8. Click "Manual partitioning"
9. Verify manual config UI appears
10. Click "← Back" again
11. Verify returns to partition mode selection
12. ✅ **PASS if:** Back navigation works correctly

### Test 9: System Drive with Multi-OS
**Purpose:** Test Multi-OS on system drive (with confirmation)

1. Launch r.piflasher
2. Select Device, OS
3. Uncheck "Exclude system drives"
4. Confirm the warning
5. Select system drive (e.g., /dev/sda)
6. Type exact drive name in confirmation dialog
7. Click "CONTINUE"
8. Verify Multi-OS Setup Dialog appears
9. Configure multi-OS setup
10. ✅ **PASS if:** Flow works for system drives too

### Test 10: Storage Selection State Persistence
**Purpose:** Test that multi-OS state is preserved correctly

1. Launch r.piflasher
2. Select Device, OS, Storage
3. Multi-OS Dialog → "Yes" → Auto-partition with 3 OSes
4. Proceed to Hostname customization
5. Navigate back to Storage Selection (via sidebar)
6. Select a different storage device
7. Verify Multi-OS Dialog appears again
8. ✅ **PASS if:** Multi-OS configuration is cleared when storage changes

## UI/UX Testing

### Visual Appearance
- [ ] Dialog is properly centered
- [ ] Text is readable and not truncated
- [ ] Buttons are properly styled (ImButton, ImButtonRed)
- [ ] Partition preview is clearly formatted
- [ ] Colors match application theme
- [ ] Spacing and padding are consistent

### Keyboard Navigation
- [ ] Tab key cycles through interactive elements
- [ ] Enter/Return activates buttons
- [ ] Escape closes dialog (cancels)
- [ ] Arrow keys navigate in manual partition list

### Accessibility
- [ ] Screen reader announces dialog content
- [ ] All interactive elements are focusable
- [ ] Accessible names are meaningful
- [ ] Error messages are announced

## State Verification

After each test, verify in JavaScript console (if accessible):

```javascript
// Check WizardContainer state
console.log("Multi-OS Enabled:", wizardContainer.multiOsEnabled)
console.log("Partition Mode:", wizardContainer.multiOsPartitionMode)
console.log("OS Count:", wizardContainer.multiOsCount)
console.log("Partition Plan:", JSON.stringify(wizardContainer.partitionPlan))
```

Expected console output for Test 2:
```
r.piflasher: Partition plan calculated: [{"label":"Boot Manager","sizeGB":2,"type":"boot"},{"label":"OS 1","sizeGB":15,"type":"os"},{"label":"OS 2","sizeGB":15,"type":"os"}]
```

## Edge Cases to Test

1. **Very small drive (< 10 GB):**
   - Should prevent multi-OS or show warning
   
2. **Very large drive (> 1 TB):**
   - Should handle calculations correctly
   
3. **Drive size changes mid-workflow:**
   - Should recalculate partition sizes

4. **Rapid clicking:**
   - Should not create duplicate dialogs
   
5. **Network connectivity loss:**
   - Should not affect storage selection flow

## Known Limitations (Frontend Only)

⚠️ **Important:** The frontend implementation is complete, but the backend (C++) partition creation and boot manager installation are **NOT YET IMPLEMENTED**.

Current behavior:
- ✅ Multi-OS Dialog appears and functions correctly
- ✅ Partition plan is calculated and stored
- ✅ State is managed properly throughout wizard
- ❌ Actual partitioning does NOT happen during write
- ❌ Boot manager is NOT installed
- ❌ OS is written to entire device (existing behavior)

**To complete the feature**, the following backend work is needed:
- Implement partition table creation in `imagewriter.cpp`
- Add boot manager installation logic
- Modify write process to target specific partitions
- Update progress reporting for multi-OS steps

See `MULTI_OS_IMPLEMENTATION.md` for detailed backend implementation guide.

## Bug Reporting

If you encounter issues, report with:
- Test number and step where failure occurred
- Expected behavior
- Actual behavior
- Console logs (if available)
- Screenshots (especially for UI issues)

## Test Results Template

```
Date: ___________
Tester: ___________
Version: ___________

Test 1:  ☐ PASS  ☐ FAIL  Notes: _____________
Test 2:  ☐ PASS  ☐ FAIL  Notes: _____________
Test 3:  ☐ PASS  ☐ FAIL  Notes: _____________
Test 4:  ☐ PASS  ☐ FAIL  Notes: _____________
Test 5:  ☐ PASS  ☐ FAIL  Notes: _____________
Test 6:  ☐ PASS  ☐ FAIL  Notes: _____________
Test 7:  ☐ PASS  ☐ FAIL  Notes: _____________
Test 8:  ☐ PASS  ☐ FAIL  Notes: _____________
Test 9:  ☐ PASS  ☐ FAIL  Notes: _____________
Test 10: ☐ PASS  ☐ FAIL  Notes: _____________

Overall Status: ☐ PASS  ☐ FAIL
```
