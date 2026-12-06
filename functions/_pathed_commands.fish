# _pathed_commands.fish — pathed 的一个模块，由 functions/pathed.fish 在启动时 source。
# 这里不定义 autoload 入口，所以文件名不要求与函数同名。

function _pathed_unquote --argument-names s
    set -l q (string trim -- $s)
    string match -qr -- '^".*"$|^\x27.*\x27$' $q
    and set q (string sub -s 2 -e -1 -- $q)
    string replace -r -- '^~(?=/|$)' $HOME $q
end

function _pathed_insert_path --argument-names at p
    set -l all $__pathed_managed $__pathed_tail
    set -l key (_pathed_key $p)
    set -l found 0
    set -l i 0
    for p2 in $all
        set i (math $i + 1)
        if test "$(_pathed_key $p2)" = "$key"
            set found $i
            break
        end
    end

    if test $found -gt 0
        set -l fm0 (count $__pathed_managed)
        if test $found -eq $at; and test $found -le $fm0
            printf '%s\n' (_pathed_t 'op.at' $found)
            return 0
        end
        printf '%s\n' (_pathed_t 'op.exists' $found (_pathed_short $all[$found]))
        _pathed_prompt (_pathed_t 'op.move_prompt') s
        set -l ans (string lower -- $__pathed_ans)
        switch $ans
            case s skip ''
                printf '%s\n' (_pathed_t 'op.skipped')
                return 0
            case x
                _pathed_push_undo
            case '*'
                _pathed_push_undo
                set -l fm (count $__pathed_managed)
                if test $found -le $fm
                    set -e __pathed_managed[$found]
                else
                    set -e __pathed_tail[(math $found - $fm)]
                end
                test $found -lt $at; and set at (math $at - 1)
        end
    else
        _pathed_push_undo
    end

    set -l mm (count $__pathed_managed)
    test $at -gt (math $mm + 1); and set at (math $mm + 1)
    test $at -lt 1; and set at 1
    set -l before
    set -l after
    test $at -gt 1; and set before $__pathed_managed[1..(math $at - 1)]
    set after $__pathed_managed[(math $at)..-1]
    set -g __pathed_managed $before $p $after
    _pathed_mark_dirty
    printf '%s\n' (_pathed_paint ok (_pathed_t 'op.added' $at (_pathed_short $p)))
end

function _pathed_cmd_delete --argument-names spec
    set -l idxs (_pathed_parse_indices $spec)
    or return 1

    set -l m (count $__pathed_managed)
    set -l blocked
    for i in $idxs
        test $i -gt $m; and set -a blocked $i
    end
    if set -q blocked[1]
        printf '%s\n' (_pathed_t 'err.inherited_del' (string join ' #' $blocked)) >&2
        printf '%s\n' (_pathed_t 'err.inherited_del_hint') >&2
        return 1
    end

    _pathed_push_undo
    for i in (_pathed_sort_desc $idxs)
        printf '%s\n' (_pathed_paint err (_pathed_t 'op.deleted' $i (_pathed_short $__pathed_managed[$i])))
        set -e __pathed_managed[$i]
    end
    _pathed_mark_dirty
end

function _pathed_cmd_force_delete --argument-names spec
    set -l idxs (_pathed_parse_indices $spec)
    or return 1

    set -l m (count $__pathed_managed)
    set -l inherited
    for i in $idxs
        if test $i -le $m
            printf '%s\n' (_pathed_t 'err.force_managed' $i) >&2
            return 1
        end
        set -a inherited $i
    end

    _pathed_push_undo
    for i in (_pathed_sort_desc $inherited)
        set -l j (math $i - $m)
        printf '%s\n' (_pathed_paint err (_pathed_t 'op.deleted_session' $i (_pathed_short $__pathed_tail[$j])))
        set -e __pathed_tail[$j]
    end
    _pathed_mark_dirty
end

function _pathed_cmd_add --argument-names p
    set p (_pathed_unquote $p)
    if test -z "$p"
        printf '%s\n' (_pathed_t 'err.add_usage') >&2
        return 1
    end
    _pathed_insert_path (math (count $__pathed_managed) + 1) $p
end

