# SPDX-License-Identifier: GPL-3.0-or-later
# Plasmatile: C++ part of the Disk Quota applet (from KDE kdeplasma-addons v6.7.4), as its own QML module.
cmake_minimum_required(VERSION 3.20)
project(plasmatile_diskquota LANGUAGES CXX)
find_package(ECM REQUIRED NO_MODULE)
list(APPEND CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
find_package(Qt6 REQUIRED COMPONENTS Quick)
find_package(KF6 REQUIRED COMPONENTS CoreAddons I18n)
set(CMAKE_AUTOMOC ON)
qt_policy(SET QTP0001 NEW)
qt_add_qml_module(plasmatile_diskquota
    URI io.github.spider.plasmatile.diskquota
    VERSION 1.0
    SOURCES DiskQuota.cpp DiskQuota.h QuotaItem.cpp QuotaItem.h QuotaListModel.cpp QuotaListModel.h
    OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/out/diskquota
    NO_PLUGIN_OPTIONAL)
target_compile_definitions(plasmatile_diskquota PRIVATE TRANSLATION_DOMAIN="plasma_applet_org.kde.plasma.diskquota")
target_link_libraries(plasmatile_diskquota PRIVATE Qt6::Quick KF6::CoreAddons KF6::I18n)
# The plugin loads its helper library from the same folder
set_target_properties(plasmatile_diskquota PROPERTIES LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/out/diskquota)
set_target_properties(plasmatile_diskquotaplugin PROPERTIES BUILD_RPATH "$ORIGIN" INSTALL_RPATH "$ORIGIN")
