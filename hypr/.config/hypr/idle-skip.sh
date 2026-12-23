#!/bin/sh
# Exit 0 (= skip the idle action) if the sidebar "Keep awake" guard file is
# set, media is playing (MPRIS), a Paseo agent is running, or the currently
# focused window is fullscreen (games, mostly —
# controller-only play or a long cutscene means no mouse/kb activity for
# minutes at a time, but dbus idle-inhibit isn't sent reliably by every game).
# Any lookup failure (no focused window, hyprctl/jq hiccup) falls through to
# "don't skip" rather than accidentally blocking the lock forever.

[ -e "$XDG_RUNTIME_DIR/ags-keep-awake" ] && exit 0

# Media playing (mpv, browser video, music) via MPRIS: keep the machine up.
playerctl -a status 2>/dev/null | grep -qx 'Playing' && exit 0

# A Paseo agent is working. `paseo ls --json` prints log lines before the JSON,
# so keep only the array. A failed lookup falls through to "don't skip".
paseo_running=$(timeout 10 paseo ls --json 2>/dev/null \
    | sed -n '/^\[/,$p' \
    | jq -r 'any(.[]?; .status == "running")' 2>/dev/null)
[ "$paseo_running" = "true" ] && exit 0

fullscreen=$(hyprctl activewindow -j 2>/dev/null | jq -r '.fullscreen // 0' 2>/dev/null)
[ -n "$fullscreen" ] && [ "$fullscreen" != "0" ]
