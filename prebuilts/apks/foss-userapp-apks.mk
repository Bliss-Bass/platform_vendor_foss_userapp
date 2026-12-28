# FOSS user-app preinstall (vendor/foss_userapp/prebuilts/apks/)
#
# Source prebuilts use Glodroid-style names (*.apk_all) so Soong fsgen does not
# treat PRODUCT_COPY_FILES entries as android_app_import APK modules (A16+).
#
# Enabled when USE_FOSS_USERAPPS=true, USE_MINIMAL_FOSS_USERAPPS=true,
# or BLISS_BUILD_VARIANT=foss.
# USE_MINIMAL_FOSS_USERAPPS ships only FFUpdater, Obtainium, and Neo Store
# (or Droidify when USE_DROIDIFY_APP=true).

FOSS_USERAPP_PREBUILT_DIR := vendor/foss_userapp/prebuilts/apks

FOSS_USERAPP_PREINSTALL := false
ifeq ($(USE_FOSS_USERAPPS),true)
FOSS_USERAPP_PREINSTALL := true
endif
ifeq ($(USE_MINIMAL_FOSS_USERAPPS),true)
FOSS_USERAPP_PREINSTALL := true
endif
ifeq ($(BLISS_BUILD_VARIANT),foss)
FOSS_USERAPP_PREINSTALL := true
endif

ifeq ($(FOSS_USERAPP_PREINSTALL),true)

PRODUCT_COPY_FILES += \
    $(FOSS_USERAPP_PREBUILT_DIR)/preinstall.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/foss-preinstall.rc \
    $(FOSS_USERAPP_PREBUILT_DIR)/preinstall.sh:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/foss-preinstall.sh

ifeq ($(USE_MINIMAL_FOSS_USERAPPS),true)
PRODUCT_COPY_FILES += \
    $(FOSS_USERAPP_PREBUILT_DIR)/ffupdater.apk_all:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/ffupdater.apk_all \
    $(FOSS_USERAPP_PREBUILT_DIR)/obtainium.apk_all:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/obtainium.apk_all
else
PRODUCT_COPY_FILES += \
    $(FOSS_USERAPP_PREBUILT_DIR)/termux.apk_all:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/termux.apk_all \
    $(FOSS_USERAPP_PREBUILT_DIR)/ffupdater.apk_all:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/ffupdater.apk_all

ifneq ($(BLISS_SUPER_VANILLA),true)
PRODUCT_COPY_FILES += \
    $(FOSS_USERAPP_PREBUILT_DIR)/davdroid.apk_all:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/davdroid.apk_all \
    $(FOSS_USERAPP_PREBUILT_DIR)/email.apk_all:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/email.apk_all \
    $(FOSS_USERAPP_PREBUILT_DIR)/espeak.apk_all:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/espeak.apk_all \
    $(FOSS_USERAPP_PREBUILT_DIR)/gsmlocation.apk_all:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/gsmlocation.apk_all \
    $(FOSS_USERAPP_PREBUILT_DIR)/materialfiles.apk_all:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/materialfiles.apk_all \
    $(FOSS_USERAPP_PREBUILT_DIR)/talkback.apk_all:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/talkback.apk_all \
    $(FOSS_USERAPP_PREBUILT_DIR)/opencamera.apk_all:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/opencamera.apk_all \
    $(FOSS_USERAPP_PREBUILT_DIR)/xtmapper.apk_all:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/xtmapper.apk_all \
    $(FOSS_USERAPP_PREBUILT_DIR)/obtainium.apk_all:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/obtainium.apk_all

endif # BLISS_SUPER_VANILLA
endif # USE_MINIMAL_FOSS_USERAPPS

ifeq ($(USE_AURORA_STORE),true)
PRODUCT_COPY_FILES += \
    $(FOSS_USERAPP_PREBUILT_DIR)/aurorastore.apk_all:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/aurorastore.apk_all
endif

ifeq ($(USE_DROIDIFY_APP),true)
PRODUCT_COPY_FILES += \
    $(FOSS_USERAPP_PREBUILT_DIR)/droidify.apk_all:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/droidify.apk_all
else
PRODUCT_COPY_FILES += \
    $(FOSS_USERAPP_PREBUILT_DIR)/neostore.apk_all:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/neostore.apk_all
endif

ifneq ($(wildcard $(FOSS_USERAPP_PREBUILT_DIR)/internet_security.apk_all),)
PRODUCT_COPY_FILES += \
    $(FOSS_USERAPP_PREBUILT_DIR)/internet_security.apk_all:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/internet_security.apk_all
endif

ifneq ($(wildcard $(FOSS_USERAPP_PREBUILT_DIR)/monterey_standby.apk_all),)
PRODUCT_COPY_FILES += \
    $(FOSS_USERAPP_PREBUILT_DIR)/monterey_standby.apk_all:$(TARGET_COPY_OUT_VENDOR)/etc/preinstall/monterey_standby.apk_all
endif

endif # FOSS_USERAPP_PREINSTALL
