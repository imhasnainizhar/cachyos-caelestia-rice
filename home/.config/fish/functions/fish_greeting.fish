function fish_greeting
    # Custom CachyOS banner: big C on the left, one minimal box on the right.
    # Disable with: set -gx FASTFETCH_DISABLE 1
    if not status is-interactive
        return
    end
    if set -q FASTFETCH_DISABLE
        return
    end
    if set -q CURSOR_AGENT; or set -q VSCODE_INJECTION; or set -q INTELLIJ_ENVIRONMENT_READER
        return
    end
    switch "$TERM_PROGRAM"
        case vscode vscode-insiders cursor
            return
    end
    if test "$TERM" = dumb -o "$TERM" = linux
        return
    end
    if not isatty stdout
        return
    end
    if not test -x $HOME/.config/fastfetch/run.sh
        return
    end

    set -g _ff_live 1
    set -g _ff_drawing 0

    printf '\e[?7l'
    $HOME/.config/fastfetch/run.sh
    printf '\e[?7h'
end

function _ff_winch --on-signal SIGWINCH
    if test "$_ff_live" != 1
        return
    end
    if test "$_ff_drawing" = 1
        return
    end
    set -g _ff_drawing 1
    # Clear screen and scrollback so a shrink cannot leave a reflowed copy.
    printf '\e[3J\e[2J\e[H'
    printf '\e[?7l'
    $HOME/.config/fastfetch/run.sh
    printf '\e[?7h'
    fish_prompt
    set -g _ff_drawing 0
end

function _ff_preexec --on-event fish_preexec
    # Stop live redraw once the user runs a command.
    set -g _ff_live 0
end
