#!/usr/bin/env bash
# Verify FOSS preinstall APKs contain expected native ABIs and basic metadata.
#
# Usage:
#   USE_FOSS_USERAPPS=true ./tools/verify-prebuilts.sh [prebuilts_dir]
#   FOSS_USERAPP_APPS=termux.apk ./tools/verify-prebuilts.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "${SCRIPT_DIR}/common.sh"

PREBUILTS_DIR="$(foss_userapp_prebuilts_dir "${1:-}")"

if [[ ! -d "$PREBUILTS_DIR" ]]; then
    echo "Prebuilts directory not found: $PREBUILTS_DIR" >&2
    exit 2
fi

if [[ ! -f "$FOSS_USERAPP_MANIFEST" ]]; then
    echo "Missing manifest: $FOSS_USERAPP_MANIFEST" >&2
    exit 2
fi

need_cmd() {
    command -v "$1" >/dev/null 2>&1 || {
        echo "Required command not found: $1" >&2
        exit 2
    }
}

need_cmd unzip

if ! command -v aapt >/dev/null 2>&1; then
    echo "Note: install aapt for package/version metadata (ABI checks still run)." >&2
fi

apk_abis() {
    unzip -l "$1" 2>/dev/null \
        | awk '/lib\// {print $4}' \
        | sed 's|lib/||;s|/.*||' \
        | sort -u
}

apk_meta() {
    local apk="$1"
    if command -v aapt >/dev/null 2>&1; then
        local line
        line=$(aapt dump badging "$apk" 2>/dev/null | head -1)
        python3 - "$line" <<'PY'
import re, sys
line = sys.argv[1]
pkg = re.search(r"name='([^']+)'", line)
vc = re.search(r"versionCode='([^']+)'", line)
vn = re.search(r"versionName='([^']+)'", line)
print(f"{pkg.group(1) if pkg else '?'}\t{vc.group(1) if vc else '?'}\t{vn.group(1) if vn else '?'}")
PY
        return
    fi
    echo "unknown\tunknown\tunknown"
}

has_abi() {
    grep -qx "$2" <<< "$1"
}

failures=0
warnings=0
checked=0

mapfile -t apps < <(foss_userapp_list_apps)

if [[ ${#apps[@]} -eq 0 ]]; then
    echo "No apps selected for verification (check USE_* flags and apps.manifest)." >&2
    exit 2
fi

echo "Verifying APKs in: $PREBUILTS_DIR"
echo "Apps: ${apps[*]}"
echo

for output_apk in "${apps[@]}"; do
    row=$(foss_userapp_manifest_row "$output_apk") || continue
    IFS='|' read -r _ fdroid_pkg require_x86_64 _scope _notes _repo <<< "$row"

    apk_path="${PREBUILTS_DIR}/${output_apk}"
    printf "== %s (%s) ==\n" "$output_apk" "$fdroid_pkg"
    checked=$((checked + 1))

    if [[ ! -f "$apk_path" ]]; then
        echo "  FAIL: missing file $apk_path"
        failures=$((failures + 1))
        echo
        continue
    fi

    size=$(stat -c%s "$apk_path" 2>/dev/null || stat -f%z "$apk_path")
    abis=$(apk_abis "$apk_path")
    meta=$(apk_meta "$apk_path")
    IFS=$'\t' read -r pkg version_code version_name <<< "$meta"

    echo "  path:         $apk_path"
    echo "  size:         $size bytes"
    echo "  manifest pkg: $pkg"
    echo "  version:      $version_name ($version_code)"
    if [[ -n "$abis" ]]; then
        echo "  native ABIs:  $(echo "$abis" | tr '\n' ' ')"
    else
        echo "  native ABIs:  (none — Java/Kotlin only)"
    fi

    case "$require_x86_64" in
        yes)
            if ! has_abi "$abis" "x86_64"; then
                echo "  FAIL: requires lib/x86_64 (needed for native bootstrap on x86_64)"
                failures=$((failures + 1))
            else
                echo "  OK:   x86_64 present"
            fi
            ;;
        warn)
            if ! has_abi "$abis" "x86_64"; then
                echo "  WARN: no x86_64 — app may rely on NDK translation on Waydroid x86_64"
                warnings=$((warnings + 1))
            else
                echo "  OK:   x86_64 present"
            fi
            ;;
        no)
            abi_count=$(echo "$abis" | grep -c . || true)
            if [[ "$abi_count" -ge 2 ]]; then
                echo "  OK:   multi-ABI fat APK ($abi_count ABIs)"
            elif [[ "$abi_count" -eq 1 ]]; then
                echo "  OK:   single native ABI"
            else
                echo "  OK:   no native libraries"
            fi
            ;;
    esac
    echo
done

echo "Summary: checked $checked app(s), $failures failure(s), $warnings warning(s)"
if [[ "$failures" -gt 0 ]]; then
    exit 1
fi
exit 0
