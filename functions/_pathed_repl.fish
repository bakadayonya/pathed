# _pathed_repl.fish — pathed 的一个模块，由 functions/pathed.fish 在启动时 source。
# 这里不定义 autoload 入口，所以文件名不要求与函数同名。

function _pathed_prompt --argument-names msg default
    set -g __pathed_ans ''
    # 用 read 自己的提示符：tty 下 fish 会额外打印 "read> "，会和我们叠在一起
    read --local --prompt-str (_pathed_paint prompt $msg) line
    or begin
        set -g __pathed_ans "$default"
        return 1
    end
    set -g __pathed_ans (string trim -- $line)
end

function _pathed_repl
    if isatty stdout; and test "$TERM" != dumb
        set -l pfx (_pathed_c dim)
        set -q pfx[1]; or set pfx ''
        set -l off (_pathed_off)
        set -q off[1]; or set off ''
        printf '%s%s%s\n' "$pfx" (_pathed_t 'banner') "$off"
    end
    while true
        set -l line
        read --local --line --prompt-str (_pathed_paint prompt (_pathed_prompt_text)) line
        or begin
            echo
            if test "$__pathed_dirty" = 1
                printf '%s\n' (_pathed_t 'eof.dirty') >&2
            else
                printf '%s\n' (_pathed_t 'eof') >&2
            end
            break
        end
        set line (string trim -- $line)
        test -z "$line"; and continue
        _pathed_dispatch $line
        or break
        if set -q __pathed_skip_render
            set -e -g __pathed_skip_render
        else
            _pathed_render
        end
    end
end

function _pathed_dispatch --argument-names line
    set -l cmd (string match -r -- '^\S+' $line)
    set -l rest (string replace -r -- '^\S+\s*' '' $line)
    # switch 里 '?' 是单字符通配符，先归一化
    test "$cmd" = '?'; and set cmd help
    switch $cmd
        case q quit exit
            _pathed_cmd_quit
            or return 1
        case h help
            _pathed_help
            set -g __pathed_skip_render 1
        case l ls list
            true
        case d del delete
            _pathed_run _pathed_cmd_delete $rest
        case D
            _pathed_run _pathed_cmd_force_delete $rest
        case e edit
            _pathed_run _pathed_cmd_edit $rest
        case a add
            _pathed_run _pathed_cmd_add $rest
        case i insert
            _pathed_run _pathed_cmd_insert $rest
        case m dedup
            _pathed_run _pathed_cmd_dedup
        case s save
            _pathed_run _pathed_cmd_save
            set -g __pathed_skip_render 1
        case L lang
            _pathed_run _pathed_cmd_lang
        case V refresh
            _pathed_run _pathed_cmd_refresh
            set -g __pathed_skip_render 1
        case S settings
            _pathed_run _pathed_cmd_settings
            set -g __pathed_skip_render 1
        case u undo
            _pathed_run _pathed_cmd_undo
        case r reload
            _pathed_run _pathed_cmd_reload
        case R
            _pathed_run _pathed_cmd_reload_config
        case '*'
            printf '%s\n' (_pathed_t 'err.unknown' $cmd) >&2
            set -g __pathed_skip_render 1
    end
    return 0
end
