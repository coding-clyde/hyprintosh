# Hyprintosh: aspecto de fish (~/.config/fish/conf.d/hyprintosh.fish).
status is-interactive; or return

# Saludo: el fetch estilo Mac (HYPRINTOSH_NO_FETCH=1 lo desactiva).
# Si tu config.fish define otro fish_greeting (la de CachyOS lo hace), manda el tuyo.
function fish_greeting
    if not set -q HYPRINTOSH_NO_FETCH; and command -q fastfetch
        fastfetch
    end
end

# Prompt en dos líneas: carpeta, rama de git y duración; debajo, la flecha donde se escribe.
set -g __fish_git_prompt_showdirtystate 1
set -g __fish_git_prompt_char_dirtystate '●'
set -g __fish_git_prompt_char_stagedstate '✚'

function fish_prompt
    set -l last $status
    set -q VIRTUAL_ENV_DISABLE_PROMPT; or set -g VIRTUAL_ENV_DISABLE_PROMPT 1

    echo
    set_color -o 0a84ff
    echo -n ' '(prompt_pwd --full-length-dirs 2)
    set_color normal
    set_color bf5af2
    fish_git_prompt '   %s'
    if set -q VIRTUAL_ENV
        set_color 64d2ff
        echo -n '  '(basename $VIRTUAL_ENV)
    end
    if test "$CMD_DURATION" -gt 3000
        set_color 8e8e93
        echo -n '  '(math -s1 $CMD_DURATION / 1000)' s'
    end
    echo
    if test $last -eq 0
        set_color -o 32d74b
    else
        set_color -o ff453a
    end
    echo -n ' ❯ '
    set_color normal
end

function fish_right_prompt
    set_color 636366
    date '+%H:%M'
    set_color normal
end
