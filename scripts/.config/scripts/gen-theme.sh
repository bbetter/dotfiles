#!/bin/bash

set -e

WAL="$HOME/.cache/wal/colors"

[ -f "$WAL" ] || {
  echo "❌ no wal colors"
  exit 1
}

# ================================
# читаємо кольори
# ================================
bg=$(sed -n '1p' "$WAL")
error=$(sed -n '2p' "$WAL")
special=$(sed -n '4p' "$WAL")
primary=$(sed -n '5p' "$WAL")
secondary=$(sed -n '6p' "$WAL")
success=$(sed -n '7p' "$WAL")
fg=$(sed -n '8p' "$WAL")

# ================================
# fallback (дуже важливо)
# ================================
bg=${bg:-#000000}
fg=${fg:-#ffffff}
primary=${primary:-#33ccff}
secondary=${secondary:-#f9e2af}
error=${error:-#ff6b6b}
success=${success:-#a6e3a1}
special=${special:-#f5c2e7}

# ================================
# helpers
# ================================
strip() {
  echo "${1#\#}"
}

to_rgba() {
  hex="${1#\#}"

  # якщо щось зламалось — fallback
  if [ ${#hex} -lt 6 ]; then
    hex="000000"
  fi

  echo "${hex}ff"
}

hex_to_rgba_css() {
  r=$(printf "%d" 0x${1:1:2})
  g=$(printf "%d" 0x${1:3:2})
  b=$(printf "%d" 0x${1:5:2})
  echo "rgba($r,$g,$b,$2)"
}

hex_to_ansi() {
  r=$(printf "%d" 0x${1:1:2})
  g=$(printf "%d" 0x${1:3:2})
  b=$(printf "%d" 0x${1:5:2})
  echo "38;2;${r};${g};${b}"
}

# Active-border boost. Keeps the hue, multiplies HSL saturation (capped) and
# lifts lightness to a floor so the focused border stands out from the
# near-black inactive border. Used ONLY for __BORDER_ACTIVE_*__ placeholders.
BORDER_SAT_MUL=1.8   # saturation multiplier
BORDER_SAT_MAX=0.95  # saturation cap
BORDER_L_MIN=0.55    # lightness floor (0..1)

# usage: boost_hex '#rrggbb'  ->  prints 'rrggbb'
boost_hex() {
  local hex="${1#\#}"
  awk -v r=$((16#${hex:0:2})) -v g=$((16#${hex:2:2})) -v b=$((16#${hex:4:2})) \
    -v satmul="$BORDER_SAT_MUL" -v satmax="$BORDER_SAT_MAX" -v lmin="$BORDER_L_MIN" '
    function hue2rgb(p, q, t) {
      if (t < 0) t += 1
      if (t > 1) t -= 1
      if (t < 1/6) return p + (q - p) * 6 * t
      if (t < 1/2) return q
      if (t < 2/3) return p + (q - p) * (2/3 - t) * 6
      return p
    }
    BEGIN {
      r /= 255; g /= 255; b /= 255
      mx = r; if (g > mx) mx = g; if (b > mx) mx = b
      mn = r; if (g < mn) mn = g; if (b < mn) mn = b
      l = (mx + mn) / 2
      d = mx - mn
      if (d == 0) { s = 0; h = 0 } else {
        s = (l > 0.5) ? d / (2 - mx - mn) : d / (mx + mn)
        if (mx == r)      h = (g - b) / d + (g < b ? 6 : 0)
        else if (mx == g) h = (b - r) / d + 2
        else              h = (r - g) / d + 4
        h /= 6
      }
      s *= satmul; if (s > satmax) s = satmax
      if (l < lmin) l = lmin
      if (s == 0) { r = g = b = l } else {
        q = (l < 0.5) ? l * (1 + s) : l + s - l * s
        p = 2 * l - q
        r = hue2rgb(p, q, h + 1/3)
        g = hue2rgb(p, q, h)
        b = hue2rgb(p, q, h - 1/3)
      }
      printf "%02x%02x%02x\n", int(r * 255 + 0.5), int(g * 255 + 0.5), int(b * 255 + 0.5)
    }'
}

# ================================
# готові значення
# ================================
BG=$(strip "$bg")
FG=$(strip "$fg")
FG_CSS="$fg"   # keeps # prefix — for CSS/SCSS use

PRIMARY="$primary"
SECONDARY="$secondary"
ERROR="$error"
SUCCESS="$success"
SPECIAL="$special"

WARNING="$secondary"

BG_ALPHA=$(hex_to_rgba_css "$bg" 0.85)
BG_STRONG=$(hex_to_rgba_css "$bg" 0.95)
BG_POPUP=$(hex_to_rgba_css "$bg" 0.97)
BG_SIDEBAR=$(hex_to_rgba_css "$bg" 0.98)

ALERT="$error"

PRIMARY_RGBA=$(to_rgba "$primary")
SECONDARY_RGBA=$(to_rgba "$secondary")
INACTIVE_RGBA=$(to_rgba "$bg")

# active window border only (see boost_hex); PRIMARY/SECONDARY stay untouched
BORDER_ACTIVE_RGBA=$(to_rgba "$(boost_hex "$primary")")
BORDER_ACTIVE_SECONDARY_RGBA=$(to_rgba "$(boost_hex "$secondary")")

# bare rrggbb (no '#') — for swaylock and other rgb-only consumers
PRIMARY_HEX=$(strip "$primary")
SECONDARY_HEX=$(strip "$secondary")
SUCCESS_HEX=$(strip "$success")
ERROR_HEX=$(strip "$error")

# CSS rgba() tints
PRIMARY_A10=$(hex_to_rgba_css "$primary" 0.1)
PRIMARY_A20=$(hex_to_rgba_css "$primary" 0.2)
PRIMARY_A30=$(hex_to_rgba_css "$primary" 0.3)
PRIMARY_A50=$(hex_to_rgba_css "$primary" 0.5)
FG_DIM=$(hex_to_rgba_css "$fg" 0.45)

PRIMARY_ANSI=$(hex_to_ansi "$primary")
SECONDARY_ANSI=$(hex_to_ansi "$secondary")
FG_ANSI=$(hex_to_ansi "$fg")

# ================================
# генератор
# ================================
generate() {
  template="$1"
  output="$2"

  [ -f "$template" ] || return 0

  sed \
    -e "s/__BG__/$BG/g" \
    -e "s/__FG__/$FG/g" \
    -e "s/__PRIMARY__/$PRIMARY/g" \
    -e "s/__SECONDARY__/$SECONDARY/g" \
    -e "s/__ERROR__/$ERROR/g" \
    -e "s/__SUCCESS__/$SUCCESS/g" \
    -e "s/__SPECIAL__/$SPECIAL/g" \
    -e "s/__WARNING__/$WARNING/g" \
    -e "s/__FG_CSS__/$FG_CSS/g" \
    -e "s/__BG_ALPHA__/$BG_ALPHA/g" \
    -e "s/__BG_STRONG__/$BG_STRONG/g" \
    -e "s/__BG_POPUP__/$BG_POPUP/g" \
    -e "s/__BG_SIDEBAR__/$BG_SIDEBAR/g" \
    -e "s/__ALERT__/$ALERT/g" \
    -e "s/__PRIMARY_RGBA__/$PRIMARY_RGBA/g" \
    -e "s/__SECONDARY_RGBA__/$SECONDARY_RGBA/g" \
    -e "s/__INACTIVE_RGBA__/$INACTIVE_RGBA/g" \
    -e "s/__BORDER_ACTIVE_RGBA__/$BORDER_ACTIVE_RGBA/g" \
    -e "s/__BORDER_ACTIVE_SECONDARY_RGBA__/$BORDER_ACTIVE_SECONDARY_RGBA/g" \
    -e "s/__PRIMARY_HEX__/$PRIMARY_HEX/g" \
    -e "s/__SECONDARY_HEX__/$SECONDARY_HEX/g" \
    -e "s/__SUCCESS_HEX__/$SUCCESS_HEX/g" \
    -e "s/__ERROR_HEX__/$ERROR_HEX/g" \
    -e "s/__PRIMARY_A10__/$PRIMARY_A10/g" \
    -e "s/__PRIMARY_A20__/$PRIMARY_A20/g" \
    -e "s/__PRIMARY_A30__/$PRIMARY_A30/g" \
    -e "s/__PRIMARY_A50__/$PRIMARY_A50/g" \
    -e "s/__FG_DIM__/$FG_DIM/g" \
    -e "s/__PRIMARY_ANSI__/$PRIMARY_ANSI/g" \
    -e "s/__SECONDARY_ANSI__/$SECONDARY_ANSI/g" \
    -e "s/__FG_ANSI__/$FG_ANSI/g" \
    "$template" >"$output"
}

# ================================
# застосування
# ================================

# Hyprland — look.lua dofile()s this last (the .conf variant is unused, the
# config is Lua now).
generate "$HOME/.config/theme/hyprland-colors.template.lua" \
  "$HOME/.config/theme/hyprland-colors.lua"

generate "$HOME/.config/fuzzel/fuzzel.template.ini" \
  "$HOME/.config/fuzzel/fuzzel.ini"

generate "$HOME/.config/ags/style.template.scss" \
  "$HOME/.config/ags/style.scss"
# compiled CSS for the live-reload path (`ags request css`).
# Expanded, not compressed — Gtk.CssProvider's parser is stricter than a
# browser's and rejects the one-line compressed form.
sass "$HOME/.config/ags/style.scss" "$HOME/.config/ags/.style.css" \
  --no-source-map --style expanded 2>/dev/null || true

generate "$HOME/.config/swaync/style.template.css" \
  "$HOME/.config/swaync/style.css"

generate "$HOME/.config/swaylock/config.template" \
  "$HOME/.config/swaylock/config"

# hyprlock (inert until hyprlock is installed + wired in autostart/binds)
generate "$HOME/.config/hypr/hyprlock.template.conf" \
  "$HOME/.config/hypr/hyprlock.conf"

# ly greeter — themed to match hyprlock. Lives in /etc, so the rendered file
# is synced there via a narrow NOPASSWD sudoers rule (see
# /etc/sudoers.d/90-ly-theme-sync); harmless no-op if that isn't set up yet.
generate "$HOME/.config/ly/config.ini.template" \
  "$HOME/.config/ly/config.ini"
if [ -f "$HOME/.config/ly/config.ini" ]; then
  sudo -n "$HOME/.local/bin/sync-ly-theme" 2>/dev/null || true
fi

generate "$HOME/.config/fastfetch/config.template.jsonc" \
  "$HOME/.config/fastfetch/config.jsonc"

# GTK3 + GTK4: same accent overrides (each @import "colors.css" resolves
# relative to its own dir). Recolours new app windows.
generate "$HOME/.config/theme/gtk.template.css" "$HOME/.config/gtk-3.0/gtk.css"
generate "$HOME/.config/theme/gtk.template.css" "$HOME/.config/gtk-4.0/gtk.css"

mkdir -p "$HOME/.local/share/vicinae/themes"
generate "$HOME/.config/theme/vicinae-wal.toml.template" \
  "$HOME/.local/share/vicinae/themes/wal.toml"

# ghostty — palette from wal; ghostty/config pulls it in via
# `config-file = theme-wal`.
# wal on some wallpapers yields near-monochrome ANSI 1–6 / 9–14 (all blue-violet),
# which makes zsh-syntax-highlighting look unhighlighted. Override those slots with
# fixed hues that keep >=4.5:1 contrast on dark backgrounds. 0/7/8/15 stay from wal.
ansi_override() {
  case "$1" in
    1)  echo '#e06c75' ;;  9)  echo '#ff7b86' ;;
    2)  echo '#98c379' ;;  10) echo '#b5e890' ;;
    3)  echo '#e5c07b' ;;  11) echo '#f5d79b' ;;
    4)  echo '#61afef' ;;  12) echo '#7ec3ff' ;;
    5)  echo '#c678dd' ;;  13) echo '#d99bf0' ;;
    6)  echo '#56b6c2' ;;  14) echo '#7bd0dc' ;;
    *)  return 1 ;;
  esac
}
{
  echo "# generated by gen-theme.sh — do not edit"
  echo "background = $bg"
  echo "foreground = $fg"
  echo "cursor-color = $primary"
  echo "selection-background = $primary"
  echo "selection-foreground = $bg"
  i=0
  while IFS= read -r c; do
    if o=$(ansi_override "$i"); then c="$o"; fi
    printf 'palette = %d=%s\n' "$i" "$c"
    i=$((i + 1))
  done < "$WAL"
} > "$HOME/.config/ghostty/theme-wal"

