-- ============================
-- WORKSPACE CONFIGURATION
-- ============================

-- All regular workspaces use the scrolling layout (switched 2026-12-23).
-- To go back to dwindle for a workspace, drop its `layout` field.

-- Bind workspaces to monitors
hl.workspace_rule({ workspace = "1",  monitor = "DP-2",     default = true, layout = "scrolling" })
hl.workspace_rule({ workspace = "2",  monitor = "DP-2",                     layout = "scrolling" })
hl.workspace_rule({ workspace = "3",  monitor = "DP-2",                     layout = "scrolling" })
hl.workspace_rule({ workspace = "4",  monitor = "DP-2",                     layout = "scrolling" })
hl.workspace_rule({ workspace = "5",  monitor = "DP-2",                     layout = "scrolling" })

hl.workspace_rule({ workspace = "6",  monitor = "HDMI-A-1", default = true, layout = "scrolling" })
hl.workspace_rule({ workspace = "7",  monitor = "HDMI-A-1",                 layout = "scrolling" })
hl.workspace_rule({ workspace = "8",  monitor = "HDMI-A-1",                 layout = "scrolling" })
hl.workspace_rule({ workspace = "9",  monitor = "HDMI-A-1",                 layout = "scrolling" })
hl.workspace_rule({ workspace = "10", monitor = "HDMI-A-1",                 layout = "scrolling" })

-- kitty is not installed; terminal is ghostty (binds.lua).
hl.workspace_rule({ workspace = "special:magic",  on_created_empty = "ghostty" })
hl.workspace_rule({ workspace = "special:logcat", on_created_empty = "ghostty" })
