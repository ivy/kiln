-- The kiln#120 desktop trial: Noctalia in place of Omarchy's shell, Vicinae as
-- the launcher and clipboard, Ghostty as the terminal. Omarchy's own bindings
-- that call its shell are rebound to the replacements; everything else stays
-- Omarchy's. Loaded only while ~/.config/kiln/desktop-trial exists
-- (kiln-desktop-trial).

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

rebind("SUPER + comma", "Dismiss notifications", "noctalia msg notification-clear-active")
rebind("SUPER + SHIFT + comma", "Dismiss all notifications", "noctalia msg notification-clear-active")
rebind("SUPER + SHIFT + ALT + comma", "Notification history", "noctalia msg panel-toggle control-center")

rebind("XF86AudioPlay", "Play", "noctalia msg media toggle", { locked = true })
rebind("XF86AudioPause", "Pause", "noctalia msg media toggle", { locked = true })
rebind("XF86AudioNext", "Next track", "noctalia msg media next", { locked = true })
rebind("XF86AudioPrev", "Previous track", "noctalia msg media previous", { locked = true })

-- Vicinae's and Noctalia's own layer rules: no animation, so the launcher and
-- panels appear in place.
hl.layer_rule({ name = "kiln-trial-vicinae", match = { namespace = "^vicinae$" }, blur = true, ignore_alpha = 0, no_anim = true })
hl.layer_rule({
  name = "kiln-trial-noctalia",
  match = {
    namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$",
  },
  no_anim = true,
})
