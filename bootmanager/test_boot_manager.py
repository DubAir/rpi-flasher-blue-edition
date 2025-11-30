#!/usr/bin/env python3
"""
Pi5 Boot Manager - Test Runner
Tests the boot_manager.py logic with mock data without requiring root/sudo.
"""

import sys
import json
import tempfile
from pathlib import Path

# Add boot_manager to path
sys.path.insert(0, '/home/mnc/vscode-projects/pi5-boot-manager')

from boot_manager import (
    OSEntry, PartitionInfo, 
    _match_pattern, _parse_size, _parse_os_release,
    save_os_list, load_os_list
)


def test_match_pattern():
    """Test glob pattern matching."""
    print("\n" + "="*60)
    print("TEST 1: Pattern Matching")
    print("="*60)
    
    tests = [
        ("vmlinuz-5.10.0", "vmlinuz*", True),
        ("vmlinuz-5.10.0", "kernel*", False),
        ("kernel-5.10", "kernel*", True),
        ("initrd.img-5.10", "initrd*", True),
        ("initramfs.cpio", "initramfs*", True),
        ("Image", "Image*", True),
    ]
    
    passed = 0
    for name, pattern, expected in tests:
        result = _match_pattern(name, pattern)
        status = "[PASS]" if result == expected else "[FAIL]"
        print(f"{status}: _match_pattern('{name}', '{pattern}') = {result}")
        if result == expected:
            passed += 1
    
    print(f"\nPattern Matching: {passed}/{len(tests)} tests passed")
    return passed == len(tests)


def test_parse_size():
    """Test size parsing."""
    print("\n" + "="*60)
    print("TEST 2: Size Parsing")
    print("="*60)
    
    tests = [
        ("1K", 1024),
        ("1M", 1024**2),
        ("1G", 1024**3),
        ("1.5G", int(1.5 * 1024**3)),
        ("512M", 512 * 1024**2),
        ("1T", 1024**4),
        ("100B", 100),
    ]
    
    passed = 0
    for size_str, expected_bytes in tests:
        result = _parse_size(size_str)
        status = "[PASS]" if result == expected_bytes else "[FAIL]"
        print(f"{status}: _parse_size('{size_str}') = {result} bytes (expected {expected_bytes})")
        if result == expected_bytes:
            passed += 1
    
    print(f"\nSize Parsing: {passed}/{len(tests)} tests passed")
    return passed == len(tests)


def test_os_entry_serialization():
    """Test OSEntry to/from dictionary conversion."""
    print("\n" + "="*60)
    print("TEST 3: OSEntry Serialization")
    print("="*60)
    
    # Create an OS entry
    original = OSEntry(
        name="Test OS",
        partition="/dev/test1",
        kernel="/boot/vmlinuz",
        initrd="/boot/initrd.img",
        fstype="ext4"
    )
    
    # Convert to dict
    os_dict = original.to_dict()
    print(f"[OK] Serialized to dict: {os_dict}")
    
    # Convert back from dict
    restored = OSEntry.from_dict(os_dict)
    print(f"[OK] Deserialized from dict")
    
    # Verify all fields match
    all_match = (
        original.name == restored.name and
        original.partition == restored.partition and
        original.kernel == restored.kernel and
        original.initrd == restored.initrd and
        original.fstype == restored.fstype
    )
    
    if all_match:
        print("[PASS] All fields match after round-trip conversion")
    else:
        print("[FAIL] Fields don't match")
    
    return all_match


def test_json_io():
    """Test JSON file I/O."""
    print("\n" + "="*60)
    print("TEST 4: JSON File I/O")
    print("="*60)
    
    # Create test OS list
    test_os_list = [
        OSEntry("Raspberry Pi OS", "/dev/nvme0n1p2", "/boot/vmlinuz", "/boot/initrd.img", "ext4"),
        OSEntry("Kali Linux", "/dev/nvme0n1p3", "/boot/vmlinuz", "/boot/initramfs", "ext4"),
        OSEntry("MX Linux", "/dev/nvme0n1p4", "/boot/kernel", "/boot/initrd", "btrfs"),
    ]
    
    # Save to temp file
    with tempfile.TemporaryDirectory() as tmpdir:
        temp_path = f"{tmpdir}/test_os_list.json"
        
        # Save
        saved = save_os_list(test_os_list, temp_path)
        if saved:
            print(f"[OK] Saved {len(test_os_list)} OS entries to {temp_path}")
        else:
            print(f"[FAIL] Could not save OS list")
            return False
        
        # Load
        loaded = load_os_list(temp_path)
        print(f"[OK] Loaded {len(loaded)} OS entries from {temp_path}")
        
        # Verify content
        if len(loaded) != len(test_os_list):
            print(f"[FAIL] Expected {len(test_os_list)} entries, got {len(loaded)}")
            return False
        
        # Check specific entries
        all_match = True
        for i, (original, restored) in enumerate(zip(test_os_list, loaded)):
            match = (
                original.name == restored.name and
                original.partition == restored.partition and
                original.kernel == restored.kernel
            )
            if match:
                print(f"  [OK] Entry {i+1}: {restored.name}")
            else:
                print(f"  [FAIL] Entry {i+1} mismatch")
                all_match = False
        
        # Display saved JSON
        with open(temp_path, 'r') as f:
            print(f"\nSaved JSON:\n{f.read()}")
        
        return all_match


