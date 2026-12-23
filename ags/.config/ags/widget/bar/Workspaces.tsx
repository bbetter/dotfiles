import Hyprland from "gi://AstalHyprland"
import { Gtk, Gdk } from "ags/gtk4"
import GLib from "gi://GLib"
import GObject from "gi://GObject"
import Gio from "gi://Gio"
import GioUnix from "gi://GioUnix"
import { execAsync } from "ags/process"

// Plain snapshot of `hyprctl -j clients`. AstalHyprland's client objects do not
// refresh x/width when scrolling moves the strip, so the strip logic reads this.
type Snap = {
  address: string
  class: string
  wsId: number
  x: number
  width: number
  floating: boolean
  focusHistoryId: number
}

// Drag debug log — set AGS_WS_DEBUG=1 then `tail -f /tmp/ags-ws.log`.
const WS_LOG = "/tmp/ags-ws.log"
const WS_DEBUG = !!GLib.getenv("AGS_WS_DEBUG")
function wsLog(msg: string) {
  if (!WS_DEBUG) return
  try {
    const f = Gio.File.new_for_path(WS_LOG)
    const s = f.query_exists(null)
      ? f.append_to(Gio.FileCreateFlags.NONE, null)
      : f.create(Gio.FileCreateFlags.NONE, null)
    s.write_all(new TextEncoder().encode(`${new Date().toISOString().slice(11, 23)}  ${msg}\n`), null)
    s.close(null)
  } catch {
    /* ignore */
  }
}

// class substring -> themed icon name
const ICON_MAP: Array<[string, string]> = [
  ["firefox", "firefox"],
  ["code", "visual-studio-code"],
  ["telegram", "telegram"],
  ["spotify", "spotify"],
  ["terminal", "terminal"],
  ["foot", "terminal"],
  ["kitty", "terminal"],
  ["ghostty", "terminal"],
]

function iconName(cls: string): string {
  const l = cls.toLowerCase()
  for (const [k, v] of ICON_MAP) if (l.includes(k)) return v
  return l
}

// Real app icon from the desktop entry. Window classes often don't match an icon
// name (Paseo's is an AppImage path, Obsidian's class is md.obsidian.Obsidian,
// Telegram is org.telegram.desktop), so look the app up instead of guessing.
// gjs moved DesktopAppInfo to GioUnix; touching Gio.DesktopAppInfo throws and
// used to kill the whole bar update, so this stays on GioUnix and never throws.
let desktopApps: GioUnix.DesktopAppInfo[] | null = null
const gIconCache = new Map<string, Gio.Icon | null>()
function resolveAppIcon(cls: string): Gio.Icon | null {
  const l = cls.toLowerCase()
  if (gIconCache.has(l)) return gIconCache.get(l)!
  try {
    if (!desktopApps) {
      desktopApps = Gio.AppInfo.get_all().filter(
        a => a instanceof GioUnix.DesktopAppInfo,
      ) as GioUnix.DesktopAppInfo[]
    }
    const idOf = (a: GioUnix.DesktopAppInfo) => (a.get_id() ?? "").replace(/\.desktop$/, "").toLowerCase()
    const last = l.split(".").pop() ?? l
    const hit =
      desktopApps.find(a => (a.get_startup_wm_class() ?? "").toLowerCase() === l) ??
      desktopApps.find(a => idOf(a) === l) ??
      desktopApps.find(a => idOf(a) === last) ??
      desktopApps.find(a => idOf(a).endsWith(`.${last}`))
    const icon = hit?.get_icon() ?? null
    gIconCache.set(l, icon)
    return icon
  } catch {
    return null
  }
}

function normAddr(a?: string | null): string | null {
  if (!a) return null
  return a.startsWith("0x") ? a : `0x${a}`
}

// Scrolling layout: a tiled window lying fully left or right of this monitor is
// "off-screen" (it is on the strip, just not in view). Floating windows never are.
type Side = "left" | "right"
type Geo = { x: number; width: number }
function offscreenSide(c: { x: number; width: number; floating: boolean }, mon?: Geo): Side | null {
  if (!mon || c.floating) return null
  if (c.x + c.width <= mon.x) return "left"
  if (c.x >= mon.x + mon.width) return "right"
  return null
}


