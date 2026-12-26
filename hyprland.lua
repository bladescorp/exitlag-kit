-- exitlag-kit: let ExitLag tile like any other window, so the tiling keybinds treat it normally.
-- ExitLag asks for a fixed size (1280x720 to sign in, 632x694 after), which makes Hyprland float
-- it. Its small popups (under 500 px wide) have the same class and title, so they are left
-- floating, as are its untitled helper windows.
hl.window_rule({ match = { class = "^exitlag\\.exe$" }, no_max_size = true })

hl.on("window.open", function(window)
  if window.class == "exitlag.exe" and window.title == "ExitLag" and window.floating
      and window.size.x >= 500 then
    hl.dispatch(hl.dsp.window.float({ action = "off", window = window }))
  end
end)
