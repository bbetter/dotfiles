#!/bin/sh
# SUPER+SHIFT+SPACE: open vicinae, pick an app as usual, then pick the workspace for it.
# Flow: vicinae (app) -> the new window is hidden in special:pending -> workspace list (arrows + Enter)
# -> the window moves to the chosen workspace without switching focus. Plain SUPER+SPACE is unchanged.
sock="$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock"
[ -S "$sock" ] || exit 0

before=$(hyprctl -j clients | jq -r '.[].address' | sed 's/^0x//' | sort)

# Start listening for the next new window before opening the launcher.
new_addr=$(mktemp)
timeout 120 socat -u "UNIX-CONNECT:$sock" - 2>/dev/null |
    awk -v before="$before" '
        BEGIN { n = split(before, a, "\n"); for (i = 1; i <= n; i++) seen["0x" a[i]] = 1 }
        /^openwindow>>/ {
            sub(/^openwindow>>/, "", $0); split($0, f, ",");
            if (!("0x" f[1] in seen)) { print "0x" f[1]; exit }
        }' > "$new_addr" &
listener=$!

vicinae toggle
wait "$listener"
addr=$(cat "$new_addr"); rm -f "$new_addr"
[ -n "$addr" ] || exit 0

# Hide the new window in a special workspace right away, so it is not shown on the active workspace
# while the workspace list is open (only a brief flash while the window maps).
hyprctl -q dispatch "hl.dsp.window.move({ window = \"address:$addr\", workspace = \"special:pending\", follow = false })"

choice=$(printf '%s\n' \
    "1  DP-2" "2  DP-2" "3  DP-2" "4  DP-2" "5  DP-2" \
    "6  HDMI-A-1" "7  HDMI-A-1" "8  HDMI-A-1" "9  HDMI-A-1" "10  HDMI-A-1" \
    | vicinae dmenu -p "Move new window to workspace") || exit 0
n=$(printf '%s' "$choice" | awk '{print $1}')
case "$n" in
    ''|*[!0-9]*) exit 0 ;;
esac
hyprctl -q dispatch "hl.dsp.window.move({ window = \"address:$addr\", workspace = $n, follow = false })"
