#!/usr/bin/env bash
# Shared helpers for FOSS user-app preinstall tooling.

FOSS_USERAPP_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FOSS_USERAPP_REPO_ROOT="$(cd "${FOSS_USERAPP_SCRIPT_DIR}/.." && pwd)"
FOSS_USERAPP_MANIFEST="${FOSS_USERAPP_SCRIPT_DIR}/apps.manifest"

# Resolve directory that holds *.apk prebuilts.
# Priority: explicit arg > FOSS_USERAPP_PREBUILTS_DIR > FOSS_USERAPP_DIR > AOSP vendor > repo root.
foss_userapp_prebuilts_dir() {
    if [[ -n "${1:-}" ]]; then
        echo "$1"
        return
    fi
    if [[ -n "${FOSS_USERAPP_PREBUILTS_DIR:-}" ]]; then
        echo "$FOSS_USERAPP_PREBUILTS_DIR"
        return
    fi
    if [[ -n "${FOSS_USERAPP_DIR:-}" ]]; then
        echo "${FOSS_USERAPP_DIR}/prebuilts/apks"
        return
    fi
    local aosp_root="${ANDROID_BUILD_TOP:-${AOSP_ROOT:-}}"
    if [[ -n "$aosp_root" && -d "$aosp_root/vendor/foss_userapp/prebuilts/apks" ]]; then
        echo "$aosp_root/vendor/foss_userapp/prebuilts/apks"
        return
    fi
    echo "${FOSS_USERAPP_REPO_ROOT}/prebuilts/apks"
}

foss_userapp_scope_enabled() {
    local scope="$1"
    case "$scope" in
        core) return 0 ;;
        extended) return 0 ;;
        store)
            if [[ "${USE_DROIDIFY_APP:-false}" == "true" ]]; then
                return 1
            fi
            return 0
            ;;
        droidify)
            [[ "${USE_DROIDIFY_APP:-false}" == "true" ]]
            ;;
        aurora)
            [[ "${USE_AURORA_STORE:-false}" == "true" ]]
            ;;
        *)
            return 1
            ;;
    esac
}

foss_userapp_should_install() {
    local output_apk="$1"
    local scope="$2"
    if [[ "${USE_MINIMAL_FOSS_USERAPPS:-false}" == "true" ]]; then
        case "$output_apk" in
            ffupdater.apk_all|obtainium.apk_all)
                return 0
                ;;
            neostore.apk_all)
                [[ "${USE_DROIDIFY_APP:-false}" != "true" ]]
                return
                ;;
            droidify.apk_all)
                [[ "${USE_DROIDIFY_APP:-false}" == "true" ]]
                return
                ;;
            aurorastore.apk_all)
                [[ "${USE_AURORA_STORE:-false}" == "true" ]]
                return
                ;;
            *)
                return 1
                ;;
        esac
    fi
    if [[ "${BLISS_SUPER_VANILLA:-false}" == "true" && "$scope" != "core" ]]; then
        return 1
    fi
    foss_userapp_scope_enabled "$scope"
}

FOSS_USERAPP_DEFAULT_REPO="https://f-droid.org/repo"

# Normalize optional trailing repo column (empty -> default F-Droid repo).
foss_userapp_repo_base() {
    local repo="${1:-}"
    repo="${repo%%$'\r'}"
    repo="${repo%"${repo##*[![:space:]]}"}"
    if [[ -z "$repo" ]]; then
        echo "$FOSS_USERAPP_DEFAULT_REPO"
    else
        echo "${repo%/}"
    fi
}

foss_userapp_list_apps() {
    local filter="${FOSS_USERAPP_APPS:-}"
    while IFS='|' read -r output_apk fdroid_pkg require_x86_64 scope _notes _repo; do
        [[ -z "${output_apk// }" || "${output_apk#\#}" != "$output_apk" ]] && continue
        foss_userapp_should_install "$output_apk" "$scope" || continue
        if [[ -n "$filter" ]]; then
            case ",${filter}," in
                *",${output_apk},"*) ;;
                *) continue ;;
            esac
        fi
        printf '%s\n' "$output_apk"
    done < "$FOSS_USERAPP_MANIFEST"
}

