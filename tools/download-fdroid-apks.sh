#!/usr/bin/env bash
# Download F-Droid-signed universal APKs for the active app set.
#
# Usage (from this repo root or anywhere):
#   USE_FOSS_USERAPPS=true ./tools/download-fdroid-apks.sh
#   FOSS_USERAPP_APPS=termux.apk ./tools/download-fdroid-apks.sh
#
# Writes to prebuilts/apks/ in this repo (or FOSS_USERAPP_DIR if set).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "${SCRIPT_DIR}/common.sh"

PREBUILTS_DIR="$(foss_userapp_prebuilts_dir "${1:-}")"
FDROID_REPO="https://f-droid.org/repo"

mkdir -p "$PREBUILTS_DIR"

need_cmd() {
    command -v "$1" >/dev/null 2>&1 || {
        echo "Required command not found: $1" >&2
        exit 2
    }
}

need_cmd curl
need_cmd python3

download_apk() {
    local pkg="$1"
    local vc="$2"
    local dest="$3"
    local url="${FDROID_REPO}/${pkg}_${vc}.apk"
    local tmp="${dest}.tmp"

    echo "  Downloading ${url}"
    if ! curl -fL --retry 3 --retry-delay 2 -o "$tmp" "$url"; then
        rm -f "$tmp"
        echo "  FAIL: download failed for ${pkg}_${vc}.apk" >&2
        return 1
    fi

    mv "$tmp" "$dest"
    echo "  Wrote $(stat -c%s "$dest" 2>/dev/null || stat -f%z "$dest") bytes -> $dest"
}

mapfile -t apps < <(foss_userapp_list_apps)

if [[ ${#apps[@]} -eq 0 ]]; then
    echo "No apps selected for download (check USE_* flags and tools/apps.manifest)." >&2
    exit 2
fi

echo "F-Droid prebuilt refresh -> $PREBUILTS_DIR"
echo "Apps: ${apps[*]}"
echo

for output_apk in "${apps[@]}"; do
    row=$(foss_userapp_manifest_row "$output_apk") || {
        echo "No manifest row for $output_apk" >&2
        exit 1
    }
    IFS='|' read -r _ fdroid_pkg _require _scope _notes <<< "$row"

    dest="${PREBUILTS_DIR}/${output_apk}"
    override_var="$(version_override_var "$output_apk")"
    override_vc="${!override_var:-}"

    echo "== ${output_apk} (${fdroid_pkg}) =="

    if [[ -n "$override_vc" ]]; then
        vc="$override_vc"
        echo "  Using override ${override_var}=${vc}"
    else
        vc="$(fetch_fdroid_suggested_version_code "$fdroid_pkg")"
        if [[ -z "$vc" ]]; then
            echo "  FAIL: no suggestedVersionCode from F-Droid API for ${fdroid_pkg}" >&2
            exit 1
        fi
        echo "  F-Droid suggestedVersionCode=${vc}"
    fi

    download_apk "$fdroid_pkg" "$vc" "$dest"
    echo
done

echo "Running verify-prebuilts.sh ..."
FOSS_USERAPP_PREBUILTS_DIR="$PREBUILTS_DIR" "${SCRIPT_DIR}/verify-prebuilts.sh"
