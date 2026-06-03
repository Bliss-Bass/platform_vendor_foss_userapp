#!/system/bin/sh
#
# FOSS first-boot preinstall (vendor/foss_userapp).
# Installs *.apk_all universal F-Droid APKs from /vendor/etc/preinstall/.
#

first_run=$(getprop persist.foss_userapp.first_run)

ARCH=$(getprop ro.bionic.arch)
APK_PATH=/vendor/etc/preinstall

install_apk() {
    LOG_FILE="/data/misc/bassapks/install_apk.log"
    mkdir -p "$(dirname "$LOG_FILE")"

    echo "Installing $1" >> "$LOG_FILE"

    APK_FILENAME=""
    if [ -f "$APK_PATH/$1_$ARCH" ]; then
        APK_FILENAME="$APK_PATH/$1_$ARCH"
    elif [ -f "$APK_PATH/$1_all" ]; then
        APK_FILENAME="$APK_PATH/$1_all"
    else
        echo "Error: APK file not found for $1" >> "$LOG_FILE"
        return
    fi

    pm install -g "$APK_FILENAME" >> "$LOG_FILE" 2>&1

    PACKAGE_NAME=$(unzip -p "$APK_FILENAME" AndroidManifest.xml 2>/dev/null \
        | grep -oE 'package=\"[^\"]+' | cut -d '"' -f 2)
    echo "Package name for $1: $PACKAGE_NAME" >> "$LOG_FILE"
    if [ -z "$PACKAGE_NAME" ]; then
        echo "Error: Unable to retrieve package name for $1" >> "$LOG_FILE"
        return
    fi

    PRIMARY_ABI=$(dumpsys package "$PACKAGE_NAME" 2>/dev/null | grep -m1 "primaryCpuAbi=" \
        | cut -d= -f2 | tr -d ' ')
    echo "Installed $PACKAGE_NAME primaryCpuAbi=${PRIMARY_ABI:-unknown} (device ARCH=$ARCH)" >> "$LOG_FILE"

    PERMISSIONS=$(dumpsys package "$PACKAGE_NAME" | grep "permissions:")
    echo "Permissions used by $1:" >> "$LOG_FILE"
    echo "$PERMISSIONS" >> "$LOG_FILE"

    for PERMISSION in $PERMISSIONS; do
        GRANTED_PERMISSIONS=$(echo "$PERMISSION" | cut -d ':' -f 2 | tr -d ' ')
        if ! pm permissions "$PACKAGE_NAME" | grep -q "$GRANTED_PERMISSIONS"; then
            echo "Granting permission $PERMISSION" >> "$LOG_FILE"
            if pm grant "$PACKAGE_NAME" "$PERMISSION" >> "$LOG_FILE" 2>&1; then
                echo "Permission granted using pm grant" >> "$LOG_FILE"
            else
                echo "Permission grant failed, falling back to appops" >> "$LOG_FILE"
                appops set "$PACKAGE_NAME" "$PERMISSION" allow >> "$LOG_FILE" 2>&1
            fi
        fi
    done
}

set_custom_package_perms()
{
    current_user="0"

    is_microg=$(dumpsys package com.google.android.gms | grep -m 1 -c org.microg.gms)
    if [ "$is_microg" -eq 1 ]; then
        exists_gms=$(pm list packages com.google.android.gms | grep -c com.google.android.gms)
        if [ "$exists_gms" -eq 1 ]; then
            pm grant com.google.android.gms android.permission.ACCESS_FINE_LOCATION
            pm grant com.google.android.gms android.permission.READ_EXTERNAL_STORAGE
            pm grant com.google.android.gms android.permission.ACCESS_BACKGROUND_LOCATION
            pm grant com.google.android.gms android.permission.ACCESS_COARSE_UPDATES
            pm grant --user "$current_user" com.google.android.gms android.permission.FAKE_PACKAGE_SIGNATURE
            appops set com.google.android.gms android.permission.FAKE_PACKAGE_SIGNATURE
            pm grant --user "$current_user" com.google.android.gms android.permission.MICROG_SPOOF_SIGNATURE
            appops set com.google.android.gms android.permission.MICROG_SPOOF_SIGNATURE
            pm grant --user "$current_user" com.google.android.gms android.permission.WRITE_SECURE_SETTINGS
            appops set com.google.android.gms android.permission.WRITE_SECURE_SETTINGS
            pm grant com.google.android.gms android.permission.SYSTEM_ALERT_WINDOW
            pm grant --user "$current_user" com.google.android.gms android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS
            appops set com.google.android.gms android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS
        fi
        exists_vending=$(pm list packages com.google.android.vending | grep -c com.google.android.vending)
        if [ "$exists_vending" -eq 1 ]; then
            pm grant --user "$current_user" com.google.android.vending android.permission.FAKE_PACKAGE_SIGNATURE
            appops set com.google.android.vending android.permission.FAKE_PACKAGE_SIGNATURE
        fi
    fi
}

POST_INST=/data/vendor/post_inst_complete
USER_APPS=/system/etc/user_app/*
BUILD_DATETIME=$(getprop ro.build.date.utc)
POST_INST_NUM=$(cat "$POST_INST" 2>/dev/null)

if [ ! "$BUILD_DATETIME" = "$POST_INST_NUM" ]; then
    set_custom_package_perms
    install_apk termux.apk
    install_apk davdroid.apk
    install_apk email.apk
    install_apk espeak.apk
    install_apk ffupdater.apk
    install_apk gsmlocation.apk
    install_apk materialfiles.apk
    install_apk talkback.apk
    install_apk neostore.apk
    install_apk aurorastore.apk
    install_apk droidify.apk
    install_apk obtainium.apk
    install_apk internet_security.apk
    install_apk monterey_standby.apk

    for apk in $USER_APPS
    do
        pm install "$apk"
    done
    rm -f "$POST_INST"
    touch "$POST_INST"
    echo "$BUILD_DATETIME" > "$POST_INST"
fi
