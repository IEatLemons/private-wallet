#!/bin/sh
set -eu

agent_dir="$TARGET_BUILD_DIR/$CONTENTS_FOLDER_PATH/Library/LaunchAgents"
mkdir -p "$agent_dir"
install -m 0644 "$PROJECT_DIR/Runner/com.example.stoneWallet.omni-worker.plist" "$agent_dir/"

# Preserve the registered launcher and give its worker a separate background bundle.
helper="$TARGET_BUILD_DIR/$CONTENTS_FOLDER_PATH/Helpers/Asterkeel Omni Service.app"
worker="$helper/Contents/MacOS/Asterkeel Omni Service"
mkdir -p "$helper/Contents/MacOS"
install -m 0644 "$PROJECT_DIR/Runner/OmniService-Info.plist" "$helper/Contents/Info.plist"
install -m 0755 "$TARGET_BUILD_DIR/$EXECUTABLE_PATH" "$worker"
/usr/bin/install_name_tool -add_rpath '@executable_path/../../../../Frameworks' "$worker"
if [ "${CODE_SIGNING_ALLOWED:-YES}" != NO ]; then
  /usr/bin/codesign --force --timestamp=none \
    --sign "${EXPANDED_CODE_SIGN_IDENTITY:--}" \
    --identifier "$PRODUCT_BUNDLE_IDENTIFIER" \
    --entitlements "$PROJECT_DIR/Runner/OmniService.entitlements" "$helper"
fi
