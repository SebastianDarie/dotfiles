-- Loaded after upstream modules. Keep additional personal behavior here.
require("personal.keybinds")

hl.on("hyprland.start", require("personal.startup"))
