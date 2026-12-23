-- ==================================================
-- KEYBINDS
-- ==================================================

local mainMod    = "SUPER"
local home       = os.getenv("HOME")
local terminal   = "ghostty"
local fileManager = "thunar"

-- ==================================================
-- SYSTEM / SESSION
-- ==================================================

-- Lock: NOT on SUPER+SHIFT+L — that keysym collides with the SUPER+SHIFT+l
-- window-swap bind (Hyprland matches letter keys case-insensitively).
hl.bind(mainMod .. " + SHIFT + ESCAPE", hl.dsp.exec_cmd("loginctl lock-session"))
hl.bind(mainMod .. " + Q",         hl.dsp.window.close())
-- No exit bind on purpose: SUPER+SHIFT+Q sat next to close-window and one slip
-- killed the session. Log out via the AGS sidebar power row (or `hyprctl dispatch 'hl.dsp.exit()'`).
hl.bind(mainMod .. " + W",         hl.dsp.exec_cmd(home .. "/.config/hypr/toggle-ags.sh"))
hl.bind(mainMod .. " + grave",     hl.dsp.exec_cmd(home .. "/.config/hypr/toggle-ags-sidebar.sh"))

-- ==================================================
-- LAUNCHERS
-- ==================================================

hl.bind(mainMod .. " + SPACE",  hl.dsp.exec_cmd("vicinae toggle"))
-- SUPER+SHIFT+SPACE: pick the app first (vicinae), then the workspace for the new window
hl.bind(mainMod .. " + SHIFT + SPACE", hl.dsp.exec_cmd(home .. "/.config/hypr/launch-then-workspace.sh"))
hl.bind(mainMod .. " + B",      hl.dsp.exec_cmd(home .. "/.local/bin/browser-select"))
hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd('sh -c "GDK_BACKEND=wayland ' .. terminal .. '"'))
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + T",      hl.dsp.exec_cmd("thunderbird"))

-- ==================================================
-- WINDOW NAVIGATION & MOVEMENT
-- ==================================================

-- Focus (super + arrows / hjkl)
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "l" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "r" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "u" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "d" }))
hl.bind(mainMod .. " + h",     hl.dsp.focus({ direction = "l" }))
hl.bind(mainMod .. " + l",     hl.dsp.focus({ direction = "r" }))
hl.bind(mainMod .. " + j",     hl.dsp.focus({ direction = "u" }))
hl.bind(mainMod .. " + k",     hl.dsp.focus({ direction = "d" }))

-- Move windows (super + shift + arrows / hjkl)
-- scrolling: left/right swap whole columns (swapcol), up/down swap inside a column.
hl.bind(mainMod .. " + SHIFT + left",  hl.dsp.layout("swapcol l"))
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.layout("swapcol r"))
hl.bind(mainMod .. " + SHIFT + up",    hl.dsp.window.swap({ direction = "u" }))
hl.bind(mainMod .. " + SHIFT + down",  hl.dsp.window.swap({ direction = "d" }))
hl.bind(mainMod .. " + SHIFT + h",     hl.dsp.layout("swapcol l"))
hl.bind(mainMod .. " + SHIFT + l",     hl.dsp.layout("swapcol r"))
hl.bind(mainMod .. " + SHIFT + j",     hl.dsp.window.swap({ direction = "u" }))
hl.bind(mainMod .. " + SHIFT + k",     hl.dsp.window.swap({ direction = "d" }))

-- Column merge (scrolling): SUPER+ALT+left/right
-- right = the window from the column on the right joins the active column
-- left  = the active window joins the column on the left
-- (guarded in scrolling-consume.sh: no neighbour on that side -> no-op)
hl.bind(mainMod .. " + ALT + right", hl.dsp.exec_cmd(home .. "/.config/hypr/scrolling-consume.sh right"))
hl.bind(mainMod .. " + ALT + left",  hl.dsp.exec_cmd(home .. "/.config/hypr/scrolling-consume.sh left"))
hl.bind(mainMod .. " + ALT + l",     hl.dsp.exec_cmd(home .. "/.config/hypr/scrolling-consume.sh right"))
hl.bind(mainMod .. " + ALT + h",     hl.dsp.exec_cmd(home .. "/.config/hypr/scrolling-consume.sh left"))

-- Resize windows (super + ctrl + arrows)
-- scrolling: left/right change the column width by 10% steps (colresize).
hl.bind(mainMod .. " + CTRL + left",  hl.dsp.layout("colresize -0.1"))
hl.bind(mainMod .. " + CTRL + right", hl.dsp.layout("colresize +0.1"))
hl.bind(mainMod .. " + CTRL + up",    hl.dsp.window.resize({ x =   0, y = -40, relative = true }))
hl.bind(mainMod .. " + CTRL + down",  hl.dsp.window.resize({ x =   0, y =  40, relative = true }))
hl.bind(mainMod .. " + CTRL + h",     hl.dsp.layout("colresize -0.1"))
hl.bind(mainMod .. " + CTRL + l",     hl.dsp.layout("colresize +0.1"))
hl.bind(mainMod .. " + CTRL + j",     hl.dsp.window.resize({ x =   0, y = -40, relative = true }))
hl.bind(mainMod .. " + CTRL + k",     hl.dsp.window.resize({ x =   0, y =  40, relative = true }))

-- Toggle floating / fullscreen
hl.bind(mainMod .. " + F",         hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ action = "toggle" }))

