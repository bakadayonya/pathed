# _pathed_config.fish — pathed 的一个模块，由 functions/pathed.fish 在启动时 source。
# 这里不定义 autoload 入口，所以文件名不要求与函数同名。

function _pathed_config_file
    if set -q PATHED_CONFIG; and test -n "$PATHED_CONFIG"
        echo $PATHED_CONFIG
        return 0
    end
    if set -q XDG_CONFIG_HOME; and test -n "$XDG_CONFIG_HOME"
        echo $XDG_CONFIG_HOME/pathed/config.fish
    else
        echo $HOME/.config/pathed/config.fish
    end
end

function _pathed_lang_detect
    set -g __pathed_detected_lang en
    set -g __pathed_lang_var ''
    set -g __pathed_lang_val ''
    for var in LC_ALL LC_MESSAGES LANG
        set -q $var; or continue
        set -l v (string trim -- $$var)
        test -n "$v"; or continue
        set -g __pathed_lang_var $var
        set -g __pathed_lang_val $v
        set -g __pathed_detected_lang (_pathed_lang_for_locale $v)
        return 0
    end
end

function _pathed_load_config
    set -q pathed_lang; or set -g pathed_lang auto
    set -q pathed_lang_map; or set -g pathed_lang_map 'zh*=zh' 'ja*=ja' 'eo*=eo'
    set -q pathed_theme; or set -g pathed_theme auto
    set -q pathed_refresh; or set -g pathed_refresh append
    set -q pathed_prompt; or set -g pathed_prompt '{dirty}pathed> '

    set -g __pathed_config_file (_pathed_config_file)
    if test -f "$__pathed_config_file"
        # 先做语法检查：fish 里被 source 的文件有语法错误会连调用者一起中断，
        # 那样一个坏配置就能让 pathed 彻底起不来。
        _pathed_source_checked $__pathed_config_file
        or printf '%s\n' (_pathed_t 'err.config' $__pathed_config_file) >&2
    end

    set -q PATHED_LANG; and test -n "$PATHED_LANG"; and set -g pathed_lang $PATHED_LANG
    set -q PATHED_THEME; and test -n "$PATHED_THEME"; and set -g pathed_theme $PATHED_THEME
    set -q PATHED_PROMPT; and test -n "$PATHED_PROMPT"; and set -g pathed_prompt $PATHED_PROMPT
    set -q PATHED_REFRESH; and test -n "$PATHED_REFRESH"; and set -g pathed_refresh $PATHED_REFRESH

    set -g pathed_lang $pathed_lang[1]
    set -g pathed_theme $pathed_theme[1]
    set -g pathed_refresh $pathed_refresh[1]

    # 语言：显式 zh/en 优先，auto 时按 LC_ALL → LC_MESSAGES → LANG 检测
    if test -z "$pathed_lang"; or test "$pathed_lang" = auto
        set -g pathed_lang auto
        _pathed_lang_detect
        set -g __pathed_lang $__pathed_detected_lang
    else if _pathed_lang_available $pathed_lang
        set -g __pathed_lang $pathed_lang
    else
        printf '%s\n' (_pathed_t 'err.lang' $pathed_lang) >&2
        set -g pathed_lang auto
        _pathed_lang_detect
        set -g __pathed_lang $__pathed_detected_lang
    end

    if not _pathed_lang_available $__pathed_lang
        printf '%s\n' (_pathed_t 'err.lang_unavailable' $__pathed_lang) >&2
        set -g __pathed_lang en
        _pathed_lang_available en; or set -g __pathed_lang zh
    end

    if test -z "$pathed_theme"
        set -g pathed_theme auto
    else if not contains -- $pathed_theme auto dark light none mono
        printf '%s\n' (_pathed_t 'err.theme' $pathed_theme) >&2
        set -g pathed_theme auto
    end

    set -g __pathed_theme $pathed_theme

    if test -z "$pathed_refresh"
        set -g pathed_refresh append
    else if not contains -- $pathed_refresh append clear
        printf '%s\n' (_pathed_t 'err.refresh' $pathed_refresh) >&2
        set -g pathed_refresh append
    end
    set -g __pathed_refresh $pathed_refresh

    set -g __pathed_use_color 1
    if set -q NO_COLOR; or not isatty stdout; or test "$TERM" = dumb
        set -g __pathed_use_color 0
    end
end

function _pathed_color --argument-names role
    set -l var pathed_color_$role
    if set -q $var
        set -l spec $$var
        if test -n "$spec"
            echo $spec
        end
        return 0
    end

    switch $__pathed_theme
        case none mono
            return 0
        case light
            switch $role
                case index
                    echo '--bold blue'
                case dim
                    echo brblack
                case warn
                    echo red
                case dup
                    echo magenta
                case ok
                    echo green
                case prompt
                    echo '--bold blue'
                case err
                    echo red
            end
        case '*'
            switch $role
                case index
                    echo '--bold cyan'
                case dim
                    echo brblack
                case warn
                    echo red
                case dup
                    echo yellow
                case ok
                    echo green
                case prompt
                    echo '--bold blue'
                case err
                    echo red
            end
    end
end

function _pathed_c --argument-names role
    test "$__pathed_use_color" = 1; or return 0
    set -l spec (_pathed_color $role)
    test -z "$spec"; and return 0
    set_color (string split ' ' -- $spec)
end

function _pathed_off
    test "$__pathed_use_color" = 1; and set_color normal
end

function _pathed_paint --argument-names role text
    if test "$__pathed_use_color" != 1
        printf '%s' $text
        return 0
    end
    set -l pfx (_pathed_c $role)
    set -q pfx[1]; or set pfx ''
    if test -z "$pfx"
        printf '%s' $text
    else
        set -l off (_pathed_off)
        set -q off[1]; or set off ''
        printf '%s%s%s' "$pfx" $text "$off"
    end
end

function _pathed_prompt_text
    set -l tpl $pathed_prompt
    set -l dirty ''
    test "$__pathed_dirty" = 1; and set dirty '*'
    set -l cwd $PWD
    if functions -q prompt_pwd
        set cwd (prompt_pwd)
    end
    set tpl (string replace -a -- '{dirty}' "$dirty" $tpl)
    set tpl (string replace -a -- '{managed}' (count $__pathed_managed) $tpl)
    set tpl (string replace -a -- '{total}' (_pathed_total) $tpl)
    set tpl (string replace -a -- '{cwd}' "$cwd" $tpl)
    echo $tpl
end

function _pathed_source_checked --argument-names file
    set -l fish_bin (status fish-path)
    test -n "$fish_bin"; or set fish_bin fish
    $fish_bin --no-execute $file 2>/dev/null
    or return 1
    source $file
end
