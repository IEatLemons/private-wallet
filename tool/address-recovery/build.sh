#!/usr/bin/env bash
set -euo pipefail
umask 077
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
cd "$ROOT"
DART="${DART_BIN:-dart}"
if ! command -v "$DART" >/dev/null 2>&1; then
  echo '请先安装 Dart SDK >=3.11，或用 DART_BIN 指定 dart 的路径。' >&2
  exit 2
fi
# Compile on the destination OS/architecture, or a matching build machine.
# All dependencies are independent of Flutter. --offline supports cached builds.
"$DART" pub get --enforce-lockfile "$@"
mkdir -p build
"$DART" compile exe bin/recover_address.dart -o build/recover-address.next
./build/recover-address.next --self-test
mv -f build/recover-address.next build/recover-address
echo "编译完成：$ROOT/build/recover-address"
