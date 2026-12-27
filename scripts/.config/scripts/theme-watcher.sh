#!/bin/bash

# Watches the active wallpaper(s) and re-runs apply-theme.sh when they change.
# Only does anything in the dynamic family:
#   dynamic       — watches the wallpaper id (clone mode: same on every output)
#   dynamic-blend — same signal as dynamic under clone mode

LAST_SIG=""

# current wallpaper id (DP-2 runtime source; orchestrator.source is empty when no playlist is active)
current_id() {
  we-layerd ctl status --json 2>/dev/null | jq -r '.output_runtime["DP-2"].runtime.source // empty' | xargs -r basename
}

sig_for_mode() {
  case "$1" in
  dynamic | dynamic-blend)
    current_id
    ;;
  esac
}

while true; do
  MODE=$(cat ~/.config/theme/current_mode 2>/dev/null || echo "dynamic")

  case "$MODE" in
  dynamic | dynamic-blend) ;;
  *)
    sleep 2
    continue
    ;;
  esac

  SIG=$(sig_for_mode "$MODE")

  if [ -n "$SIG" ] && [ "$SIG" != "$LAST_SIG" ]; then
    echo "🎨 Wallpaper changed ($MODE): $SIG"
    ~/.config/scripts/apply-theme.sh
    LAST_SIG="$SIG"
  fi

  sleep 2
done
