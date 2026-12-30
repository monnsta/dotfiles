function fish_prompt --description 'Write out the prompt'
    set -l last_pipestatus $pipestatus
    set -lx __fish_last_status $status
    set -l normal (set_color --reset)
    set -l virtualenv_color (set_color $fish_color_virtualenv)
    set -l duration_color (set_color $fish_color_duration)

    set -l color_cwd $fish_color_cwd
    set -l suffix '>'

    if functions -q fish_is_root_user; and fish_is_root_user
        if set -q fish_color_cwd_root
            set color_cwd $fish_color_cwd_root
        end
        set suffix '#'
    end

    set -l bold_flag --bold
    set -q __fish_prompt_status_generation; or set -g __fish_prompt_status_generation $status_generation

    if test $__fish_prompt_status_generation = $status_generation
        set bold_flag
    end

    set __fish_prompt_status_generation $status_generation

    set -l status_color (set_color $fish_color_status)
    set -l statusb_color (set_color $bold_flag $fish_color_status)
    set -l prompt_status (__fish_print_pipestatus "[" "]" "|" "$status_color" "$statusb_color" $last_pipestatus)

    printf '\n'
    echo -n -s (set_color $color_cwd) (prompt_pwd) $normal (fish_vcs_prompt) $normal

    if set -q VIRTUAL_ENV
        set -l venv_name (string replace -r '.*/' '' -- "$VIRTUAL_ENV")
        echo -n -s ' ' $virtualenv_color '(' "$venv_name" ')' $normal
    end

    set -l duration_ms "$CMD_DURATION"

    if string match -qr '^[0-9]+$' -- "$duration_ms"
        if test "$duration_ms" -ge 60000
            set -l minutes (math --scale=0 "$duration_ms / 60000")
            set -l seconds (math --scale=0 "($duration_ms % 60000) / 1000")
            echo -n -s ' ' $duration_color "$minutes" 'm ' "$seconds" 's' $normal
        else if test "$duration_ms" -ge 1000
            echo -n -s ' ' $duration_color (math --scale=1 "$duration_ms / 1000") 's' $normal
        end
    end

    printf '\n'
    echo -n -s $prompt_status $suffix ' '
end
