-- Torii desktop; the previous configuration is available as fallback.lua.
require("modules.monitors")
require("modules.decorations")
require("modules.layout")
require("modules.animations")
require("modules.misc")
require("modules.input")
require("modules.binds")
require("modules.rules")

-- User generated settings remain outside the Nix store.
for _, name in ipairs({ "hypr-user.lua", "hypr-rules.lua", "launcher-binds.lua" }) do
    pcall(dofile, os.getenv("HOME") .. "/.local/state/torii/" .. name)
end

hl.on("hyprland.start", function()
    hl.exec_cmd("$HOME/.config/torii/bin/torii-clip watch")
    hl.exec_cmd("quickshell -c torii")
    hl.exec_cmd("$HOME/.config/torii/bin/torii-wallpaper apply")
end)