foss_userapp_manifest_row() {
    local want="$1"
    while IFS='|' read -r output_apk fdroid_pkg require_x86_64 scope notes repo; do
        [[ -z "${output_apk// }" || "${output_apk#\#}" != "$output_apk" ]] && continue
        if [[ "$output_apk" == "$want" ]]; then
            repo="$(foss_userapp_repo_base "$repo")"
            echo "${output_apk}|${fdroid_pkg}|${require_x86_64}|${scope}|${notes}|${repo}"
            return 0
        fi
    done < "$FOSS_USERAPP_MANIFEST"
    return 1
}

version_override_var() {
    local base="${1%.apk_all}"
    base="${base%.apk}"
    echo "$(echo "$base" | tr '[:lower:]' '[:upper:]' | tr '.' '_')_APK_VERSION_CODE"
}

# Rename legacy *.apk prebuilts to Glodroid *.apk_all names (Soong A16+ compat).
foss_userapp_migrate_legacy_names() {
    local dir="$1"
    local base legacy modern
    for base in termux davdroid email espeak ffupdater gsmlocation materialfiles talkback \
        opencamera xtmapper neostore obtainium aurorastore droidify; do
        legacy="${dir}/${base}.apk"
        modern="${dir}/${base}.apk_all"
        if [[ -f "$legacy" && ! -f "$modern" ]]; then
            echo "=> Migrating ${base}.apk -> ${base}.apk_all"
            mv "$legacy" "$modern"
        fi
    done
}

# Cache dir for per-repo index-v1.json lookups (IzzyOnDroid and other F-Droid mirrors).
foss_userapp_index_cache_dir() {
    local dir="${TMPDIR:-/tmp}/foss_userapp_fdroid_index_$$"
    mkdir -p "$dir"
    echo "$dir"
}

fetch_fdroid_suggested_version_code() {
    local pkg="$1"
    local repo="${2:-$FOSS_USERAPP_DEFAULT_REPO}"
    repo="$(foss_userapp_repo_base "$repo")"

    # Official F-Droid has a packages API; mirrors/Izzy use index-v1.json.
    if [[ "$repo" == "https://f-droid.org/repo" ]]; then
        curl -fsSL "https://f-droid.org/api/v1/packages/${pkg}" | python3 -c "
import json, sys
data = json.load(sys.stdin)
print(data.get('suggestedVersionCode', ''))
"
        return
    fi

    local cache_dir="${FOSS_USERAPP_INDEX_CACHE:-}"
    if [[ -z "$cache_dir" ]]; then
        cache_dir="$(foss_userapp_index_cache_dir)"
        FOSS_USERAPP_INDEX_CACHE="$cache_dir"
        export FOSS_USERAPP_INDEX_CACHE
    fi
    local key
    key="$(printf '%s' "$repo" | sha256sum | awk '{print $1}')"
    local index_file="${cache_dir}/${key}-index-v1.json"
    if [[ ! -f "$index_file" ]]; then
        curl -fsSL "${repo}/index-v1.json" -o "$index_file"
    fi
    python3 - "$index_file" "$pkg" <<'PY'
import json, sys
path, pkg = sys.argv[1], sys.argv[2]
with open(path, encoding="utf-8") as f:
    data = json.load(f)
suggested = None
for app in data.get("apps") or []:
    if app.get("packageName") == pkg:
        suggested = app.get("suggestedVersionCode")
        break
if suggested in (None, ""):
    vers = (data.get("packages") or {}).get(pkg) or []
    if vers:
        suggested = vers[0].get("versionCode")
print(suggested or "")
PY
}

# True when a forced download was requested (ax86-lite or generic env names).
foss_userapp_fetch_forced() {
    [[ "${FOSS_USERAPP_FETCH:-false}" == "true" \
        || "${AX86_FETCH_FOSS_APKS:-false}" == "true" ]]
}

foss_userapp_skip_download() {
    [[ "${FOSS_USERAPP_SKIP_DOWNLOAD:-false}" == "true" \
        || "${AX86_SKIP_FOSS_APKS:-false}" == "true" ]]
}
