set -g __pathed_version '0.7.0'
set -g __pathed_functions_dir (status dirname)

# 模块按需加载：fisher 会把 functions/*.fish 平铺装进配置目录，
# 这里显式 source，避免依赖 fish 的 autoload 命名约定。
for __pathed_mod in config i18n model render commands repl
    set -l __pathed_module $__pathed_functions_dir/_pathed_$__pathed_mod.fish
    test -f $__pathed_module; and source $__pathed_module
end

function pathed --description '交互式编辑 PATH（持久化到 fish_user_paths）'
    argparse h/help l/list c/config v/version d/dump-lang= -- $argv
    or return 2

    if set -q _flag_version
        echo pathed $__pathed_version
        return 0
    end

    _pathed_load_config

    if set -q _flag_help
        _pathed_usage
        return 0
    end

    if set -q _flag_dump_lang
        _pathed_dump_lang $_flag_dump_lang
        return 0
    end

    _pathed_load

    if set -q _flag_list
        _pathed_render
        return 0
    end

    if set -q _flag_config
        _pathed_print_config
        return 0
    end

    _pathed_render
    _pathed_repl
end

function _pathed_usage
    for key in usage.head usage.interactive usage.list usage.config usage.help usage.dump usage.version
        printf '%s\n' (_pathed_t $key)
    end
    printf '\n'
    for key in usage.model_head usage.model_managed usage.model_inherited usage.model_foot
        printf '%s\n' (_pathed_t $key)
    end
    printf '\n%s\n' (_pathed_t 'usage.config_hint' (_pathed_short (_pathed_config_file)))
end

function _pathed_help
    for key in help.d help.D help.e help.a help.i help.m help.s help.u help.r help.R help.L help.V help.S help.q
        printf '%s\n' (_pathed_t $key)
    end
end

function _pathed_print_config
    if test -f "$__pathed_config_file"
        printf '%s\n' (_pathed_t 'conf.title' (_pathed_short $__pathed_config_file))
    else
        printf '%s\n' (_pathed_t 'conf.none' (_pathed_short $__pathed_config_file))
    end
    printf '%s\n' (_pathed_t 'conf.lang' $__pathed_lang)
    printf '%s\n' (_pathed_t 'conf.lang_dir' (_pathed_short (_pathed_lang_dir)))
    printf '%s\n' (_pathed_t 'conf.lang_map' (string join ' ' $pathed_lang_map))
    if test "$pathed_lang" = auto
        if test -n "$__pathed_lang_var"
            printf '%s\n' (_pathed_t 'conf.lang_auto' $__pathed_lang_var $__pathed_lang_val)
        else
            printf '%s\n' (_pathed_t 'conf.lang_none')
        end
    end
    printf '%s\n' (_pathed_t 'conf.theme' $__pathed_theme)
    printf '%s\n' (_pathed_t 'conf.refresh' $__pathed_refresh)
    printf '%s\n' (_pathed_t 'conf.prompt' "$pathed_prompt")
    set -l prev_dirty $__pathed_dirty
    set -g __pathed_dirty 1
    set -l sample (_pathed_prompt_text)
    set -g __pathed_dirty $prev_dirty
    printf '%s\n' (_pathed_t 'conf.sample' "$sample")
    printf '%s\n' (_pathed_t 'conf.colors')
    if test "$__pathed_use_color" != 1
        printf '%s\n' (_pathed_t 'conf.nocolor')
    end
    for role in index dim warn dup ok prompt err
        set -l spec (_pathed_color $role)
        test -z "$spec"; and set spec (_pathed_t 'conf.color_none')
        printf '%s\n' (_pathed_t 'conf.color_row' $role $spec)
    end
end
