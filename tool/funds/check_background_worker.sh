#!/bin/bash
set -euo pipefail

project="$(cd "$(dirname "$0")/../.." && pwd -P)"
app="${1:-$project/build/macos/Build/Products/Debug/Asterkeel Wallet.app}"
executable="$app/Contents/MacOS/Asterkeel Wallet"
test_dir="$(mktemp -d)"
export ASTERKEEL_TEST_DATABASE="$(uuidgen)"
label="com.example.stoneWallet.test.$ASTERKEEL_TEST_DATABASE"
domain="gui/$(id -u)"
job="$domain/$label"
registered=false
worker=''
cleanup() {
  if [[ "$registered" == true ]]; then
    launchctl bootout "$job" >/dev/null 2>&1 || true
  fi
  "$executable" --synthetic-worker-fixture cleanup >/dev/null 2>&1 || true
  rm -rf "$test_dir"
}
trap cleanup EXIT

helper="Contents/Helpers/Asterkeel Omni Service.app"
if [[ ! -x "$executable" || ! -x "$app/$helper/Contents/MacOS/Asterkeel Omni Service" ]]; then
  printf '%s\n' 'Build the normal macOS Debug app before running this check.' >&2
  exit 1
fi
plutil -lint "$app/Contents/Library/LaunchAgents/com.example.stoneWallet.omni-worker.plist"
app="$(cd "$app" && pwd -P)"
executable="$app/Contents/MacOS/Asterkeel Wallet"
if [[ "$(codesign -d -r- "$app" 2>&1 | sed -n '/^designated/p')" != \
      "$(codesign -d -r- "$app/$helper" 2>&1 | sed -n '/^designated/p')" ]] ||
   ! codesign -d -r- "$app" 2>&1 | grep '^designated' >/dev/null; then
  printf '%s\n' 'Sign the Debug wallet and Omni service with the same development identity and identifier.' >&2
  exit 1
fi
"$executable" --synthetic-worker-fixture prepare >/dev/null
python3 - "$test_dir/fixture.plist" "$label" "$executable" "$ASTERKEEL_TEST_DATABASE" "$test_dir" <<'PY'
import plistlib
import sys

path, label, executable, database, logs = sys.argv[1:]
with open(path, "wb") as output:
    plistlib.dump({
        "Label": label,
        "ProgramArguments": [executable, "--omni-background-worker"],
        "EnvironmentVariables": {"ASTERKEEL_TEST_DATABASE": database},
        "RunAtLoad": True,
        "KeepAlive": True,
        "ThrottleInterval": 1,
        "StandardOutPath": logs + "/worker.stdout",
        "StandardErrorPath": logs + "/worker.stderr",
    }, output)
PY
launchctl bootstrap "$domain" "$test_dir/fixture.plist"
registered=true

observe_worker() {
  local after="$1" previous_pid="$2" current_time=''
  for _ in {1..30}; do
    current_time="$("$executable" --synthetic-worker-fixture heartbeat)"
    worker="$(launchctl print "$job" | awk '/^[[:space:]]*pid =/ { print $3; exit }')"
    if [[ -n "$worker" && "$worker" != "$previous_pid" && "$current_time" -gt "$after" ]]; then
      observed="$current_time"
      return
    fi
    sleep 1
  done
  printf '%s\n' 'The isolated worker did not report a fresh heartbeat.' >&2
  if [[ -f "$test_dir/worker.stderr" ]]; then
    tail -n 12 "$test_dir/worker.stderr" >&2
  fi
  return 1
}

# The preparing foreground process has exited and the wallet is locked.
observe_worker 0 ''
original_pid="$worker"
ps -p "$original_pid" -o comm= | grep -Fq 'Asterkeel Omni Service'
original_heartbeat="$observed"
launchctl kill SIGTERM "$job"
observe_worker "$original_heartbeat" "$original_pid"
printf '%s\n' 'PASS: packaged headless worker ran after foreground exit and kept the wallet locked across launchd restart.'
