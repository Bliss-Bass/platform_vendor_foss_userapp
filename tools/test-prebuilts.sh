#!/usr/bin/env bash
# Self-test for FOSS user-app tooling (requires network for download test).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEST_DIR="$(mktemp -d)"
trap 'rm -rf "$TEST_DIR"' EXIT

export USE_FOSS_USERAPPS=true
export BLISS_SUPER_VANILLA=false
export USE_AURORA_STORE=false
export USE_DROIDIFY_APP=false
export FOSS_USERAPP_PREBUILTS_DIR="${TEST_DIR}/apks"

mkdir -p "$FOSS_USERAPP_PREBUILTS_DIR"

echo "== test 1: list apps (core + store) =="
# shellcheck source=common.sh
source "${SCRIPT_DIR}/common.sh"
mapfile -t apps < <(foss_userapp_list_apps)
expected=(termux.apk_all ffupdater.apk_all neostore.apk_all obtainium.apk_all)
for e in "${expected[@]}"; do
    found=0
    for a in "${apps[@]}"; do
        [[ "$a" == "$e" ]] && found=1
    done
    if [[ "$found" -ne 1 ]]; then
        echo "FAIL: expected $e in app list, got: ${apps[*]}" >&2
        exit 1
    fi
done
echo "OK: app list ${apps[*]}"

echo
echo "== test 2: download + verify (termux only — ~114 MB) =="
export FOSS_USERAPP_APPS=termux.apk_all
"${SCRIPT_DIR}/download-fdroid-apks.sh" "$FOSS_USERAPP_PREBUILTS_DIR"

abis=$(unzip -l "${FOSS_USERAPP_PREBUILTS_DIR}/termux.apk_all" | awk '/lib\// {print $4}' | sed 's|lib/||;s|/.*||' | sort -u | tr '\n' ' ')
echo "Termux ABIs: $abis"
echo "$abis" | grep -q x86_64 || { echo "FAIL: termux missing x86_64"; exit 1; }
echo "OK: termux has x86_64"

echo
echo "== test 3: verify fails when neostore missing =="
export FOSS_USERAPP_APPS=termux.apk_all,neostore.apk_all
if FOSS_USERAPP_PREBUILTS_DIR="$FOSS_USERAPP_PREBUILTS_DIR" "${SCRIPT_DIR}/verify-prebuilts.sh"; then
    echo "FAIL: verify should fail when neostore.apk_all missing" >&2
    exit 1
fi
echo "OK: verify correctly failed on missing neostore.apk_all"

echo
echo "All tests passed."
