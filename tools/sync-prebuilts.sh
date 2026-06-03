#!/usr/bin/env bash
# Prepare prebuilts for build: verify tree, download F-Droid APKs if needed.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "${SCRIPT_DIR}/common.sh"

FOSS_USERAPP_DIR="${FOSS_USERAPP_DIR:-${FOSS_USERAPP_REPO_ROOT}}"
PREBUILTS_DIR="${FOSS_USERAPP_DIR}/prebuilts/apks"
AOSP_ROOT="${ANDROID_BUILD_TOP:-${AOSP_ROOT:-}}"

echo "== sync-prebuilts =="
echo "AOSP root:       ${AOSP_ROOT:-"(not set)"}"
echo "FOSS userapp:    $FOSS_USERAPP_DIR"
echo "Tools:           $SCRIPT_DIR"
echo

if [[ ! -d "$FOSS_USERAPP_DIR" ]]; then
    echo "FOSS userapp directory not found: $FOSS_USERAPP_DIR" >&2
    echo "Clone https://github.com/Bliss-Bass/platform_vendor_foss_userapp to vendor/foss_userapp" >&2
    exit 1
fi

mkdir -p "$PREBUILTS_DIR"
foss_userapp_migrate_legacy_names "$PREBUILTS_DIR"

for required in foss-userapp-apks.mk preinstall.sh preinstall.rc; do
    if [[ ! -f "${PREBUILTS_DIR}/${required}" ]]; then
        echo "Missing ${PREBUILTS_DIR}/${required}" >&2
        echo "Your vendor/foss_userapp checkout is too old or incomplete." >&2
        exit 1
    fi
done
chmod +x "${PREBUILTS_DIR}/preinstall.sh" 2>/dev/null || true
echo "=> Preinstall scripts present."

should_fetch=false
if foss_userapp_skip_download; then
    should_fetch=false
elif foss_userapp_fetch_forced; then
    should_fetch=true
else
    mapfile -t _expected < <(FOSS_USERAPP_PREBUILTS_DIR="$PREBUILTS_DIR" foss_userapp_list_apps)
    for _apk in "${_expected[@]}"; do
        if [[ ! -f "${PREBUILTS_DIR}/${_apk}" ]]; then
            should_fetch=true
            break
        fi
    done
    if [[ "$should_fetch" != "true" ]]; then
        echo "=> Checking existing prebuilts..."
        if ! FOSS_USERAPP_PREBUILTS_DIR="$PREBUILTS_DIR" "${SCRIPT_DIR}/verify-prebuilts.sh"; then
            echo "=> Prebuilts failed verification — refreshing from F-Droid." >&2
            should_fetch=true
        fi
    fi
fi

if [[ "$should_fetch" == "true" ]]; then
    echo "=> Downloading F-Droid universal APKs"
    FOSS_USERAPP_DIR="$FOSS_USERAPP_DIR" FOSS_USERAPP_PREBUILTS_DIR="$PREBUILTS_DIR" \
        "${SCRIPT_DIR}/download-fdroid-apks.sh"
else
    echo "=> Prebuilts OK (download skipped)"
fi

echo
echo "sync-prebuilts complete."
