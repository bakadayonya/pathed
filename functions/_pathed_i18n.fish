# _pathed_i18n.fish — pathed 的一个模块，由 functions/pathed.fish 在启动时 source。
# 这里不定义 autoload 入口，所以文件名不要求与函数同名。

function _pathed_lang_dir
    if set -q PATHED_LANG_DIR; and test -n "$PATHED_LANG_DIR"
        echo $PATHED_LANG_DIR
        return 0
    end
    if set -q XDG_CONFIG_HOME; and test -n "$XDG_CONFIG_HOME"
        echo $XDG_CONFIG_HOME/pathed/lang
    else
        echo $HOME/.config/pathed/lang
    end
end

function _pathed_lang_file --argument-names lang
    echo (_pathed_lang_dir)/$lang.fish
end

function _pathed_load_lang --argument-names lang
    set -l table __pathed_msg_$lang
    set -q $table; and return 0

    set -l bfile $__pathed_functions_dir/_pathed_msgs_$lang.fish
    if test -f $bfile
        source $bfile
        set -l loader _pathed_msgs_$lang
        functions -q $loader; and $loader
    end

    set -l ufile (_pathed_lang_file $lang)
    if test -f $ufile
        if _pathed_source_checked $ufile
            set -l utable __pathed_msg_user_$lang
            if set -q $utable
                set -g $table $$utable $$table
            end
        else
            printf '%s\n' (_pathed_t 'err.lang_pack' $ufile) >&2
        end
    end
    return 0
end

function _pathed_lang_available --argument-names lang
    test -n "$lang"; or return 1
    set -l table __pathed_msg_$lang
    set -q $table; and return 0
    test -f (_pathed_lang_file $lang); and return 0
    test -f $__pathed_functions_dir/_pathed_msgs_$lang.fish; and return 0
    return 1
end

function _pathed_lang_for_locale --argument-names loc
    set -l map $pathed_lang_map
    set -q map[1]; or set map 'zh*=zh' 'ja*=ja' 'eo*=eo'
    for rule in $map
        set -l parts (string split -m1 '=' -- $rule)
        test (count $parts) -eq 2; or continue
        set -l pat (string trim -- $parts[1])
        set -l lang (string trim -- $parts[2])
        test -n "$pat"; or continue
        if string match -qi -- $pat $loc
            echo $lang
            return 0
        end
    end
    echo en
end

function _pathed_fmt --argument-names fmt
    set -l n (count (string match -ar -- '%[-+ 0#]*[0-9]*(\.[0-9]+)?[sdif]' $fmt))
    if test $n -eq 0
        printf '%s' $fmt
        return 0
    end
    set -l use
    set -l i 0
    for a in $argv[2..-1]
        set i (math $i + 1)
        test $i -le $n; and set -a use $a
    end
    printf $fmt $use
end

function _pathed_t --argument-names key
    set -l lang $__pathed_lang
    test -n "$lang"; or set lang zh
    _pathed_load_lang $lang

    set -l table __pathed_msg_$lang
    set -l hit
    set -q $table; and set hit (string match -- "$key=*" $$table)

    # 缺 key 时按 en → zh 兜底，方便只有部分词条的第三方语言包
    if not set -q hit[1]
        for fb in en zh
            test "$fb" = "$lang"; and continue
            _pathed_load_lang $fb
            set -l ftable __pathed_msg_$fb
            set -q $ftable; or continue
            set hit (string match -- "$key=*" $$ftable)
            set -q hit[1]; and break
        end
    end

    set -q hit[1]; or set hit "$key="
    _pathed_fmt (string replace -r -- '^[^=]*=' '' $hit[1]) $argv[2..-1]
end

function _pathed_dump_lang --argument-names lang
    _pathed_load_lang $lang
    set -l table __pathed_msg_$lang
    if not set -q $table
        printf '%s\n' (_pathed_t 'err.no_lang' $lang) >&2
        return 1
    end
    echo "# pathed $__pathed_version 语言包：$lang"
    echo "# 保存为 "(_pathed_lang_dir)"/<code>.fish，把 $lang 换成目标语言代码后翻译每行右侧文本"
    echo "set -g __pathed_msg_user_$lang \\"
    set -l entries $$table
    set -l n (count $entries)
    set -l i 0
    for e in $entries
        set i (math $i + 1)
        if test $i -lt $n
            echo "    "(string escape -- $e)" \\"
        else
            echo "    "(string escape -- $e)
        end
    end
end

# 列出可用语言：内置包 + 用户目录里的包
function _pathed_available_langs
    set -l out
    for f in $__pathed_functions_dir/_pathed_msgs_*.fish
        test -f $f; or continue
        set -l c (string replace -r -- '.*/_pathed_msgs_(.*)\.fish$' '$1' $f)
        contains -- $c $out; or set -a out $c
    end
    for f in (_pathed_lang_dir)/*.fish
        test -f $f; or continue
        set -l c (string replace -r -- '.*/(.*)\.fish$' '$1' $f)
        contains -- $c $out; or set -a out $c
    end
    printf '%s\n' $out
end

# 把一个设置写进配置文件的受管块（保留文件其余内容，迁移旧的 language 块）
function _pathed_persist_setting --argument-names key value
    set -l file (_pathed_config_file)
    set -l dir (string replace -r -- '/[^/]*$' '' $file)
    if test -n "$dir"; and not test -d $dir
        command mkdir -p -- $dir
        or return 1
    end

    set -l begin '# >>> pathed: settings >>>'
    set -l end '# <<< pathed: settings <<<'
    set -l old_begin '# >>> pathed: language >>>'
    set -l old_end '# <<< pathed: language <<<'

    set -l lines
    test -f $file; and set lines (string split \n -- (string collect < $file))

    set -l out
    set -l block
    set -l skip 0
    for line in $lines
        if test "$line" = "$begin"; or test "$line" = "$old_begin"
            set skip 1
            continue
        end
        if test "$line" = "$end"; or test "$line" = "$old_end"
            set skip 0
            continue
        end
        if test $skip = 1
            set -l m (string match -r -- '^set -g (\S+) ' $line)
            if set -q m[2]; and test "$m[2]" = "$key"
                continue
            end
            set -a block $line
            continue
        end
        set -a out $line
    end

    while set -q out[1]; and test -z "$out[-1]"
        set -e out[-1]
    end
    if set -q out[1]
        set -a out ''
    end
    set -a out $begin
    for line in $block
        set -a out $line
    end
    set -a out "set -g $key "(string escape -- $value)
    set -a out $end

    printf '%s\n' $out >$file
end

function _pathed_persist_lang --argument-names code
    _pathed_persist_setting pathed_lang $code
end

# 保存当前所有设置（语言/主题/刷新/提示符 + 颜色覆盖）
function _pathed_persist_settings
    set -l failed 0
    for pair in "pathed_lang=$pathed_lang" "pathed_theme=$pathed_theme" \
        "pathed_refresh=$pathed_refresh" "pathed_prompt=$pathed_prompt"
        set -l p (string split -m1 '=' -- $pair)
        _pathed_persist_setting $p[1] $p[2]
        or set failed 1
    end
    for role in index dim warn dup ok prompt err
        set -l var pathed_color_$role
        if set -q $var
            _pathed_persist_setting $var $$var
            or set failed 1
        end
    end
    return $failed
end