echo "✅ theme generated"

# ================================
# reload the rest
# ================================
swaync-client -rs 2>/dev/null || true      # reload swaync css
pkill -USR2 ghostty 2>/dev/null || true    # ghostty live config reload (newer builds)
vicinae theme set wal 2>/dev/null || true  # re-apply the regenerated vicinae theme


# ================================
# reload ags — live CSS swap, no restart
# ================================
# AGS normally runs as the hypr-ags user unit (hypr/autostart.lua); a hand-started
# instance is still handled the old way.
AGS_UNIT=hypr-ags.service
if ags list 2>/dev/null | grep -q "^ags$"; then
  if [ "$(ags request css 2>/dev/null)" != "ok" ]; then
    # running instance predates the `css` handler — fall back to a restart
    if systemctl --user is-active --quiet "$AGS_UNIT"; then
      systemctl --user restart "$AGS_UNIT"
    else
      ags request reload 2>/dev/null || true
      for i in $(seq 1 30); do
        ags list 2>/dev/null | grep -q "^ags$" || break
        sleep 0.1
      done
      ags run "$HOME/.config/ags" &
      disown
    fi
  fi
elif systemctl --user cat "$AGS_UNIT" >/dev/null 2>&1; then
  systemctl --user start "$AGS_UNIT"
else
  ags run "$HOME/.config/ags" &
  disown
fi
