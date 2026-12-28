hl.bind("ALT + SPACE", hl.dsp.global("caelestia:launcher"), { release = true })

local directions = {
    j = "left",
    semicolon = "right",
    l = "up",
    k = "down",
}

for key, direction in pairs(directions) do
    hl.bind("SUPER + " .. key, hl.dsp.focus({ direction = direction }))
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ direction = direction }))
end

-- Upstream assigns this chord to shell stop; retain the original restart behavior.
hl.unbind("CTRL + SUPER + SHIFT + R")
hl.bind("CTRL + SUPER + SHIFT + R", hl.dsp.exec_cmd("caelestia shell restart -d"), { release = true })

-- Personal video wallpaper controls. Soundboard bindings intentionally omitted.
local wallpaperActions = {
    F6 = "prev",
    F7 = "pause",
    F8 = "next",
    F9 = "stop",
    F10 = "start",
}
for key, action in pairs(wallpaperActions) do
    hl.bind(key, hl.dsp.exec_cmd("~/bin/mpvpaper_shuffle.sh " .. action))
end
