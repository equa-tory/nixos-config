hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

if os.getenv("TORII_DESKTOP_PROFILE") == "1" then
    require("modules.monitors-desktop")
end
