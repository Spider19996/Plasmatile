# SPDX-License-Identifier: GPL-3.0-or-later
# Plasmatile: C++ part of the notifications applet (from KDE plasma-workspace v6.7.4)
cmake_minimum_required(VERSION 3.20)
project(plasmatile_notifications LANGUAGES C CXX)
find_package(ECM REQUIRED NO_MODULE)
list(APPEND CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
include(ECMQtDeclareLoggingCategory)
find_package(Qt6 REQUIRED COMPONENTS Quick Gui WaylandClient)
find_package(Plasma REQUIRED)
find_package(PlasmaQuick REQUIRED)
find_package(KF6 REQUIRED COMPONENTS WindowSystem)
find_package(PkgConfig REQUIRED)
pkg_check_modules(WaylandClient REQUIRED IMPORTED_TARGET wayland-client)
find_package(KF6 REQUIRED COMPONENTS Config I18n GlobalAccel CoreAddons KIO Notifications Service JobWidgets)
find_package(LibNotificationManager REQUIRED)
set(CMAKE_AUTOMOC ON)
qt_policy(SET QTP0001 NEW)
qt_add_qml_module(plasmatile_notifications
    URI io.github.spider.plasmatile.notifications
    VERSION 1.0
    SOURCES draghelper.cpp draghelper.h fileinfo.cpp fileinfo.h filemenu.cpp filemenu.h thumbnailer.cpp thumbnailer.h jobaggregator.cpp jobaggregator.h notificationwindow.cpp notificationwindow.h placewindow.h inputdisabler.h globalshortcuts.cpp globalshortcuts.h
    OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/out/notifications
    NO_PLUGIN_OPTIONAL)
target_include_directories(plasmatile_notifications PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_CURRENT_BINARY_DIR})
target_compile_definitions(plasmatile_notifications PRIVATE TRANSLATION_DOMAIN="plasma_applet_org.kde.plasma.notifications")
ecm_qt_declare_logging_category(plasmatile_notifications HEADER notifications_debug.h IDENTIFIER PLASMA_APPLET_NOTIFICATIONS_DEBUG
    CATEGORY_NAME org.kde.plasma.notifications DESCRIPTION "plasma applet notification")
qt_generate_wayland_protocol_client_sources(plasmatile_notifications FILES ${CMAKE_CURRENT_SOURCE_DIR}/protocols/plasma-shell.xml ${CMAKE_CURRENT_SOURCE_DIR}/protocols/wayland.xml PRIVATE_CODE)
target_link_libraries(plasmatile_notifications PRIVATE Plasma::Plasma Plasma::PlasmaQuick KF6::WindowSystem KF6::GlobalAccel PkgConfig::WaylandClient Qt6::WaylandClient Qt6::Quick Qt6::Gui KF6::ConfigGui KF6::I18n KF6::CoreAddons KF6::KIOGui KF6::KIOWidgets KF6::Notifications KF6::JobWidgets PW::LibNotificationManager)
set_target_properties(plasmatile_notifications PROPERTIES LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/out/notifications)
set_target_properties(plasmatile_notificationsplugin PROPERTIES BUILD_RPATH "$ORIGIN" INSTALL_RPATH "$ORIGIN")
