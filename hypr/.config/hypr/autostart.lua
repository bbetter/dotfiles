-- ============================
-- AUTOSTART
-- ============================
--
-- Long-running helpers are systemd user units, so they restart on failure, log to
-- the journal (`journalctl --user -u 'hypr-*'`) and start in a defined order.
-- Units: ./systemd/*  (linked into ~/.config/systemd/user by install.sh).
--   status : systemctl --user status hyprland-session.target 'hypr-*'
--   restart: systemctl --user restart hypr-ags   (AGS, e.g. after editing widgets)
-- The packaged swaync / hypridle / vicinae / hyprpolkitagent units are reused; the
-- rest are ours.

local home = os.getenv("HOME")

hl.on("hyprland.start", function()
    -- Hand this session's environment (WAYLAND_DISPLAY, HYPRLAND_INSTANCE_SIGNATURE,
    -- PATH and the hl.env() values from env.lua) to systemd and D-Bus, then (re)start
    -- the session target. "restart", not "start": after a Hyprland crash the old
    -- services would otherwise keep a dead compositor's socket. The four packaged
    -- units are not PartOf our target, so they are listed explicitly.
    hl.exec_cmd([[sh -c 'dbus-update-activation-environment --systemd --all;
        systemctl --user restart hyprland-session.target swaync.service hypridle.service vicinae.service hyprpolkitagent.service']])

    -- we-layerd replaces `wall` (see ~/.config/we-layerd/config.toml): the daemon runs the
    -- "Main" shuffle playlist (15 min per wallpaper) in clone mode, so every monitor shows
    -- the same wallpaper. Not a unit on purpose, same as before: a unit would be stopped
    -- whenever the session target restarts.
    hl.exec_cmd("pgrep -x we-layerd >/dev/null || " .. home .. "/.local/bin/we-layerd run")
end)
