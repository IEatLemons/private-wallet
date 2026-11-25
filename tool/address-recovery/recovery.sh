#!/usr/bin/env bash
set -euo pipefail
umask 077
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
BIN="$ROOT/build/recover-address"
ACTION="${1:---help}"
if [[ $# -gt 0 ]]; then shift; fi
if [[ ! -x "$BIN" ]]; then
  echo '缺少计算程序，请先在当前系统运行 ./build.sh。' >&2
  exit 2
fi
STATE="$ROOT/state"
ARGS=()
HAS_CONFIG=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --state-dir)
      [[ $# -ge 2 ]] || { echo '--state-dir 缺少参数。' >&2; exit 2; }
      STATE="$2"; shift 2 ;;
    --config)
      [[ $# -ge 2 ]] || { echo '--config 缺少参数。' >&2; exit 2; }
      HAS_CONFIG=1; ARGS+=("$1" "$2"); shift 2 ;;
    --control|--launch-id|--state-dir=*)
      echo '不支持该参数形式；请使用 --state-dir DIR。' >&2; exit 2 ;;
    *) ARGS+=("$1"); shift ;;
  esac
done
# Relative user paths are relative to the calling directory. Defaults use ROOT.
if [[ "$STATE" != /* ]]; then STATE="$PWD/$STATE"; fi
case "$ACTION" in
  --help|-h|--self-test) exec "$BIN" "$ACTION" ;;
  stop|status) exec "$BIN" --control "$ACTION" --state-dir "$STATE" ;;
  logs)
    [[ -f "$STATE/progress.log" && ! -L "$STATE/progress.log" ]] || { echo '尚无日志。'; exit 0; }
    exec tail -n 50 -F "$STATE/progress.log" ;;
  start|run) ;;
  *) echo '用法：./recovery.sh start|stop|status|logs|run [参数]；--help 查看参数。' >&2; exit 2 ;;
esac
if [[ $HAS_CONFIG -eq 0 ]]; then ARGS+=(--config "$ROOT/input.env"); fi
ARGS=(--targets "$ROOT/targets.txt" "${ARGS[@]}" --state-dir "$STATE")
if [[ "$ACTION" == run ]]; then exec nice -n 10 "$BIN" "${ARGS[@]}"; fi
TOKEN="$$-$(date +%s)-$RANDOM-$RANDOM"
nohup nice -n 10 "$BIN" "${ARGS[@]}" --launch-id "$TOKEN" </dev/null >/dev/null 2>&1 &
WORKER_PID=$!
for ((i=0; i<150; i++)); do
  if "$BIN" --control ready --state-dir "$STATE" --launch-id "$TOKEN"; then
    echo "后台任务已启动（PID ${WORKER_PID}）。进度目录：$STATE"
    exit 0
  else
    RESULT=$?
    if [[ $RESULT -eq 2 ]]; then
      echo "启动失败；请用 run 查看错误，或查看 $STATE/progress.log。" >&2
      exit 2
    fi
  fi
  if ! kill -0 "$WORKER_PID" 2>/dev/null; then
    set +e
    wait "$WORKER_PID"
    RESULT=$?
    set -e
    if [[ $RESULT -eq 0 || $RESULT -eq 4 || $RESULT -eq 5 ]]; then
      "$BIN" --control status --state-dir "$STATE"
      exit "$RESULT"
    fi
    echo '启动失败；可能已有实例或参数无效。请用 run 查看错误。' >&2
    exit "$RESULT"
  fi
  sleep 0.1
done
echo "进程仍在初始化（PID ${WORKER_PID}），请用 status 查看状态。"
