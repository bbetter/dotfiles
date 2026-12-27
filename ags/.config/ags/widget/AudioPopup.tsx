import { Gtk, Gdk, Astal } from "ags/gtk4"
import AstalWp from "gi://AstalWp"
import { createPopup, PopupHandle } from "./BasePopup"
import { headsetModes, HeadsetMode } from "./utils/headsetMode"

// ─────────────────────────────────────────────────────────────────────────────
// Volume slider section — imperative (Gtk.Scale + Gtk.Adjustment)
// ─────────────────────────────────────────────────────────────────────────────

interface SliderSection {
    widget: Gtk.Box
    bind(endpoint: AstalWp.Endpoint | null): void
}

function makeSliderSection(label: string): SliderSection {
    let _endpoint: AstalWp.Endpoint | null = null
    let _volumeSignal = 0
    let _muteSignal = 0
    let _updating = false

    const adj = new Gtk.Adjustment({ lower: 0, upper: 1.5, step_increment: 0.05, page_increment: 0.1 })
    const box = new Gtk.Box({ orientation: Gtk.Orientation.VERTICAL, spacing: 6 })
    box.add_css_class("audio-section")

    const header = new Gtk.Box({ spacing: 8 })
    const sectionLabel = new Gtk.Label({ halign: Gtk.Align.START, hexpand: true })
    sectionLabel.set_label(label)
    sectionLabel.add_css_class("audio-section-label")

    const volPct = new Gtk.Label({ halign: Gtk.Align.END })
    volPct.add_css_class("audio-vol-pct")

    const muteBtn = new Gtk.Button()
    muteBtn.add_css_class("audio-mute-btn")

    header.append(sectionLabel)
    header.append(volPct)
    header.append(muteBtn)

    const deviceName = new Gtk.Label({ halign: Gtk.Align.START, ellipsize: 3 })
    deviceName.add_css_class("audio-device-name")

    const slider = new Gtk.Scale({ orientation: Gtk.Orientation.HORIZONTAL, adjustment: adj })
    slider.set_hexpand(true)
    slider.set_draw_value(false)
    slider.add_css_class("audio-slider")

    box.append(header)
    box.append(deviceName)
    box.append(slider)

    function updateUI() {
        if (!_endpoint) return
        const vol = _endpoint.get_volume()
        const muted = _endpoint.get_mute()
        const desc = _endpoint.get_description() ?? _endpoint.get_name() ?? "Unknown"
        const icon = _endpoint.get_volume_icon()

        _updating = true
        adj.set_value(vol)
        _updating = false

        volPct.set_label(`${Math.round(vol * 100)}%`)
        muteBtn.set_label(muted ? "󰝟" : icon?.includes("low") ? "󰕿" : icon?.includes("medium") ? "󰖀" : "󰕾")
        if (muted) muteBtn.add_css_class("audio-mute-btn-active")
        else muteBtn.remove_css_class("audio-mute-btn-active")
        deviceName.set_label(desc)
    }

    adj.connect("value-changed", () => {
        if (_updating || !_endpoint) return
        _endpoint.set_volume(adj.get_value())
    })

    muteBtn.connect("clicked", () => {
        if (!_endpoint) return
        _endpoint.set_mute(!_endpoint.get_mute())
    })

    return {
        widget: box,
        bind(ep) {
            if (_endpoint && _volumeSignal) _endpoint.disconnect(_volumeSignal)
            if (_endpoint && _muteSignal) _endpoint.disconnect(_muteSignal)
            _endpoint = ep
            if (!ep) {
                deviceName.set_label("No device")
                volPct.set_label("—")
                muteBtn.set_label("󰝟")
                return
            }
            _volumeSignal = ep.connect("notify::volume", updateUI)
            _muteSignal = ep.connect("notify::mute", updateUI)
            updateUI()
        },
    }
}

