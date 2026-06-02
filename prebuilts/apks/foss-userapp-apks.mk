# FOSS user-app preinstall (vendor/foss_userapp/prebuilts/apks/)
#
# Enabled when:
#   USE_FOSS_USERAPPS=true   — ax86-lite / Waydroid builds (--foss-userapps)
#   BLISS_BUILD_VARIANT=foss — legacy Bliss-Bass FOSS builds
#
# APKs should be F-Droid universal builds. Refresh on the build host with
# vendor/ax86-lite/tools/foss_userapp/download-fdroid-apks.sh (see ax86-lite docs).

LOCAL_PATH := $(call my-dir)

FOSS_USERAPP_PREINSTALL := false
ifeq ($(USE_FOSS_USERAPPS),true)
FOSS_USERAPP_PREINSTALL := true
endif
ifeq ($(BLISS_BUILD_VARIANT),foss)
FOSS_USERAPP_PREINSTALL := true
endif

ifeq ($(FOSS_USERAPP_PREINSTALL),true)

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/preinstall.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/foss-preinstall.rc \
    $(LOCAL_PATH)/preinstall.sh:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/foss-preinstall.sh

ifneq ($(BLISS_SUPER_VANILLA),true)
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/termux.apk:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/termux.apk_all
endif

ifeq ($(USE_AURORA_STORE),true)
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/aurorastore.apk:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/aurorastore.apk_all
endif

ifeq ($(USE_DROIDIFY_APP),true)
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/droidify.apk:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/droidify.apk_all
else
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/neostore.apk:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/neostore.apk_all
endif

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/obtainium.apk:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/obtainium.apk_all

endif # FOSS_USERAPP_PREINSTALL