function _pathed_cmd_insert --argument-names spec
    set -l at (string match -r -- '^\d+' $spec)
    set -l p (_pathed_unquote (string replace -r -- '^\d+\s*' '' $spec))
    if test -z "$at"; or test -z "$p"
        printf '%s\n' (_pathed_t 'err.insert_usage') >&2
        return 1
    end
    set -l max (math (count $__pathed_managed) + 1)
    if test $at -lt 1; or test $at -gt $max
        printf '%s\n' (_pathed_t 'err.insert_range' $max) >&2
        return 1
    end
    _pathed_insert_path $at $p
end

function _pathed_cmd_edit --argument-names spec
    set -l i (string match -r -- '^\d+' $spec)
    if test -z "$i"
        printf '%s\n' (_pathed_t 'err.edit_usage') >&2
        return 1
    end
    if test $i -lt 1; or test $i -gt (count $__pathed_managed)
        test $i -lt 1; and begin
            printf '%s\n' (_pathed_t 'err.edit_usage') >&2
            return 1
        end
        printf '%s\n' (_pathed_t 'err.edit_inherited' $i) >&2
        printf '%s\n' (_pathed_t 'err.edit_inherited_hint') >&2
        return 1
    end

    set -l old $__pathed_managed[$i]
    set -l new (_pathed_unquote (string replace -r -- '^\d+\s*' '' $spec))
    if test -z "$new"
        printf '%s\n' (_pathed_t 'edit.current' $i $old)
        _pathed_prompt (_pathed_t 'edit.prompt') ''
        set new (_pathed_unquote $__pathed_ans)
    end
    if test -z "$new"
        printf '%s\n' (_pathed_t 'edit.cancel')
        return 0
    end
    if test "$(_pathed_key $new)" = "$(_pathed_key $old)"
        printf '%s\n' (_pathed_t 'edit.same')
        return 0
    end

    set -l all $__pathed_managed $__pathed_tail
    set -l key (_pathed_key $new)
    set -l dup 0
    set -l j 0
    for p2 in $all
        set j (math $j + 1)
        test $j -eq $i; and continue
        if test "$(_pathed_key $p2)" = "$key"
            set dup $j
            break
        end
    end
    if test $dup -gt 0
        printf '%s\n' (_pathed_t 'op.exists' $dup (_pathed_short $all[$dup]))
        _pathed_prompt (_pathed_t 'op.edit_dup_prompt') s
        if not string match -qr -- '^[xX]' $__pathed_ans
            printf '%s\n' (_pathed_t 'op.skipped')
            return 0
        end
    end

    _pathed_push_undo
    set -g __pathed_managed[$i] $new
    _pathed_mark_dirty
    printf '%s\n' (_pathed_paint ok (_pathed_t 'op.edited' $i (_pathed_short $old) (_pathed_short $new)))
end

