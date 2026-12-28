-- Personal preferences; loaded before upstream modules.
return {
    blurSize = 5,
    blurPasses = 3,
    windowGapsOut = 15,
    windowBorderSize = 3,

    -- Preserve normal moves with Super+Shift; do not also register silent moves.
    kbMoveWinToWs = "SUPER + SHIFT",
    kbMoveWinToWsSilent = "",
    kbCloseWindow = "SUPER + SHIFT + Q",

    -- Preserve original release-triggered launcher in personal/keybinds.lua.
    kbLauncher = "",
    -- Reserve directional keys; do not trigger lock, restore lock or sleep.
    kbLock = "",
    kbRestoreLock = "",
    kbSleep = "",
    -- Super+K is personal downward focus, not show-all-panels.
    kbShowPanels = "",

    -- Keep upstream resize aliases as well as the personal directional aliases.
    kbWindowDecreaseWidth = { "SUPER + Minus", "SUPER + ALT + Left", "SUPER + ALT + j" },
    kbWindowIncreaseWidth = { "SUPER + Equal", "SUPER + ALT + Right", "SUPER + ALT + semicolon" },
    kbWindowDecreaseHeight = { "SUPER + SHIFT + Minus", "SUPER + ALT + Up", "SUPER + ALT + l" },
    kbWindowIncreaseHeight = { "SUPER + SHIFT + Equal", "SUPER + ALT + Down", "SUPER + ALT + k" },
}
