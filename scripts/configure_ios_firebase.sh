#!/usr/bin/env bash
# Produce native Firebase options only from the same untracked Dart defines.
# The plugin detects this plist before Flutter starts, including cold opens.
set -euo pipefail
app_id='' api_key='' sender='' project=''
plist="$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH/GoogleService-Info.plist"
if [[ -z "${DART_DEFINES:-}" ]]; then
    rm -f "$plist"
    exit 0
fi
IFS=',' read -ra parts <<< "$DART_DEFINES"
for part in "${parts[@]}"; do
    [[ -n "$part" ]] || continue
    value=$(printf '%s' "$part" | /usr/bin/base64 -D)
    case "$value" in
        FIREBASE_IOS_APP_ID=*) app_id="${value#*=}" ;;
        FIREBASE_IOS_API_KEY=*) api_key="${value#*=}" ;;
        FIREBASE_MESSAGING_SENDER_ID=*) sender="${value#*=}" ;;
        FIREBASE_PROJECT_ID=*) project="${value#*=}" ;;
    esac
done
if [[ ! "$sender" =~ ^[0-9]+$ || "$app_id" != "1:$sender:ios:"?* || -z "$api_key" || -z "$project" || "$api_key" == YOUR_* || "$project" == YOUR_* ]]; then
    # An unconfigured build must not inherit credentials from a previous build.
    rm -f "$plist"
    exit 0
fi
mkdir -p "$(dirname "$plist")"
rm -f "$plist"
/usr/bin/plutil -create xml1 "$plist"
/usr/bin/plutil -insert GOOGLE_APP_ID -string "$app_id" "$plist"
/usr/bin/plutil -insert API_KEY -string "$api_key" "$plist"
/usr/bin/plutil -insert GCM_SENDER_ID -string "$sender" "$plist"
/usr/bin/plutil -insert PROJECT_ID -string "$project" "$plist"
/usr/bin/plutil -insert BUNDLE_ID -string "$PRODUCT_BUNDLE_IDENTIFIER" "$plist"
/usr/bin/plutil -insert PLIST_VERSION -string "1" "$plist"
/usr/bin/plutil -insert IS_GCM_ENABLED -bool YES "$plist"
/usr/bin/plutil -insert IS_ANALYTICS_ENABLED -bool NO "$plist"
/usr/bin/plutil -lint "$plist" >/dev/null
