/*
 * Copyright 2017 balena.io
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *    http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#include <nan.h>
#include "../drivelist.hpp"
#include <dirent.h>
#include <sys/types.h>
#include <sys/stat.h>
#include <unistd.h>
#include <fstream>
#include <sstream>
#include <string>
#include <map>
#include <cctype>

namespace Drivelist {

  // TODO(jhermsmeier): Implement
  static std::string readFile(const std::string &path)
  {
    std::ifstream f(path);
    if (!f)
      return std::string();
    std::ostringstream ss;
    ss << f.rdbuf();
    std::string s = ss.str();
    // trim
    while (!s.empty() && (s.back() == '\n' || s.back() == '\r')) s.pop_back();
    return s;
  }

  std::vector<DeviceDescriptor> ListStorageDevices() {
    std::vector<DeviceDescriptor> drivelist;

    const char *sys_block = "/sys/block";
    DIR *d = opendir(sys_block);
    if (!d)
      return drivelist;

    struct dirent *entry;

    // First pass: enumerate top-level block devices
    std::map<std::string, size_t> indexByName;

    while ((entry = readdir(d)) != nullptr) {
      std::string name(entry->d_name);

      // skip . and ..
      if (name == "." || name == "..")
        continue;

      // Create a DeviceDescriptor for each block device
      DeviceDescriptor dev;
      dev.enumerator = "linux";
      dev.device = std::string("/dev/") + name;
      dev.raw = dev.device;
      dev.busType = "";
      dev.busVersion = "";
      dev.busVersionNull = true;
      dev.devicePath = "";
      dev.devicePathNull = true;
      dev.description = name;
      dev.error = "";
      dev.parentDevice = "";

      // block size
      std::string lbspath = std::string("/sys/block/") + name + "/queue/logical_block_size";
      std::string hwpath = std::string("/sys/block/") + name + "/queue/hw_sector_size";
      std::string bspath = readFile(lbspath);
      if (bspath.empty()) bspath = readFile(hwpath);
      if (!bspath.empty()) dev.blockSize = static_cast<uint32_t>(std::stoul(bspath));
      dev.logicalBlockSize = dev.blockSize;

      // size (in bytes) = /sys/block/<name>/size * logical_block_size
      std::string sizepath = std::string("/sys/block/") + name + "/size";
      std::string sizestr = readFile(sizepath);
      if (!sizestr.empty()) {
        try {
          uint64_t sectors = std::stoull(sizestr);
          dev.size = sectors * static_cast<uint64_t>(dev.logicalBlockSize ? dev.logicalBlockSize : 512);
        } catch (...) {
          dev.size = 0;
        }
      }

      // removable
      std::string rempath = std::string("/sys/block/") + name + "/removable";
      std::string rem = readFile(rempath);
      dev.isRemovable = (rem == "1");

      // read-only
      std::string ropath = std::string("/sys/block/") + name + "/ro";
      std::string ro = readFile(ropath);
      dev.isReadOnly = (ro == "1");

      // simple heuristics for types
      dev.isCard = (name.rfind("mmcblk", 0) == 0);
      dev.isUSB = false;
      dev.isSCSI = false;
      dev.isUAS = false;
      dev.isUASNull = true;
      dev.isSystem = false;
      dev.isVirtual = false;

      // Try to detect usb/scsi by checking the device syspath
      std::string devlink = std::string("/sys/block/") + name + "/device";
      char buf[4096];
      ssize_t len = readlink(devlink.c_str(), buf, sizeof(buf)-1);
      if (len > 0) {
        buf[len] = '\0';
        std::string link(buf);
        if (link.find("usb") != std::string::npos) dev.isUSB = true;
        if (link.find("scsi") != std::string::npos) dev.isSCSI = true;
        if (link.find("virtual") != std::string::npos) dev.isVirtual = true;
      }

      indexByName[name] = drivelist.size();
      drivelist.push_back(dev);
    }

    closedir(d);

    // Second pass: detect partition children for each device by listing /sys/block/<dev>
    for (const auto &pair : indexByName) {
      const std::string &name = pair.first;
      size_t idx = pair.second;
      std::string path = std::string("/sys/block/") + name;
      DIR *dd = opendir(path.c_str());
      if (!dd) continue;
      struct dirent *e;
      while ((e = readdir(dd)) != nullptr) {
        std::string child(e->d_name);
        if (child == "." || child == ".." || child == "device" || child == "holders" || child == "slaves")
          continue;

        // Partition names usually start with parent name (e.g. sda1, mmcblk0p1, nvme0n1p1)
        if (child.size() > name.size() && child.rfind(name, 0) == 0) {
          // check /dev/<child> exists
          std::string devnode = std::string("/dev/") + child;
          struct stat st;
          if (stat(devnode.c_str(), &st) == 0) {
            drivelist[idx].childDevices.push_back(devnode);
          }
        }
      }
      closedir(dd);
    }

    // Third pass: add mountpoints from /proc/mounts to parent devices
    std::ifstream mounts("/proc/mounts");
    if (mounts) {
      std::string line;
      while (std::getline(mounts, line)) {
        if (line.empty()) continue;
        std::istringstream iss(line);
        std::string devnode, mpoint, fstype, opts;
        if (!(iss >> devnode >> mpoint >> fstype >> opts)) continue;
        if (devnode.rfind("/dev/", 0) != 0) continue;

        // find parent device for this devnode
        // prefer exact match to top-level device device string
        bool added = false;
        for (auto &dref : drivelist) {
          const std::string &parent = dref.device;
          if (devnode == parent) {
            dref.mountpoints.push_back(mpoint);
            added = true;
            break;
          }
        }
        if (added) continue;

        // otherwise match partitions: find top-level whose name is prefix of devnode
        // Example: /dev/sda1 -> /dev/sda, /dev/mmcblk0p1 -> /dev/mmcblk0
        for (auto &dref : drivelist) {
          std::string parent = dref.device; // /dev/sda
          if (devnode.size() > parent.size() && devnode.rfind(parent, 0) == 0) {
            // ensure next char is digit or 'p'
            char next = devnode[parent.size()];
            if (isdigit(next) || next == 'p') {
              dref.mountpoints.push_back(mpoint);
              dref.mountpointLabels.push_back("");
              added = true;
              break;
            }
          }
        }
      }
    }

    return drivelist;
  }

}  // namespace Drivelist
