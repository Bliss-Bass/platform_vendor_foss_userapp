#!/usr/bin/env bash
# Prepare prebuilts for build: verify tree, download F-Droid APKs if needed.
#
# Usage (from repo root):
#   USE_FOSS_USERAPPS=true ./tools/sync-prebuilts.sh
#
# From AOSP (vendor/foss_userapp symlinked or cloned):
#   USE_FOSS_USERAPPS=true vendor/foss_userapp/tools/sync-prebuilts.sh
#
# Environment:
#   FOSS_USERAPP_DIR          — repo root (default: parent of tools/)
#   FOSS_USERAPP_FETCH        — force re-download of all APKs
#   AX86_FETCH_FOSS_APKS      — alias for FOSS_USERAPP_FETCH (ax86-lite build)
#   FOSS_USERAPP_SKIP_DOWNLOAD / AX86_SKIP_FOSS_APKS — verify only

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
echo

mkdir -p "$PREBUILTS_DIR"

for required in foss-userapp-apks.mk preinstall.sh preinstall.rc; do
    if [[ ! -f "${PREBUILTS_DIR}/${required}" ]]; then
        echo "Missing ${PREBUILTS_DIR}/${required}" >&2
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
elif [[ "${USE_FOSS_USERAPPS:-false}" == "true" ]]; then
    mapfile -t _expected < <(FOSS_USERAPP_PREBUILTS_DIR="$PREBUILTS_DIR" foss_userapp_list_apps)
    for _apk in "${_expected[@]}"; do
        if [[ ! -f "${PREBUILTS_DIR}/${_apk}" ]]; then
            should_fetch=true
            break
        fi
    done
fi

if [[ "$should_fetch" == "true" ]]; then
    echo "=> Downloading F-Droid universal APKs"
    FOSS_USERAPP_DIR="$FOSS_USERAPP_DIR" FOSS_USERAPP_PREBUILTS_DIR="$PREBUILTS_DIR" \
        "${SCRIPT_DIR}/download-fdroid-apks.sh"
else
    echo "=> Skipping APK download (prebuilts present or skip flag set)"
    FOSS_USERAPP_PREBUILTS_DIR="$PREBUILTS_DIR" "${SCRIPT_DIR}/verify-prebuilts.sh"
fi

echo
echo "sync-prebuilts complete."