function _pathed_cmd_dedup
    set -l skipped
    set -l changed 0
    set -l announced 0

    # 每处理完一组就重新扫描：删除会让后面的索引位移，
    # 缓存下来的分组在下一次就会指向错误的条目。
    while true
        set -l all $__pathed_managed $__pathed_tail
        set -l keys
        for p in $all
            set -a keys (_pathed_key $p)
        end

        set -l group
        set -l gkey
        set -l i 0
        for k in $keys
            set i (math $i + 1)
            contains -- $k $skipped; and continue
            set -l g $i
            set -l j (math $i + 1)
            while test $j -le (count $keys)
                test "$keys[$j]" = "$k"; and set -a g $j
                set j (math $j + 1)
            end
            if test (count $g) -gt 1
                set group $g
                set gkey $k
                break
            end
        end

        if not set -q group[1]
            break
        end

        if test $announced = 0
            printf '%s\n' (_pathed_t 'dedup.head')
            set announced 1
        end

        set -l m0 (count $__pathed_managed)
        echo
        for i in $group
            set -l layer (_pathed_t 'dedup.inherited')
            test $i -le $m0; and set layer (_pathed_t 'dedup.managed')
            printf '%s\n' (_pathed_t 'dedup.row' $i $layer $all[$i])
        end

        _pathed_prompt (_pathed_t 'dedup.prompt' $group[1]) s
        set -l ans $__pathed_ans
        if test "$ans" = s; or test "$ans" = skip
            printf '%s\n' (_pathed_t 'dedup.skipped')
            set -a skipped $gkey
            continue
        end
        test -z "$ans"; and set ans $group[1]
        if not contains -- $ans $group
            printf '%s\n' (_pathed_t 'dedup.notgroup' $ans) >&2
            set -a skipped $gkey
            continue
        end

        set -l drop
        for i in $group
            test $i -ne $ans; and set -a drop $i
        end
        if not set -q drop[1]
            set -a skipped $gkey
            continue
        end

        _pathed_push_undo
        for i in (_pathed_sort_desc $drop)
            if test $i -le (count $__pathed_managed)
                printf '%s\n' (_pathed_paint err (_pathed_t 'op.deleted' $i (_pathed_short $__pathed_managed[$i])))
                set -e __pathed_managed[$i]
            else
                set -l j (math $i - (count $__pathed_managed))
                printf '%s\n' (_pathed_paint err (_pathed_t 'op.deleted_session' $i (_pathed_short $__pathed_tail[$j])))
                set -e __pathed_tail[$j]
            end
            set changed 1
        end
        _pathed_mark_dirty
        printf '%s\n' (_pathed_paint ok (_pathed_t 'dedup.kept' $ans))
    end

    if test $announced = 0
        printf '%s\n' (_pathed_t 'dedup.none')
    else if test $changed = 0
        printf '%s\n' (_pathed_t 'dedup.nochange')
    end
end

function _pathed_cmd_save
    # fish 写 fish_user_paths 时会自动去重，这里先对齐，避免保存后 PATH 与变量不一致
    set -l uniq (_pathed_unique $__pathed_managed)
    set -l dropped (math (count $__pathed_managed) - (count $uniq))

    # fish 重建 PATH 时，同名条目只会保留 fish_user_paths 里那份；
    # 这里先按同样规则把被遮蔽的继承条目从缓冲里去掉，保证保存后看到的就是实际 PATH。
    set -l mkeys
    for p in $uniq
        set -a mkeys (_pathed_key $p)
    end
    set -l tail
    for p in $__pathed_tail
        contains -- (_pathed_key $p) $mkeys; and continue
        set -a tail $p
    end
    set -l shadowed (math (count $__pathed_tail) - (count $tail))

    # 自动整理改了缓冲，先存一份快照，u 才能真的撤回到整理前
    if test $dropped -gt 0; or test $shadowed -gt 0
        _pathed_push_undo
    end

    if test $dropped -gt 0
        set -g __pathed_managed $uniq
        printf '%s\n' (_pathed_t 'save.deduped' $dropped)
    end
    if test $shadowed -gt 0
        set -g __pathed_tail $tail
        printf '%s\n' (_pathed_t 'save.shadowed' $shadowed)
    end

    if set -q __pathed_managed[1]
        set -U fish_user_paths $__pathed_managed
    else
        set -U fish_user_paths
    end
    set -gx PATH $__pathed_managed $__pathed_tail
    set -g __pathed_dirty 0
    printf '%s\n' (_pathed_paint ok (_pathed_t 'save.done' (count $__pathed_managed) (count $PATH)))
end

function _pathed_cmd_undo
    if not set -q __pathed_hist[1]
        printf '%s\n' (_pathed_t 'undo.none') >&2
        return 1
    end
    set -l snap $__pathed_hist[-1]
    set -e __pathed_hist[-1]
    set -l parts (string split \x1e -- $snap)
    set -g __pathed_managed (_pathed_unsplit $parts[1])
    set -g __pathed_tail (_pathed_unsplit $parts[2])
    _pathed_mark_dirty
    printf '%s\n' (_pathed_t 'undo.done')
end

function _pathed_cmd_reload_config
    # 清掉已缓存的文案表，改过语言包后 R 就能生效
    for v in (set --names | string match -er '^__pathed_msg_')
        set -e -g $v
    end
    _pathed_load_config
    printf '%s\n' (_pathed_paint ok (_pathed_t 'conf.reloaded'))
end

