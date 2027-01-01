import { execAsync } from "ags/process"
import { Gtk } from "ags/gtk4"
import { onSidebarOpen } from "./state"

// RustingStrata runs as a user unit that keeps the model in VRAM while it is
// up. Stopping the unit exits the process and frees VRAM; starting it reloads
// the model (ExecStart in ~/.config/systemd/user/rustingstrata.service).
const UNIT = "rustingstrata.service"

const ICON_LOADED = "󰚩"
const ICON_UNLOADED = "󰒲"

export function SidebarLlm() {
  const icon = new Gtk.Label({ label: ICON_UNLOADED })
  const status = new Gtk.Label({ label: "LLM: …" })

  // Full-width pill, same look as the toggle row above it.
  const btn = (
    <button class="sidebar-toggle-pill" hexpand tooltipText="Qwen4 (RustingStrata)">
      <box spacing={8} halign={Gtk.Align.CENTER}>
        {icon}
        {status}
      </box>
    </button>
  ) as Gtk.Button

  let loaded = false
  const apply = (v: boolean) => {
    loaded = v
    icon.label = v ? ICON_LOADED : ICON_UNLOADED
    status.label = v ? "LLM у VRAM" : "LLM вивантажено"
    btn.tooltipText = v ? "Вивантажити модель (stop)" : "Завантажити модель (start)"
    if (v) btn.add_css_class("active")
    else btn.remove_css_class("active")
  }

  const refresh = () =>
    execAsync(["systemctl", "--user", "is-active", UNIT])
      .then(o => apply(o.trim() === "active"))
      .catch(() => apply(false))

  btn.connect("clicked", () => {
    const action = loaded ? "stop" : "start"
    btn.sensitive = false
    status.label = action === "stop" ? "вивантажую…" : "завантажую…"
    execAsync(["systemctl", "--user", action, UNIT])
      .catch(() => {})
      .finally(() => {
        btn.sensitive = true
        refresh()
      })
  })

  refresh()
  onSidebarOpen(refresh)

  const row = (
    <box spacing={8} homogeneous class="sidebar-toggle-row">
      {btn}
    </box>
  ) as Gtk.Box

  return row
}
