#!/bin/sh
# Merge the active column with its neighbour in the arrow direction (scrolling layout).
#   right -> consume_or_expel next: the window from the column on the RIGHT joins the active column
#   left  -> consume_or_expel prev: the active window joins the column on the LEFT
# Guard: without a neighbour in that direction, `consume` sends the window to the next
# workspace/monitor, so the script does nothing unless a column exists on that side.
case "$1" in
    right) op="next"; cmp='>' ;;
    left)  op="prev"; cmp='<' ;;
    *)     exit 0 ;;
esac
active=$(hyprctl -j activewindow) || exit 0
ax=$(printf '%s' "$active" | jq -r '.at[0]')
ws=$(printf '%s' "$active" | jq -r '.workspace.id')
[ "$ax" = "null" ] && exit 0
has_neighbour=$(hyprctl -j clients | jq --argjson ax "$ax" --argjson ws "$ws" \
    "[.[] | select(.workspace.id == \$ws and .at[0] $cmp \$ax)] | length > 0")
[ "$has_neighbour" = "true" ] || exit 0
exec hyprctl -q dispatch "hl.dsp.layout(\"consume_or_expel $op\")"
