-- kiln's desktop: Noctalia in place of Omarchy's shell, Vicinae as the
-- launcher and clipboard, Ghostty as the terminal, Luciole as the file manager. Omarchy's own bindings that
-- call its shell are rebound to the replacements; everything else stays
-- Omarchy's. Omarchy's Hyprland defaults load this file (the Containerfile).

local function rebind(keys, description, command, options)
  hl.unbind(keys)
  o.bind(keys, description, command, options)
end

o.exec_on_start(o.launch("vicinae server"))

rebind("SUPER + SPACE", "Launcher", "vicinae toggle")
rebind("SUPER + CTRL + V", "Clipboard manager", "vicinae vicinae://launch/clipboard/history")
rebind("SUPER + ALT + SPACE", "Control center", "noctalia msg panel-toggle control-center")
rebind("SUPER + ESCAPE", "System menu", "noctalia msg panel-toggle session")
rebind("SUPER + CTRL + L", "Lock system", "loginctl lock-session")
rebind("SUPER + RETURN", "Terminal", o.launch("ghostty"))
rebind("SUPER + SHIFT + F", "File manager", o.launch("luciole"))
rebind("SUPER + ALT + SHIFT + F", "File manager (cwd)", 'uwsm-app -- luciole "$(omarchy-cmd-terminal-cwd)"')
-- Luciole's file chooser is a dialog, like the portal's GTK one.
o.window({ class = "^dev\\.noctalia\\.luciole-chooser$" }, { tag = "+floating-window" })

rebind("SUPER + comma", "Dismiss notifications", "noctalia msg notification-clear-active")
rebind("SUPER + SHIFT + comma", "Dismiss all notifications", "noctalia msg notification-clear-active")
rebind("SUPER + SHIFT + ALT + comma", "Notification history", "noctalia msg panel-toggle control-center")

-- The rest of Omarchy's bindings that call its shell: the nearest Noctalia
-- panel or action, or nothing where Noctalia has no counterpart.
rebind("SUPER + SHIFT + code:201", "Launcher", "vicinae toggle")
rebind("XF86PowerOff", "System menu", "noctalia msg panel-toggle session", { locked = true })
rebind("SUPER + CTRL + E", "Emojis", "noctalia msg panel-toggle launcher /emo")
rebind("SUPER + CTRL + C", "Screenshot a region", "noctalia msg screenshot-region")
rebind("ALT + PRINT", "Screenrecording", "omarchy-capture-screenrecording --stop-recording || omarchy-capture-screenrecording")
rebind("SUPER + CTRL + SPACE", "Wallpaper", "noctalia msg panel-toggle wallpaper")
rebind("SUPER + SHIFT + CTRL + SPACE", "Light or dark", "noctalia msg theme-mode-toggle")
rebind("SUPER + ALT + comma", "Invoke last notification", "noctalia msg notification-invoke-latest")
rebind("SUPER + SHIFT + SPACE", "Toggle top bar", "noctalia msg bar-toggle")
rebind("SUPER + CTRL + comma", "Toggle silencing notifications", "noctalia msg notification-dnd-toggle")
rebind("SUPER + CTRL + I", "Toggle locking on idle", "noctalia msg caffeine-toggle")
rebind("SUPER + CTRL + O", "Quick settings", "noctalia msg panel-toggle control-center home")
rebind("SUPER + CTRL + H", "System", "noctalia msg panel-toggle control-center system")
rebind("SUPER + CTRL + A", "Audio", "noctalia msg panel-toggle control-center audio")
rebind("SUPER + CTRL + B", "Bluetooth", "noctalia msg panel-toggle control-center bluetooth")
rebind("SUPER + CTRL + D", "Display", "noctalia msg panel-toggle control-center monitor")
rebind("SUPER + CTRL + ALT + D", "Calendar", "noctalia msg panel-toggle control-center calendar")
rebind("SUPER + CTRL + W", "Network", "noctalia msg panel-toggle control-center network")
rebind("SUPER + CTRL + P", "Power", "noctalia msg panel-toggle control-center power")
for _, keys in ipairs({ "SUPER + CTRL + S", "SUPER + CTRL + R" }) do
  hl.unbind(keys)
end
for panel = 1, 9 do
  hl.unbind("SUPER + CTRL + code:" .. tostring(panel + 9))
end

rebind("XF86AudioPlay", "Play", "noctalia msg media toggle", { locked = true })
rebind("XF86AudioPause", "Pause", "noctalia msg media toggle", { locked = true })
rebind("XF86AudioNext", "Next track", "noctalia msg media next", { locked = true })
rebind("XF86AudioPrev", "Previous track", "noctalia msg media previous", { locked = true })

-- Vicinae's and Noctalia's own layer rules: no animation, so the launcher and
-- panels appear in place.
hl.layer_rule({ name = "kiln-vicinae", match = { namespace = "^vicinae$" }, blur = true, ignore_alpha = 0, no_anim = true })
hl.layer_rule({
  name = "kiln-noctalia",
  match = {
    namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$",
  },
  no_anim = true,
})

-- Panels that declare HDR only in their EDID's DisplayID 2.0 blocks, which the
-- image's libdisplay-info doesn't read, so Hyprland takes them for SDR panels
-- (docs/upstream-issues.md). Each gets the capabilities it declares, and a
-- fullscreen HDR app switches it to HDR (render:cm_auto_hdr). A rule naming a
-- panel replaces the rule for every output rather than adding to it, so every
-- rule for all outputs (monitors.lua's) is copied to each panel's.
local hdr_panels = {
  -- Dell XPS 13 DX13260: Sharp LQ134Z1, PQ and BT.2020, 500 cd/m² at full and
  -- 10% coverage, 0.25 cd/m² minimum.
  ["desc:Sharp Corporation 0x15DD"] = {
    supports_wide_color = 1,
    supports_hdr = 1,
    max_luminance = 500,
    max_avg_luminance = 500,
    min_luminance = 0.25,
    -- Not a workaround: HDR's PQ bands at 8 bits, and the panel takes 10.
    bitdepth = 10,
  },
}
local monitor = hl.monitor
hl.monitor = function(rule)
  monitor(rule)
  if rule.output ~= "" then
    return
  end
  for output, capabilities in pairs(hdr_panels) do
    local panel_rule = {}
    for key, value in pairs(rule) do
      panel_rule[key] = value
    end
    for key, value in pairs(capabilities) do
      panel_rule[key] = value
    end
    panel_rule.output = output
    monitor(panel_rule)
  end
end
