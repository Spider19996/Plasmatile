# SPDX-License-Identifier: GPL-3.0-or-later
# Plasmatile: C++ part of the Disks & Devices applet (from KDE plasma-workspace v6.7.4), as its own QML module.
cmake_minimum_required(VERSION 3.20)
project(plasmatile_devicenotifier LANGUAGES CXX)
find_package(ECM REQUIRED NO_MODULE)
list(APPEND CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
include(ECMQtDeclareLoggingCategory)
find_package(Qt6 REQUIRED COMPONENTS Quick DBus Qml)
find_package(KF6 REQUIRED COMPONENTS Solid I18n CoreAddons Service KIO JobWidgets Notifications)
find_package(KSysGuard REQUIRED)
set(CMAKE_AUTOMOC ON)
qt_policy(SET QTP0001 NEW)
file(GLOB_RECURSE SRCS CONFIGURE_DEPENDS *.cpp *.h)
list(FILTER SRCS EXCLUDE REGEX "/CMakeFiles/")
qt_add_qml_module(plasmatile_devicenotifier
    URI io.github.spider.plasmatile.devicenotifier
    VERSION 1.0
    SOURCES ${SRCS}
    OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/out/devicenotifier
    NO_PLUGIN_OPTIONAL)
target_include_directories(plasmatile_devicenotifier PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_CURRENT_BINARY_DIR})
target_compile_definitions(plasmatile_devicenotifier PRIVATE TRANSLATION_DOMAIN="plasma_applet_org.kde.plasma.devicenotifier")
ecm_qt_declare_logging_category(plasmatile_devicenotifier
    HEADER "devicenotifier_debug.h" IDENTIFIER "APPLETS::DEVICENOTIFIER"
    CATEGORY_NAME org.kde.applets.devicenotifier DEFAULT_SEVERITY Warning)
target_link_libraries(plasmatile_devicenotifier PRIVATE Qt6::Quick Qt6::DBus Qt6::Qml KF6::Solid KF6::I18n KF6::CoreAddons
    KF6::Service KF6::KIOCore KF6::KIOGui KF6::JobWidgets KF6::Notifications KSysGuard::ProcessCore)
# The plugin loads its helper library from the same folder
set_target_properties(plasmatile_devicenotifier PROPERTIES LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/out/devicenotifier)
set_target_properties(plasmatile_devicenotifierplugin PROPERTIES BUILD_RPATH "$ORIGIN" INSTALL_RPATH "$ORIGIN")
