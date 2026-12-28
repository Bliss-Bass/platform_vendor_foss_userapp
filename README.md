# Applications

FOSS applications installed on first boot. Adapted from [Glodroid](https://github.com/GloDroid/glodroid_external_apks).

APK prebuilts are **not** committed. Download universal builds from F-Droid (and optional alternate repos such as IzzyOnDroid) with the scripts in `tools/`:

```bash
# From this repo checkout:
USE_FOSS_USERAPPS=true ./tools/sync-prebuilts.sh

# Force refresh all APKs:
FOSS_USERAPP_FETCH=true ./tools/sync-prebuilts.sh

# Self-test (downloads Termux ~114 MB):
./tools/test-prebuilts.sh
```

## AOSP setup

Clone into the vendor tree (or symlink your dev checkout):

```bash
git clone git@github.com:Bliss-Bass/platform_vendor_foss_userapp.git vendor/foss_userapp
# or: ln -s ~/projects/platform_vendor_foss_userapp vendor/foss_userapp
```

Inherit from your product makefile:

```makefile
ifeq ($(USE_FOSS_USERAPPS),true)
$(call inherit-product-if-exists, vendor/foss_userapp/prebuilts/apks/foss-userapp-apks.mk)
endif
```

ax86-lite builds: `./tools/build.sh --extras --foss-userapps` (calls `vendor/foss_userapp/tools/sync-prebuilts.sh`).

Legacy Bliss-Bass FOSS builds also enable preinstall when `BLISS_BUILD_VARIANT=foss`.

## Build flags

| Flag | Effect |
|------|--------|
| `USE_FOSS_USERAPPS=true` | ax86-lite `--foss-userapps` |
| `USE_MINIMAL_FOSS_USERAPPS=true` | ax86-lite `--min-foss-userapps`: FFUpdater, Obtainium, and Neo Store (or Droidify) |
| `BLISS_BUILD_VARIANT=foss` | Legacy Bliss FOSS builds |
| `BLISS_SUPER_VANILLA=true` | Skip extended app set (Obtainium, store, utilities, etc.); Termux + FFUpdater still included |
| `USE_AURORA_STORE=true` | Include Aurora Store |
| `USE_DROIDIFY_APP=true` | Droidify instead of Neo Store |

Every full FOSS build includes **Termux** and **FFUpdater**. The extended set adds **Obtainium**, **DAVx⁵**, **FairEmail**, **eSpeak**, **GSM Location**, **Material Files**, **TalkBack**, **Open Camera**, **XTMapper**, and **Neo Store** (omitted when `BLISS_SUPER_VANILLA=true`). `--min-foss-userapps` ships only **FFUpdater**, **Obtainium**, and **Neo Store** / **Droidify**, so a tablet image can download a browser and other apps without the rest of the FOSS set. Optional prebuilts: `internet_security.apk_all`, `monterey_standby.apk_all` (copied only if present).

**XTMapper** (`xtr.keymapper`) is not on f-droid.org; `tools/apps.manifest` points it at IzzyOnDroid (`https://apt.izzysoft.de/fdroid/repo`). Other apps default to the main F-Droid repo.

Prebuilt files on disk use Glodroid names (`termux.apk_all`, not `termux.apk`) so Android 16 Soong fsgen accepts `PRODUCT_COPY_FILES` entries.

Pin a versionCode: `TERMUX_APK_VERSION_CODE=1002 ./tools/download-fdroid-apks.sh`

## Layout

| Path | Role |
|------|------|
| `tools/apps.manifest` | Package map (optional per-app repo URL) |
| `tools/download-fdroid-apks.sh` | Download universal APKs |
| `tools/verify-prebuilts.sh` | ABI / metadata checks |
| `tools/sync-prebuilts.sh` | Download-if-missing + verify |
| `prebuilts/apks/foss-userapp-apks.mk` | PRODUCT_COPY_FILES |
| `prebuilts/apks/preinstall.sh` | First-boot installer |
| `prebuilts/apks/preinstall.rc` | Init service |
| `prebuilts/apks/*.apk_all` | Universal APKs (gitignored) |

Install log on device: `/data/misc/bassapks/install_apk.log`

Per-build stamp (separate from `post_inst_complete` in `init.sh`): `/data/vendor/foss_userapp_post_inst_complete`
