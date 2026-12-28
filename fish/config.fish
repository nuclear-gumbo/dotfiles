set fish_greeting ""

# Aliases
alias vi nvim
alias vim nvim
alias fastfetch 'clear && command fastfetch'
alias ls eza
alias reboot 'systemctl reboot'
alias battery-health "upower -i /org/freedesktop/UPower/devices/battery_BAT0"
alias p3 python3
alias wgu 'sudo wg-quick up wg0'
alias wgd 'sudo wg-quick down wg0'
alias dig doggo
alias dots 'just -f ~/Projects/dotfiles/justfile'
alias fcow 'clear && fortune | cowsay'

# Start or rejoin tmux. "t" uses the folder name, "t name" uses that name.
function t
    set -l name (test -n "$argv[1]"; and echo $argv[1]; or basename $PWD)
    set name (string replace -ra '[.: ]' _ -- $name)
    if set -q TMUX
        tmux has-session -t "=$name" 2>/dev/null; or tmux new-session -ds $name -c $PWD
        tmux switch-client -t "=$name"
    else
        tmux new-session -As $name -c $PWD
    end
end

function os_age
    set birth_install (stat -c %W /)
    set current (date +%s)
    set time_progression (math $current - $birth_install)
    set days_difference (math -s0 $time_progression / 86400)
    echo $days_difference days
end

# Env Vars
set -gx EZA_CONFIG_DIR "$HOME/.config/eza"
set -gx EZA_ICONS_AUTO 1
set -gx SYSTEMD_EDITOR nvim
set -gx SOPS_AGE_KEY_FILE $HOME/.config/sops/age/keys.txt

# Starship
starship init fish | source
export PATH="$HOME/.local/bin:$PATH"
