-- exitlag-kit: let ExitLag tile like any other window, so the tiling keybinds treat it normally.
-- ExitLag asks for a fixed size (1280x720 to sign in, 632x694 after), which makes Hyprland float
-- it. Its small popups (under 500 px wide) have the same class and title, so they are left
-- floating, as are its untitled helper windows.
hl.window_rule({ match = { class = "^exitlag\\.exe$" }, no_max_size = true })

-- Wine's tray icon would float on screen as a small white pill. Keep it, since it is how a window
-- closed to the tray comes back, but on a hidden workspace; "exitlag-kit on" brings it out then.
-- This also hides the tray window of any other Wine program.
local tray = "special:exitlag-tray"
hl.window_rule({ match = { class = "^explorer\\.exe$", title = "^$" }, workspace = tray .. " silent" })

hl.on("window.open", function(window)
  if window.class ~= "exitlag.exe" or window.title ~= "ExitLag" or window.size.x < 500 then return end
  if window.floating then
    hl.dispatch(hl.dsp.window.float({ action = "off", window = window }))
  end
  -- the window is back: put the pill away again
  for _, w in ipairs(hl.get_windows()) do
    if w.class == "explorer.exe" and w.title == "" then
      hl.dispatch(hl.dsp.window.move({ workspace = tray, follow = false, window = w }))
    end
  end
end)