// Headset rows get a dongle/cable tag, since both entries share one description.
function rowLabel(ep: AstalWp.Endpoint, modes: Map<number, HeadsetMode>): string {
    const base = ep.get_description() ?? ep.get_name() ?? "Unknown"
    const mode = modes.get(ep.get_serial())
    if (!mode) return base
    return `${base} · ${mode === "dongle" ? "Dongle" : "Cable"}`
}

function buildDeviceRows(
    endpoints: AstalWp.Endpoint[],
    modes: Map<number, HeadsetMode>,
    container: Gtk.Box,
    onSelect: (ep: AstalWp.Endpoint) => void,
) {
    let child = container.get_first_child()
    while (child) {
        const next = child.get_next_sibling()
        container.remove(child)
        child = next
    }
    if (endpoints.length <= 1) {
        container.set_visible(false)
        return
    }
    container.set_visible(true)
    for (const ep of endpoints) {
        const btn = new Gtk.Button()
        btn.add_css_class("audio-device-row")
        if (ep.get_is_default()) btn.add_css_class("audio-device-row-active")
        const row = new Gtk.Box({ spacing: 6 })
        const icon = new Gtk.Label()
        icon.set_label(ep.get_is_default() ? "▶" : " ")
        icon.add_css_class("audio-device-row-icon")
        const name = new Gtk.Label({ halign: Gtk.Align.START, hexpand: true, ellipsize: 3 })
        name.set_label(rowLabel(ep, modes))
        name.add_css_class("audio-device-row-name")
        row.append(icon)
        row.append(name)
        btn.set_child(row)
        btn.connect("clicked", () => onSelect(ep))
        container.append(btn)
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// Per-app stream rows (playing applications) — volume + mute, no mixer app needed
// ─────────────────────────────────────────────────────────────────────────────

interface StreamRow {
    widget: Gtk.Box
    dispose(): void
}

function makeStreamRow(stream: AstalWp.Stream): StreamRow {
    const adj = new Gtk.Adjustment({ lower: 0, upper: 1.5, step_increment: 0.05, page_increment: 0.1 })
    const box = new Gtk.Box({ orientation: Gtk.Orientation.VERTICAL, spacing: 4 })
    box.add_css_class("audio-app-row")

    const header = new Gtk.Box({ spacing: 8 })
    const appName = new Gtk.Label({ halign: Gtk.Align.START, hexpand: true, ellipsize: 3 })
    appName.add_css_class("audio-device-row-name")

    const volPct = new Gtk.Label({ halign: Gtk.Align.END })
    volPct.add_css_class("audio-vol-pct")

    const muteBtn = new Gtk.Button()
    muteBtn.add_css_class("audio-mute-btn")

    header.append(appName)
    header.append(volPct)
    header.append(muteBtn)

    const slider = new Gtk.Scale({ orientation: Gtk.Orientation.HORIZONTAL, adjustment: adj })
    slider.set_hexpand(true)
    slider.set_draw_value(false)
    slider.add_css_class("audio-slider")

    box.append(header)
    box.append(slider)

    let _updating = false
    function updateUI() {
        const vol = stream.get_volume()
        const muted = stream.get_mute()

        _updating = true
        adj.set_value(vol)
        _updating = false

        appName.set_label(stream.get_description() ?? stream.get_name() ?? "App")
        volPct.set_label(`${Math.round(vol * 100)}%`)
        muteBtn.set_label(muted ? "󰝟" : "󰕾")
        if (muted) muteBtn.add_css_class("audio-mute-btn-active")
        else muteBtn.remove_css_class("audio-mute-btn-active")
    }

    adj.connect("value-changed", () => {
        if (_updating) return
        stream.set_volume(adj.get_value())
    })

    muteBtn.connect("clicked", () => {
        stream.set_mute(!stream.get_mute())
    })

    const volSig = stream.connect("notify::volume", updateUI)
    const muteSig = stream.connect("notify::mute", updateUI)
    updateUI()

    return {
        widget: box,
        dispose() {
            stream.disconnect(volSig)
            stream.disconnect(muteSig)
        },
    }
}

const _handles = new Map<Gdk.Monitor, PopupHandle>()

export function toggleAudioPopup(sourceWidget?: Gtk.Widget) {
    const root = sourceWidget?.get_root() as any
    const monitor = root?.gdkmonitor || root?.monitor
    if (!monitor) return
    const handle = _handles.get(monitor)
    if (handle) handle.toggle(sourceWidget)
}

export function AudioPopup(gdkmonitor: Gdk.Monitor) {
    const monitorName = gdkmonitor.get_connector() ?? "default"
    const wp = AstalWp.get_default()
    const audio = wp?.get_audio() ?? null

    const outSection = makeSliderSection("OUTPUT")
    const inSection = makeSliderSection("INPUT")
    const outDevices = new Gtk.Box({ orientation: Gtk.Orientation.VERTICAL, spacing: 3 })
    outDevices.add_css_class("audio-device-list")
    const inDevices = new Gtk.Box({ orientation: Gtk.Orientation.VERTICAL, spacing: 3 })
    inDevices.add_css_class("audio-device-list")

    const appsBox = new Gtk.Box({ orientation: Gtk.Orientation.VERTICAL, spacing: 8 })
    appsBox.add_css_class("audio-app-list")
    const appsSection = (
        <box orientation={1} spacing={10} visible={false}>
            {appsBox}
            <box class="audio-popup-divider" />
        </box>
    ) as Gtk.Box
    let appRows: StreamRow[] = []

    function refreshApps() {
        for (const row of appRows) row.dispose()
        appRows = []
        let child = appsBox.get_first_child()
        while (child) {
            const next = child.get_next_sibling()
            appsBox.remove(child)
            child = next
        }
        const streams = audio?.get_streams() ?? []
        appsSection.set_visible(streams.length > 0)
        for (const stream of streams) {
            const row = makeStreamRow(stream)
            appRows.push(row)
            appsBox.append(row.widget)
        }
    }

    function refreshSpeakers() {
        const spk = audio?.get_default_speaker() ?? null
        outSection.bind(spk)
        const all = audio?.get_speakers() ?? []
        buildDeviceRows(all, headsetModes("sinks"), outDevices, ep => { ep.set_is_default(true) })
    }

    function refreshMics() {
        const mic = audio?.get_default_microphone() ?? null
        inSection.bind(mic)
        const all = audio?.get_microphones() ?? []
        buildDeviceRows(all, headsetModes("sources"), inDevices, ep => { ep.set_is_default(true) })
    }

    if (audio) {
        audio.connect("speaker-added", refreshSpeakers)
        audio.connect("speaker-removed", refreshSpeakers)
        audio.connect("microphone-added", refreshMics)
        audio.connect("microphone-removed", refreshMics)
        audio.connect("notify::default-speaker", refreshSpeakers)
        audio.connect("notify::default-microphone", refreshMics)
    }
    if (audio) {
        audio.connect("stream-added", refreshApps)
        audio.connect("stream-removed", refreshApps)
    }
    refreshSpeakers()
    refreshMics()
    refreshApps()

    const content = (
        <box orientation={1} spacing={10}>
            <label label="AUDIO" class="audio-popup-title" halign={Gtk.Align.START} />
            {appsSection}
            {outSection.widget}
            {outDevices}
            <box class="audio-popup-divider" />
            {inSection.widget}
            {inDevices}
        </box>
    ) as Gtk.Widget

    const handle = createPopup({
        name: `audio-popup-${monitorName}`,
        className: "AudioPopup",
        baseClassName: "audio-popup",
        gdkmonitor,
        anchor: Astal.WindowAnchor.TOP | Astal.WindowAnchor.RIGHT,
        defaultWidth: 340,
        child: content
    })

    _handles.set(gdkmonitor, handle)
    return handle.window
}