-- Alt+Tab. Reverse is CTRL+ALT+TAB: ALT+SHIFT is the XKB layout toggle
-- (input.lua kb_options grp:alt_shift_toggle), so it can't be used here.
hl.bind("ALT + TAB",          hl.dsp.exec_cmd("snappy-switcher next"))
hl.bind("CTRL + ALT + TAB",   hl.dsp.exec_cmd("snappy-switcher prev"))

-- ==================================================
-- THEMES
-- ==================================================

hl.bind(mainMod .. " + F1", hl.dsp.exec_cmd(home .. "/.config/scripts/theme-menu.sh"))
hl.bind(mainMod .. " + Y",  hl.dsp.exec_cmd(home .. "/.config/scripts/theme-menu.sh"))

-- ==================================================
-- WORKSPACES
-- ==================================================

for i = 1, 9 do
    hl.bind(mainMod .. " + " .. i,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mainMod .. " + 0",         hl.dsp.focus({ workspace = 10 }))
hl.bind(mainMod .. " + SHIFT + 0", hl.dsp.window.move({ workspace = 10 }))

-- One-hand access to the right monitor (HDMI-A-1, workspaces 6-10): SUPER+CTRL+1..5
-- mirrors SUPER+1..5 for the left one. Avoid ALT+SHIFT combos here (layout toggle).
for i = 1, 5 do
    hl.bind(mainMod .. " + CTRL + " .. i,           hl.dsp.focus({ workspace = i + 5 }))
    hl.bind(mainMod .. " + CTRL + SHIFT + " .. i,   hl.dsp.window.move({ workspace = i + 5 }))
end

-- Scroll through workspaces with mouse wheel
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- ==================================================
-- MONITORS (super + alt)
-- ==================================================

-- Move the active window to the next monitor (cycles the same way)
hl.bind(mainMod .. " + SHIFT + G", hl.dsp.window.move({ monitor = "+1" }))

-- Jump focus straight to a monitor's currently active workspace (whatever it
-- is) instead of a fixed workspace number — handy to snap to the other
-- screen while a fullscreen game keeps running on this one.
hl.bind(mainMod .. " + ALT + 1", hl.dsp.focus({ monitor = "DP-2" }))
hl.bind(mainMod .. " + ALT + 2", hl.dsp.focus({ monitor = "HDMI-A-1" }))

-- ==================================================
-- WALLPAPERS
-- ==================================================

-- Explicit /usr/bin/python3: env.lua puts ~/.pyenv/shims on PATH, and the
-- pyenv interpreter has no `gi` (python-gobject is a system package).
hl.bind(mainMod .. " + p",         hl.dsp.exec_cmd("/usr/bin/python3 " .. home .. "/.local/bin/wall-gui"))
-- `wall` is mode-aware itself now: with `wall mirror on` a bare `wall random`
-- rolls the primary and fans out to every monitor; otherwise it's per-monitor.
hl.bind(mainMod .. " + SHIFT + p", hl.dsp.exec_cmd(home .. "/.local/bin/wall random"))

-- ==================================================
-- SESSIONS
-- ==================================================

-- hypr-sm session manager: AGS window (widget/Sessions.ts). Falls back to the
-- fuzzel menu if AGS isn't running. Templates: ~/.config/hypr-sm/templates/*.toml.
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd(
    "sh -c 'ags request sessions toggle >/dev/null 2>&1 || " .. home .. "/.local/bin/hypr-sm menu'"))

-- Per-session hotkeys: generated by hypr-sm from sessions that have a hotkey
-- (they only ever "switch to / open", never close windows).
pcall(dofile, home .. "/.config/hypr-sm/binds.lua")

-- ==================================================
-- SCRATCHPADS
-- ==================================================

hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- ==================================================
-- SCREENSHOTS
-- ==================================================

hl.bind("Print",                hl.dsp.exec_cmd(home .. "/.local/bin/screenshot-simple area-clip"))
hl.bind("SUPER + Print",        hl.dsp.exec_cmd(home .. "/.local/bin/screenshot-simple area-edit"))
hl.bind("SHIFT + Print",        hl.dsp.exec_cmd(home .. "/.local/bin/screenshot-simple area-file"))
hl.bind("CTRL + Print",         hl.dsp.exec_cmd(home .. "/.local/bin/screenshot-simple full-clip"))
hl.bind("CTRL + SHIFT + Print", hl.dsp.exec_cmd(home .. "/.local/bin/screenshot-simple full-file"))

-- ==================================================
-- RECORDING
-- ==================================================

hl.bind(mainMod .. " + F9",              hl.dsp.exec_cmd(home .. "/.config/ags/scripts/start-recording-window.sh"))
hl.bind(mainMod .. " + SHIFT + F9",     hl.dsp.exec_cmd(home .. "/.config/ags/scripts/start-recording-area.sh"))
hl.bind(mainMod .. " + CTRL + F9",      hl.dsp.exec_cmd(home .. "/.config/ags/scripts/start-recording-all.sh"))
hl.bind(mainMod .. " + F10",            hl.dsp.exec_cmd(home .. "/.config/ags/scripts/stop-recording.sh"))

-- ==================================================
-- CLIPBOARD
-- ==================================================

hl.bind(mainMod .. " + V", hl.dsp.exec_cmd(home .. "/.config/hypr/clipboard-pick.sh"))

-- ==================================================
-- MOUSE
-- ==================================================

hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind("mouse:276",               hl.dsp.window.drag(),   { mouse = true })

-- ==================================================
-- HELP
-- ==================================================

-- Help: NOT on SUPER+SHIFT+H — collides with the SUPER+SHIFT+h window-swap bind.
hl.bind(mainMod .. " + slash", hl.dsp.exec_cmd(home .. "/.config/hypr/show-binds.sh"))