export function Workspaces({ gdkmonitor }: { gdkmonitor: Gdk.Monitor }) {
  const hypr = Hyprland.get_default()
  if (!hypr) return (<box class="workspaces" />) as Gtk.Box

  const connector = gdkmonitor.get_connector() ?? ""
  const RANGE = connector === "DP-2" ? [1, 2, 3, 4, 5] : [6, 7, 8, 9, 10]

  const box = (<box spacing={4} class="workspaces" />) as Gtk.Box
  const buttons = new Map<number, Gtk.Button>()
  const iconBoxes = new Map<number, Gtk.Box>()

  let snap: Snap[] = []
  let refreshing = false
  const refreshClients = () => {
    if (refreshing) return
    refreshing = true
    execAsync(["hyprctl", "-j", "clients"])
      .then(out => {
        snap = (JSON.parse(out) as any[]).map(c => ({
          address: normAddr(c.address) ?? "",
          class: c.class ?? "",
          wsId: c.workspace?.id ?? -1,
          x: c.at?.[0] ?? 0,
          width: c.size?.[0] ?? 0,
          floating: !!c.floating,
          focusHistoryId: c.focusHistoryID ?? Infinity,
        }))
        update()
      })
      .catch(() => {
        /* hyprctl hiccup: keep the last snapshot */
      })
      .finally(() => {
        refreshing = false
      })
  }

  const monActiveWsId = (): number => {
    const m = hypr.get_monitors().find(mon => mon.name === connector)
    return m?.activeWorkspace?.id ?? -1
  }

  const monGeom = (): Geo | undefined => {
    const m = hypr.get_monitors().find(mon => mon.name === connector)
    return m ? { x: m.x, width: m.width } : undefined
  }

  const freeSlot = (existing: number[]): number | undefined =>
    RANGE.find(i => !existing.includes(i))

  const onThisMonitor = (): number[] =>
    hypr
      .get_workspaces()
      .filter(ws => ws.id > 0 && ws.monitor && ws.monitor.name === connector)
      .map(ws => ws.id)

  const focusWorkspace = (id: number) => {
    try {
      GLib.spawn_command_line_async(`hyprctl -q dispatch 'hl.dsp.focus({ workspace = ${id} })'`)
    } catch {
      /* ignore */
    }
  }

  const dispatchMove = (addr: string, wsId: number) => {
    try {
      // `window = "address:0x…"` targets a specific window; an `address` key is
      // silently ignored (it would move the *active* window instead).
      GLib.spawn_command_line_async(
        // No `follow = false`: like SUPER+SHIFT+N, the view switches to the target workspace.
        `hyprctl -q dispatch 'hl.dsp.window.move({ window = "address:${addr}", workspace = ${wsId} })'`,
      )
    } catch {
      /* ignore */
    }
  }

  // Group move: the icon represents every window of that class on that
  // workspace (main window + its dialogs / image viewers), so drag them all.
  const moveToWorkspace = (wsId: number, repAddr: string) => {
    const rep = hypr.get_clients().find(c => normAddr(c.address) === repAddr)
    const group =
      rep?.class && rep.workspace
        ? hypr.get_clients().filter(c => c.class === rep.class && c.workspace?.id === rep.workspace.id)
        : rep
          ? [rep]
          : []

    wsLog(`  -> MOVE ${rep?.class ?? "?"} x${group.length}  fromWs=${rep?.workspace?.id ?? "?"} toWs=${wsId}`)
    for (const c of group) {
      const a = normAddr(c.address)
      if (a) dispatchMove(a, wsId)
    }
    if (group.length === 0 && repAddr) dispatchMove(repAddr, wsId)

    // notify::clients/workspaces lands slightly after; nudge a few times.
    for (const delay of [40, 160, 360]) {
      GLib.timeout_add(GLib.PRIORITY_DEFAULT, delay, () => {
        update()
        return false
      })
    }
  }

  // ── icons (native Gtk.DragSource) ────────────────────────────────────────
  const stringContent = (s: string) => {
    const v = new GObject.Value()
    v.init(GObject.TYPE_STRING)
    v.set_string(s)
    return Gdk.ContentProvider.new_for_value(v)
  }

  const dragIcon = (cls: string): Gdk.Paintable | null => {
    try {
      const disp = Gdk.Display.get_default()
      if (!disp) return null
      const theme = Gtk.IconTheme.get_for_display(disp)
      const gi = steamIconFor(cls) ?? resolveAppIcon(cls)
      if (gi) return theme.lookup_by_gicon(gi, 24, 1, Gtk.TextDirection.NONE, 0)
      return theme.lookup_icon(iconName(cls), null, 24, 1, Gtk.TextDirection.NONE, 0)
    } catch {
      return null
    }
  }

  // Steam games (WM_CLASS steam_app_<id>) have no desktop entry; show Steam's.
  const steamIconFor = (cls: string): Gio.Icon | null =>
    cls.startsWith("steam_app_") ? Gio.ThemedIcon.new("steam") : null

  // Icon image: desktop-entry icon first, then a themed name, then a generic one.
  const appImage = (cls: string): Gtk.Image => {
    const gi = steamIconFor(cls) ?? resolveAppIcon(cls)
    if (gi) return new Gtk.Image({ gicon: gi, pixelSize: 18 })
    const name = iconName(cls)
    const disp = Gdk.Display.get_default()
    const hasTheme = disp ? Gtk.IconTheme.get_for_display(disp).has_icon(name) : false
    return new Gtk.Image({ iconName: hasTheme ? name : "application-x-executable", pixelSize: 18 })
  }

  // One icon per app class on a workspace; `addrs` is every window of that
  // class there. Drag = move the whole group (see moveToWorkspace).
  const createIcon = (
    cls: string,
    addrs: string[],
    fromWs: number,
    state: { focused: boolean; hidden: Side | "both" | null; shown: boolean },
  ) => {
    const img = appImage(cls)
    img.add_css_class("workspace-icon")

    // The slot carries the state (underline / dim), same language as the
    // workspace underline above it.
    // Vertical: icon on top, focus dot underneath.
    const slot = new Gtk.Box({ orientation: Gtk.Orientation.VERTICAL })
    slot.add_css_class("app-slot")
    // Levels 2 and 3 only mean something on the workspace this monitor is showing.
    if (state.shown && !state.hidden) slot.add_css_class("visible")
    if (state.shown && state.focused) slot.add_css_class("focused")
    if (state.hidden) slot.add_css_class("offscreen")
    if (state.hidden === "left" || state.hidden === "right") slot.add_css_class(`offscreen-${state.hidden}`)
    if (state.hidden) slot.set_tooltip_text(`${cls}: off-screen ${state.hidden === "both" ? "both sides" : state.hidden}`)

    let content: Gtk.Widget = img
    if (addrs.length > 1) {
      const ov = new Gtk.Overlay()
      ov.set_child(img)
      const badge = new Gtk.Label({ label: `${addrs.length}` })
      badge.add_css_class("workspace-icon-count")
      badge.set_halign(Gtk.Align.END)
      badge.set_valign(Gtk.Align.START)
      ov.add_overlay(badge)
      content = ov
    }
    slot.append(content)

    const rep = addrs[0]
    if (rep) {
      const src = new Gtk.DragSource({ actions: Gdk.DragAction.MOVE })
      src.connect("prepare", () => stringContent(rep))
      src.connect("drag-begin", () => {
        const p = dragIcon(cls)
        if (p) src.set_icon(p, 12, 12)
        slot.add_css_class("dragging")
        wsLog(`ICON drag-begin  grabbed=${cls} x${addrs.length} rep=${rep} fromWs=${fromWs}`)
      })
      src.connect("drag-end", () => slot.remove_css_class("dragging"))
      src.connect("drag-cancel", () => {
        slot.remove_css_class("dragging")
        return false
      })
      slot.add_controller(src)
    }
    return slot
  }

  // ── drop target on a workspace button / the "+" ─────────────────────────
  const attachDrop = (widget: Gtk.Widget, resolveWsId: () => number | null) => {
    const dt = Gtk.DropTarget.new(GObject.TYPE_STRING, Gdk.DragAction.MOVE)
    dt.connect("enter", () => {
      widget.add_css_class("drop-target")
      box.add_css_class("hover")
      return Gdk.DragAction.MOVE
    })
    dt.connect("leave", () => {
      widget.remove_css_class("drop-target")
      box.remove_css_class("hover")
    })
    dt.connect("drop", (_dt: any, value: string) => {
      widget.remove_css_class("drop-target")
      box.remove_css_class("hover")
      const wsId = resolveWsId()
      const addr = normAddr(value)
      wsLog(`ICON drop        value=${value}  targetWs=${wsId ?? "none"}`)
      if (wsId != null && addr) moveToWorkspace(wsId, addr)
      return true
    })
    widget.add_controller(dt)
  }

  const updateIcons = (id: number) => {
    const iconBox = iconBoxes.get(id)
    if (!iconBox) return
    let child = iconBox.get_first_child()
    while (child) {
      const next = child.get_next_sibling()
      iconBox.remove(child)
      child = next
    }
    const mon = monGeom()
    // The workspace this monitor is currently showing; the others are off the screen entirely.
    const shown = id === monActiveWsId()
    // Strip order: tiled windows left→right by x, floating ones after them.
    // Hyprland's own client list order is not spatial, so sort explicitly.
    const onWs = snap
      .filter(c => c.wsId === id && c.class && c.address)
      .sort((a, b) => Number(a.floating) - Number(b.floating) || a.x - b.x)
    // "Active" window of THIS workspace = most recently focused one here
    // (focus-history-id 0 is the newest). The global focused client may be on
    // the other monitor, which would leave this bar with no highlight at all.
    let activeAddr: string | null = null
    let bestHist = Infinity
    for (const c of onWs) {
      if (c.focusHistoryId < bestHist) {
        bestHist = c.focusHistoryId
        activeAddr = normAddr(c.address)
      }
    }
    const byClass = new Map<string, { addrs: string[]; sides: (Side | null)[]; focused: boolean }>()
    for (const c of onWs) {
      const a = normAddr(c.address)!
      const side = shown ? offscreenSide(c, mon) : null
      const entry = byClass.get(c.class) ?? { addrs: [], sides: [], focused: false }
      entry.addrs.push(a)
      entry.sides.push(side)
      if (shown && a === activeAddr) entry.focused = true
      byClass.set(c.class, entry)
    }
    for (const [cls, e] of byClass) {
      // "hidden" = every window of this app is off-screen; then say which side.
      let hidden: Side | "both" | null = null
      if (e.sides.every(s => s !== null)) {
        const allLeft = e.sides.every(s => s === "left")
        const allRight = e.sides.every(s => s === "right")
        hidden = allLeft ? "left" : allRight ? "right" : "both"
      }
      iconBox.append(createIcon(cls, e.addrs, id, { focused: e.focused, hidden, shown }))
    }
  }

  // ── the "+" button (spill onto a fresh workspace) ───────────────────────
  const plusBtn = (
    <button
      class="workspace-plus"
      visible={false}
      onClicked={() => {
        const next = freeSlot(onThisMonitor())
        const addr = normAddr(hypr.get_focused_client()?.address)
        if (next != null && addr) moveToWorkspace(next, addr)
      }}
    >
      <label label="+" />
    </button>
  ) as Gtk.Button
  attachDrop(plusBtn, () => freeSlot(onThisMonitor()) ?? null)

  // ── main render ────────────────────────────────────────────────────────
  const update = () => {
    const activeId = hypr.focusedWorkspace?.id ?? -1
    const ids = onThisMonitor().sort((a, b) => a - b)
    if (activeId > 0 && !ids.includes(activeId) && RANGE.includes(activeId)) {
      ids.push(activeId)
      ids.sort((a, b) => a - b)
    }

    let changed = false
    for (const [id, btn] of buttons) {
      if (!ids.includes(id)) {
        box.remove(btn)
        buttons.delete(id)
        iconBoxes.delete(id)
        changed = true
      }
    }

    for (const id of ids) {
      if (!buttons.has(id)) {
        // Plain constructors, not JSX — update() runs outside a component
        // tracking context (timers / signal handlers).
        // No spacing: adjacent on-screen slots must touch so the bracket is one line.
        const iconBox = new Gtk.Box({ spacing: 0 })
        const inner = new Gtk.Box({ spacing: 6 })
        inner.append(new Gtk.Label({ label: id === 10 ? "0" : `${id}` }))
        inner.append(iconBox)
        // "◀2" / "3▶": scrolling columns parked off-screen on that side.

        const btn = new Gtk.Button()
        btn.add_css_class("workspace-btn")
        btn.set_child(inner)
        btn.connect("clicked", () => focusWorkspace(id))
        attachDrop(btn, () => id)

        buttons.set(id, btn)
        iconBoxes.set(id, iconBox)
        changed = true
      }

      const btn = buttons.get(id)!
      btn[id === activeId ? "add_css_class" : "remove_css_class"]("active")
      const occupied = snap.some(c => c.wsId === id)
      btn[occupied ? "add_css_class" : "remove_css_class"]("occupied")
      updateIcons(id)
    }

    // Re-order the box if the id sequence or membership changed.
    const domIds: number[] = []
    for (let c = box.get_first_child(); c; c = c.get_next_sibling()) {
      for (const [id, btn] of buttons) if (btn === c) domIds.push(id)
    }
    if (
      changed ||
      domIds.length !== ids.length ||
      domIds.some((id, i) => id !== ids[i]) ||
      plusBtn.get_parent() !== box
    ) {
      for (let c = box.get_first_child(); c; ) {
        const next = c.get_next_sibling()
        box.remove(c)
        c = next
      }
      for (const id of ids) box.append(buttons.get(id)!)
      box.append(plusBtn)
    }

    plusBtn.set_visible(freeSlot(ids) != null)
  }

  update()
  refreshClients()
  // Signals are only triggers; the data always comes from a fresh `hyprctl` read,
  // because scrolling moves windows without firing any AstalHyprland signal.
  hypr.connect("notify::focused-workspace", refreshClients)
  hypr.connect("notify::workspaces", refreshClients)
  hypr.connect("notify::clients", refreshClients)
  hypr.connect("notify::focused-client", refreshClients)
  GLib.timeout_add(GLib.PRIORITY_DEFAULT, 1000, () => {
    refreshClients()
    return GLib.SOURCE_CONTINUE
  })

  return box
}