function _pathed_cmd_reload
    if test "$__pathed_dirty" = 1
        _pathed_prompt (_pathed_t 'reload.confirm') n
        if not string match -qr -- '^[yY]' $__pathed_ans
            printf '%s\n' (_pathed_t 'reload.cancel')
            return 0
        end
    end
    _pathed_load
    printf '%s\n' (_pathed_t 'reload.done')
end

function _pathed_cmd_quit
    if test "$__pathed_dirty" = 1
        _pathed_prompt (_pathed_t 'quit.prompt') d
        switch (string lower -- $__pathed_ans)
            case s
                _pathed_cmd_save
            case c
                printf '%s\n' (_pathed_t 'quit.continue')
                return 0
            case '*'
                printf '%s\n' (_pathed_t 'quit.discard')
        end
    end
    return 1
end

# 交互式切换语言，并可选写回配置文件
function _pathed_cmd_lang
    set -l langs (_pathed_available_langs)
    if not set -q langs[1]
        printf '%s\n' (_pathed_t 'lang.none') >&2
        return 1
    end

    printf '%s\n' (_pathed_t 'lang.list_head')
    set -l i 0
    for l in $langs
        set i (math $i + 1)
        set -l mark ' '
        test "$l" = "$__pathed_lang"; and set mark '*'
        printf '  %s%d) %s\n' $mark $i $l
    end

    _pathed_prompt (_pathed_t 'lang.pick') ''
    set -l ans (string trim -- $__pathed_ans)
    if test -z "$ans"
        printf '%s\n' (_pathed_t 'lang.cancel')
        return 0
    end

    set -l code $ans
    if string match -qr -- '^\d+$' $ans
        set code $langs[$ans]
    end
    if not contains -- "$code" $langs
        printf '%s\n' (_pathed_t 'lang.unknown' $ans) >&2
        return 1
    end

    set -g pathed_lang $code
    set -g __pathed_lang $code
    printf '%s\n' (_pathed_t 'lang.applied' $code)

    _pathed_prompt (_pathed_t 'lang.persist_prompt') n
    if string match -qir -- '^y' $__pathed_ans
        if _pathed_persist_lang $code
            printf '%s\n' (_pathed_t 'lang.persisted' (_pathed_short (_pathed_config_file)))
        else
            printf '%s\n' (_pathed_t 'lang.persist_failed' (_pathed_short (_pathed_config_file))) >&2
        end
    end
end

# 在“追加输出”和“清屏重画”之间切换（仅当前会话）
function _pathed_cmd_refresh
    if test "$__pathed_refresh" = clear
        set -g __pathed_refresh append
        set -g pathed_refresh append
    else
        set -g __pathed_refresh clear
        set -g pathed_refresh clear
    end
    printf '%s\n' (_pathed_t 'refresh.applied' (_pathed_t "refresh.$__pathed_refresh"))
end

# 跑一条命令；失败时标记 sticky，避免清屏把错误信息冲掉
function _pathed_run --argument-names fn
    $fn $argv[2..-1]
    or set -g __pathed_skip_render 1
end

# 通用编号菜单：结果放 __pathed_menu_choice（0 = 取消/q）
function _pathed_menu --argument-names title
    set -g __pathed_menu_choice 0
    printf '%s\n' $title
    set -l i 0
    for item in $argv[2..-1]
        set i (math $i + 1)
        printf '  %d) %s\n' $i $item
    end
    _pathed_prompt (_pathed_t 'menu.pick') ''
    set -l ans (string trim -- $__pathed_ans)
    if test -z "$ans"; or test "$ans" = q
        return 0
    end
    if not string match -qr -- '^\d+$' $ans
        printf '%s\n' (_pathed_t 'menu.unknown' $ans) >&2
        return 1
    end
    if test $ans -lt 1; or test $ans -gt $i
        printf '%s\n' (_pathed_t 'menu.unknown' $ans) >&2
        return 1
    end
    set -g __pathed_menu_choice $ans
    return 0
end

