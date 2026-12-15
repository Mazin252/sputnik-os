hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
hl.config({ misc = { disable_hyprland_logo = true, disable_splash_rendering = true, background_color = "rgb(000000)" },
            ecosystem = { no_update_news = true, no_donation_nag = true }, animations = { enabled = false } })
hl.on("hyprland.start", function()
    hl.exec_cmd("quickshell -p /usr/share/sputnik/shell/greeter.qml; hyprctl dispatch 'hl.dsp.exit()'")
end)