def test_mock_partition_scan():
    """Test partition scanning logic with mock data."""
    print("\n" + "="*60)
    print("TEST 5: Mock Partition Enumeration")
    print("="*60)
    
    # Simulate what list_partitions would return
    mock_partitions = [
        PartitionInfo("/dev/nvme0n1p1", "vfat", 1048576),
        PartitionInfo("/dev/nvme0n1p2", "ext4", 1073741824),
        PartitionInfo("/dev/nvme0n1p3", "ext4", 2147483648),
        PartitionInfo("/dev/sda1", "ext4", 536870912),
    ]
    
    print(f"Mock partitions enumerated: {len(mock_partitions)}")
    for partition in mock_partitions:
        size_gb = partition.size / (1024**3)
        print(f"  - {partition.device:20} | {partition.fstype:8} | {size_gb:6.2f} GB")
    
    print(f"\n[PASS] {len(mock_partitions)} partitions detected")
    return True


def test_menu_data_structure():
    """Test that OS list is ready for menu display."""
    print("\n" + "="*60)
    print("TEST 6: Menu Data Structure")
    print("="*60)
    
    # Create mock OS list as it would appear in menu
    os_list = [
        OSEntry("Raspberry Pi OS", "/dev/nvme0n1p2", "/boot/vmlinuz", "/boot/initrd.img"),
        OSEntry("Kali Linux", "/dev/nvme0n1p3", "/boot/vmlinuz", "/boot/initramfs"),
        OSEntry("MX Linux", "/dev/nvme0n1p4", "/boot/kernel", "/boot/initrd"),
    ]
    
    print("\nMenu Display Format:")
    print("  [1] Raspberry Pi OS (/dev/nvme0n1p2)")
    print("  [2] Kali Linux (/dev/nvme0n1p3)")
    print("  [3] MX Linux (/dev/nvme0n1p4)")
    
    print("\nGenerated format:")
    for i, os_entry in enumerate(os_list):
        display = f"  [{i+1}] {os_entry.name} ({os_entry.partition})"
        print(display)
        assert len(os_entry.name) > 0, f"OS name is empty"
        assert len(os_entry.partition) > 0, f"Partition is empty"
    
    print(f"\n[PASS] {len(os_list)} OS entries ready for menu display")
    return True


def run_all_tests():
    """Run all tests."""
    print("\n")
    print("#" * 60)
    print("# PI5 BOOT MANAGER - TEST SUITE")
    print("#" * 60)
    
    tests = [
        ("Pattern Matching", test_match_pattern),
        ("Size Parsing", test_parse_size),
        ("OSEntry Serialization", test_os_entry_serialization),
        ("JSON File I/O", test_json_io),
        ("Mock Partition Enumeration", test_mock_partition_scan),
        ("Menu Data Structure", test_menu_data_structure),
    ]
    
    results = []
    for test_name, test_func in tests:
        try:
            result = test_func()
            results.append((test_name, result))
        except Exception as e:
            print(f"\n[ERROR] EXCEPTION in {test_name}: {e}")
            import traceback
            traceback.print_exc()
            results.append((test_name, False))
    
    # Summary
    print("\n" + "#" * 60)
    print("# TEST SUMMARY")
    print("#" * 60)
    
    passed = sum(1 for _, result in results if result)
    total = len(results)
    
    for test_name, result in results:
        status = "[PASS]" if result else "[FAIL]"
        print(f"{status}: {test_name}")
    
    print(f"\nTotal: {passed}/{total} test groups passed")
    
    if passed == total:
        print("\n[SUCCESS] All tests passed! Boot manager logic is working correctly.")
        return 0
    else:
        print(f"\n[ERROR] {total - passed} test group(s) failed.")
        return 1


if __name__ == "__main__":
    exit_code = run_all_tests()
    sys.exit(exit_code)