# S：设置菜单（二级）
function _pathed_cmd_settings
    while true
        _pathed_menu (_pathed_t 'menu.title') \
            (_pathed_t 'menu.lang' $__pathed_lang) \
            (_pathed_t 'menu.theme' $__pathed_theme) \
            (_pathed_t 'menu.refresh' (_pathed_t "refresh.$__pathed_refresh")) \
            (_pathed_t 'menu.prompt' "$pathed_prompt") \
            (_pathed_t 'menu.color') \
            (_pathed_t 'menu.config' (_pathed_short (_pathed_config_file))) \
            (_pathed_t 'menu.save')
        or return 1
        switch $__pathed_menu_choice
            case 0
                return 0
            case 1
                _pathed_cmd_lang
            case 2
                _pathed_cmd_theme_menu
            case 3
                _pathed_cmd_refresh_menu
            case 4
                _pathed_cmd_prompt_menu
            case 5
                _pathed_cmd_color_menu
            case 6
                printf '%s\n' (_pathed_t 'menu.config_line' (_pathed_short (_pathed_config_file)))
            case 7
                if _pathed_persist_settings
                    printf '%s\n' (_pathed_t 'menu.saved' (_pathed_short (_pathed_config_file)))
                else
                    printf '%s\n' (_pathed_t 'menu.save_failed' (_pathed_short (_pathed_config_file))) >&2
                end
        end
    end
end

function _pathed_cmd_theme_menu
    set -l opts auto dark light none mono
    set -l labels
    for o in $opts
        set -l mark ' '
        test "$o" = "$__pathed_theme"; and set mark '*'
        set -a labels "$mark$o"
    end
    _pathed_menu (_pathed_t 'theme.title') $labels
    or return 1
    test $__pathed_menu_choice = 0; and return 0
    set -l v $opts[$__pathed_menu_choice]
    set -g pathed_theme $v
    set -g __pathed_theme $v
    printf '%s\n' (_pathed_t 'theme.applied' $v)
end

function _pathed_cmd_refresh_menu
    set -l opts append clear
    set -l labels
    for o in $opts
        set -l mark ' '
        test "$o" = "$__pathed_refresh"; and set mark '*'
        set -a labels "$mark"(_pathed_t "refresh.$o")
    end
    _pathed_menu (_pathed_t 'refresh.title') $labels
    or return 1
    test $__pathed_menu_choice = 0; and return 0
    set -l v $opts[$__pathed_menu_choice]
    set -g pathed_refresh $v
    set -g __pathed_refresh $v
    printf '%s\n' (_pathed_t 'refresh.applied' (_pathed_t "refresh.$v"))
end

function _pathed_cmd_prompt_menu
    set -l presets '{dirty}pathed> ' '{dirty}[{managed}/{total}]> ' '{dirty}{cwd}> '
    set -l labels
    for p in $presets
        set -a labels $p
    end
    set -a labels (_pathed_t 'prompt.custom')
    _pathed_menu (_pathed_t 'prompt.title') $labels
    or return 1
    test $__pathed_menu_choice = 0; and return 0
    set -l idx $__pathed_menu_choice
    if test $idx -eq (math (count $presets) + 1)
        _pathed_prompt (_pathed_t 'prompt.custom') ''
        set -l v (string trim -- $__pathed_ans)
        test -z "$v"; and return 0
        set -g pathed_prompt $v
    else
        set -g pathed_prompt $presets[$idx]
    end
    printf '%s\n' (_pathed_t 'prompt.applied')
end

function _pathed_cmd_color_menu
    set -l roles index dim warn dup ok prompt err
    set -l labels
    for r in $roles
        set -a labels (string trim -- (_pathed_t 'conf.color_row' $r (_pathed_color $r)))
    end
    _pathed_menu (_pathed_t 'color.title') $labels
    or return 1
    test $__pathed_menu_choice = 0; and return 0
    set -l role $roles[$__pathed_menu_choice]

    set -l vals '' red green yellow blue magenta cyan brblack '--bold white' '--bold cyan'
    set -l labels2
    for v in $vals
        if test -z "$v"
            set -a labels2 (_pathed_t 'color.default')
        else
            set -a labels2 $v
        end
    end
    _pathed_menu (_pathed_t 'color.value_title' $role) $labels2
    or return 1
    test $__pathed_menu_choice = 0; and return 0
    set -l v $vals[$__pathed_menu_choice]
    set -l var pathed_color_$role
    if test -z "$v"
        set -g $var
    else
        set -g $var $v
    end
    printf '%s\n' (_pathed_t 'color.applied' $role)
end
