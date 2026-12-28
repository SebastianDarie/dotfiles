if status is-interactive
    # Commands to run in interactive sessions can go here
    atuin init fish --disable-up-arrow | source
    command -v direnv &>/dev/null && direnv hook fish | source
    # command -v zoxide &>/dev/null && zoxide init fish --cmd cd | source
    zoxide init fish | source

    cat ~/.local/state/caelestia/sequences.txt 2>/dev/null
end

alias cm=chezmoi
alias lg=lazygit
alias pn=pnpm
alias v=nvim
alias vi=vim
alias va="NVIM_APPNAME=nvim-astrovim nvim"
alias vl="NVIM_APPNAME=nvim-lazyvim nvim"
alias nv="NVIM_APPNAME=nvim-lazyvim WINIT_X11_SCALE_FACTOR=1 neovide"
# alias dolphin='env QT_QPA_PLATFORMTHEME=kde dolphin'

set -g fish_key_bindings fish_vi_key_bindings

set -gx EDITOR nvim

# pipx
# set -l pipx_bin $HOME/.local/bin
# if not contains -- $pipx_bin $PATH
#     set -gx PATH $PATH $pipx_bin
# end

set -l cargo_bin $HOME/.cargo/bin
if not contains -- $cargo_bin $PATH
    set -gx PATH $cargo_bin $PATH
end

# set -l depot_tools_dir $HOME/Desktop/depot_tools
# if test -d $depot_tools_dir
#     if not contains -- $depot_tools_dir $PATH
#         set -gx PATH $depot_tools_dir $PATH
#     end
# end

function dedupe_path --description 'Remove duplicate entries from $PATH while preserving order'
    set -l new
    for p in $PATH
        if not contains -- $p $new
            set new $new $p
        end
    end
    set -gx PATH $new
end

# function save_all_workspaces
#     set workspaces (i3-msg -t get_workspaces | jq -r '.[].num')
#     for workspace in $workspaces
#         i3-resurrect save -w $workspace
#     end
#     echo "Saved layouts for all active workspaces."
# end
#
# function restore_all_workspaces
#     set layout_files (ls ~/.config/i3-resurrect)
#     for layout_file in $layout_files
#         set workspace (string replace -r '[^0-9]' '' $layout_file)
#         i3-resurrect restore -w $workspace
#     end
#     echo "Restored layouts for all saved workspaces."
# end

function y
    set tmp (mktemp -t "yazi-cwd.XXXXXX")
    yazi $argv --cwd-file="$tmp"
    if set cwd (command cat -- "$tmp"); and [ -n "$cwd" ]; and [ "$cwd" != "$PWD" ]
        builtin cd -- "$cwd"
    end
    rm -f -- "$tmp"
end

dedupe_path

if test -z "$SSH_AUTH_SOCK"
    set -gx SSH_AUTH_SOCK "$XDG_RUNTIME_DIR/ssh-agent.socket"
end

# bun
set --export BUN_INSTALL "$HOME/.bun"
set --export PATH $BUN_INSTALL/bin $PATH

# Added by Antigravity CLI installer
set -gx PATH "/home/sebastian/.local/bin" $PATH

# opencode
fish_add_path /home/sebastian/.opencode/bin
