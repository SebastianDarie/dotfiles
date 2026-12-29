-- Existing local authentication and plugin startup choices.
return function()
    -- hl.exec_cmd("hyprpm reload -n")
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
end
