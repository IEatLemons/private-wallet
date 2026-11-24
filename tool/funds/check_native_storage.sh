#!/bin/bash
set -euo pipefail
funds_root="$(cd "$(dirname "$0")/../.." && pwd)"
funds_products="$funds_root/build/macos/Build/Products/Debug"
funds_output="$funds_root/build/funds-native-check"
mkdir -p "$funds_output"
xcrun swiftc -D DEBUG -Xcc -DSQLITE_HAS_CODEC=1 -F "$funds_products" -framework FlutterMacOS -framework SQLCipher \
  -framework Security -framework LocalAuthentication \
  -Xlinker -rpath -Xlinker "$funds_products" \
  "$funds_root/macos/Runner/MacWalletDatabase.swift" \
  "$funds_root/tool/funds/native_storage_check.swift" -o "$funds_output/check"
"$funds_output/check"
