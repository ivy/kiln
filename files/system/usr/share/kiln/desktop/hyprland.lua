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
-- Flatpaks have no command on PATH, so they start from their desktop files.
rebind("SUPER + SHIFT + O", "Obsidian",
  { launch = "md.obsidian.Obsidian.desktop", focus = "^md\\.obsidian\\.Obsidian$" })
rebind("SUPER + SHIFT + M", "Music", { launch = "org.jeffvli.feishin.desktop", focus = "^feishin$" })
-- Luciole's file chooser is a dialog, like the portal's GTK one.
o.window({ class = "^dev\\.noctalia\\.luciole-chooser$" }, { tag = "+floating-window" })

-- Super+Shift+/ opens 1Password, so a missed Shift would rescale the screen and
-- save it. Noctalia's display settings set the scale.
hl.unbind("SUPER + SLASH")
hl.unbind("SUPER + ALT + SLASH")

-- Swipe between workspaces with three fingers. A swipe counts once it's 10% of
-- the way there; a shorter one springs back.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.config({ gestures = { workspace_swipe_cancel_ratio = 0.1 } })
-- Ease into place when the fingers lift; without this the workspace jumps.
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "easeOutQuint", style = "slide" })

-- Three fingers up shows every workspace (packages/hyprexpo), three down goes
-- back to the one it opened from. Hyprland loads the plugin after its first
-- pass over this file, then runs the file again with the plugin's functions.
-- The loop is numeric because the keybindings menu (Super+K) also runs this
-- file, with a stand-in for hl whose every index has a value: ipairs never ends.
hl.plugin.load("/usr/lib64/hyprland/hyprexpo.so")
local plugins = hl.get_loaded_plugins()
for index = 1, #plugins do
  if plugins[index].name == "hyprexpo" then
    hl.config({ plugin = { hyprexpo = {
      columns = 3, gaps_in = 8, gaps_out = 8,
      -- A swipe counts from half of this: 30, as for the workspace swipe.
      gesture_distance = 60,
      -- The plugin scales the text with the screen but not the box it draws it
      -- in, so on a 2x screen a larger size is cut off.
      label_font_family = "Inter", label_font_size = 8, label_font_bold = 1, label_padding = 8,
      label_color_default = "rgb(cdd6f4)", label_color_hover = "rgb(ffffff)",
      label_color_current = "rgb(cba6f7)", label_color_focus = "rgb(cba6f7)",
      label_bg_color = "rgba(1e1e2ee6)",
    } } })
    hl.plugin.hyprexpo.gesture({ fingers = 3, direction = "up", action = "expo" })
    hl.plugin.hyprexpo.gesture({ fingers = 3, direction = "down", action = "cancel" })
  end
end

-- Windows: 8 px apart and from the edges, a thin border, softened corners.
hl.config({
  general = { gaps_in = 4, gaps_out = 8, border_size = 1 },
  decoration = { rounding = 6 },
})

-- 1Password's windows are opaque, so one doesn't show the vault behind it. They
-- stay visible to screen capture: Sunshine streams through the same protocol
-- as screenshots, and the owner uses 1Password over it.
o.window("^com\\.onepassword\\.OnePassword$", { tag = "-default-opacity", opacity = "1 1" })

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
-- Omarchy's Docker TUI: kiln has no Docker.
for _, keys in ipairs({ "SUPER + CTRL + S", "SUPER + CTRL + R", "SUPER + SHIFT + D" }) do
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
hl.layer_rule({ name = "kiln-vicinae", match = { namespace = "^vicinae(-zone)?$" }, blur = true, ignore_alpha = 0, no_anim = true })
hl.layer_rule({
  name = "kiln-noctalia",
  match = {
    namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$",
  },
  no_anim = true,
})

-- Settings for particular panels. A rule naming a panel replaces the rule for
-- every output rather than adding to it, so every rule for all outputs
-- (monitors.lua's) is copied to each panel's, with the panel's settings on top.
local panels = {
  -- Dell XPS 13 DX13260: Sharp LQ134Z1. It takes 10 bits a channel. It declares
  -- PQ and BT.2020, but shows black while it's sent an HDR signal (kiln#155),
  -- so HDR stays off even when Hyprland's EDID parser learns to see it
  -- (docs/upstream-issues.md).
  ["desc:Sharp Corporation 0x15DD"] = {
    bitdepth = 10,
    supports_hdr = -1,
  },
}
local monitor = hl.monitor
hl.monitor = function(rule)
  monitor(rule)
  if rule.output ~= "" then
    return
  end
  for output, capabilities in pairs(panels) do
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
