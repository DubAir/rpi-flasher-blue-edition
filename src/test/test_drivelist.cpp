/*
 * Simple test to validate that Drivelist::ListStorageDevices() returns devices
 * and (non-destructively) that some devices may have partitions/mountpoints.
 */

#include <catch2/catch_test_macros.hpp>
#include "../dependencies/drivelist/src/drivelist.hpp"
#include <QCoreApplication>
#include <iostream>

TEST_CASE("Drivelist returns at least one device", "[drivelist]") {
    int argc = 0;
    char **argv = nullptr;
    QCoreApplication app(argc, argv);

    auto devices = Drivelist::ListStorageDevices();
    REQUIRE(devices.size() > 0);

    bool any_with_partitions_or_mounts = false;
    for (const auto &d : devices) {
        if (!d.childDevices.empty() || !d.mountpoints.empty()) {
            any_with_partitions_or_mounts = true;
            break;
        }
    }

    // Emit informative message but do not fail the test if none found; some
    // minimal test environments may have only raw devices.
    INFO("Any device with partitions/mountpoints: " << (any_with_partitions_or_mounts ? "yes" : "no"));
}
