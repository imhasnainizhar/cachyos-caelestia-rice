source /usr/share/cachyos-fish-config/cachyos-config.fish

# overwrite greeting
# potentially disabling fastfetch
#function fish_greeting
#    # smth smth
#end

# Caelestia terminal colours
if status is-interactive; and test -f ~/.local/state/caelestia/sequences.txt
    cat ~/.local/state/caelestia/sequences.txt
end
