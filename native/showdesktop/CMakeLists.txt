# SPDX-License-Identifier: GPL-3.0-or-later
# Plasmatile: C++ part of "Peek at Desktop" (from KDE plasma-desktop v6.7.4), as its own QML module.
cmake_minimum_required(VERSION 3.20)
project(plasmatile_showdesktop LANGUAGES CXX)
find_package(ECM REQUIRED NO_MODULE)
list(APPEND CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
find_package(Qt6 REQUIRED COMPONENTS Quick DBus)
find_package(KF6 REQUIRED COMPONENTS WindowSystem)
set(CMAKE_AUTOMOC ON)
qt_policy(SET QTP0001 NEW)
qt_add_dbus_interface(dbus_SRCS org.kde.KWin.xml kwin_interface)
qt_add_qml_module(plasmatile_showdesktop
    URI io.github.spider.plasmatile.showdesktop
    VERSION 1.0
    SOURCES showdesktop.cpp showdesktop.h ${dbus_SRCS}
    OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/out/showdesktop
    NO_PLUGIN_OPTIONAL)
target_include_directories(plasmatile_showdesktop PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_CURRENT_BINARY_DIR})
target_link_libraries(plasmatile_showdesktop PRIVATE Qt6::Quick Qt6::DBus KF6::WindowSystem)
set_target_properties(plasmatile_showdesktop PROPERTIES LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/out/showdesktop)
set_target_properties(plasmatile_showdesktopplugin PROPERTIES BUILD_RPATH "$ORIGIN" INSTALL_RPATH "$ORIGIN")
