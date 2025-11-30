cmake_minimum_required(VERSION 3.22)
project(pi5-boot-manager CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_AUTOUIC ON)

# Find Qt6 components
find_package(Qt6 COMPONENTS
    Core
    Gui
    Widgets
    Json
    REQUIRED
)

# Find additional libraries
find_package(PkgConfig QUIET)
if(PKG_CONFIG_FOUND)
    pkg_check_modules(PARTED QUIET parted)
endif()

# Include directories
include_directories(${CMAKE_CURRENT_SOURCE_DIR}/include)

# Source files
set(SOURCES
    src/main.cpp
    src/partition_scanner.cpp
    src/bootmanagerwindow.cpp
    src/utils/json.cpp
)

set(HEADERS
    include/partition_scanner.h
    include/bootmanagerwindow.h
    include/osinfo.h
    include/utils/json.h
)

# Create executable
add_executable(pi5-boot-manager ${SOURCES} ${HEADERS})

# Link Qt6 libraries
target_link_libraries(pi5-boot-manager
    Qt6::Core
    Qt6::Gui
    Qt6::Widgets
    Qt6::Json
)

# Installation
install(TARGETS pi5-boot-manager DESTINATION bin)
install(FILES config/default_config.json DESTINATION /etc/pi5-boot-manager)
