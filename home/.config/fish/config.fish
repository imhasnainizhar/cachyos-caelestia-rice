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

# agent-host: ~/.local/bin on PATH
fish_add_path $HOME/.local/bin

# fastfetch banner: begin
# Override CachyOS greeting with the responsive banner. Loaded explicitly so it
# wins over the fish_greeting defined in cachyos-config.fish.
if test -f ~/.config/fish/functions/fish_greeting.fish
    source ~/.config/fish/functions/fish_greeting.fish
end
# fastfetch banner: end
