hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

if os.getenv("TORII_DESKTOP_PROFILE") == "1" then
    require("modules.monitors-desktop")
else
    -- Keep these displays in their physical order even when the desktop profile
    -- is unavailable; other displays continue to use the automatic rule.
    hl.monitor({ output = "desc:Lenovo Group Limited Y25-25 U4HD492G", mode = "1920x1080@240", position = "0x0", scale = 1 })
    hl.monitor({ output = "desc:LG Electronics 2D FHD LG TV 0x01010101", mode = "preferred", position = "1920x0", scale = 1 })
end
