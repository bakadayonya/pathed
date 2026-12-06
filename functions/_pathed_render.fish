# _pathed_render.fish — pathed 的一个模块，由 functions/pathed.fish 在启动时 source。
# 这里不定义 autoload 入口，所以文件名不要求与函数同名。

function _pathed_render
    set -l m (count $__pathed_managed)
    set -l t (count $__pathed_tail)
    set -l all $__pathed_managed $__pathed_tail
    set -l keys
    for p in $all
        set -a keys (_pathed_key $p)
    end

    # 刷新方式：append（默认，追加输出）/ clear（清屏重画）
    if test "$__pathed_refresh" = clear; and isatty stdout
        printf '\e[H\e[2J'
    else
        printf '\n'
    end

    # 命令替换无输出时得到的是空列表，直接喂给 printf 会让参数错位，先补成空串
    set -l c_off (_pathed_off)
    set -q c_off[1]; or set c_off ''
    set -l c_idx (_pathed_c index)
    set -q c_idx[1]; or set c_idx ''
    set -l c_dim (_pathed_c dim)
    set -q c_dim[1]; or set c_dim ''
    set -l c_warn (_pathed_c warn)
    set -q c_warn[1]; or set c_warn ''
    set -l c_dup (_pathed_c dup)
    set -q c_dup[1]; or set c_dup ''

    printf '%s%s%s\n' $c_dim (_pathed_t 'render.header' (count $all) $m $t) $c_off
    printf '%s%s%s\n' $c_dim (_pathed_t 'render.note') $c_off

    if not set -q all[1]
        printf '%s%s%s\n' $c_dim (_pathed_t 'render.empty') $c_off
        return 0
    end

    set -l width (string length -- (count $all))
    test $width -lt 2; and set width 2
    set -l dups 0
    set -l missing 0
    set -l i 0
    for p in $all
        set i (math $i + 1)

        if test $i = (math $m + 1); and test $t -gt 0
            printf '%s%s%s\n' $c_dim (_pathed_t 'render.sep') $c_off
        end

        set -l notes
        if not test -d $p
            set missing (math $missing + 1)
            set -a notes (printf '%s%s%s' $c_warn (_pathed_t 'render.missing') $c_off)
        end
        set -l j 0
        for k in $keys
            set j (math $j + 1)
            if test $j -ne $i; and test "$k" = "$keys[$i]"
                set dups (math $dups + 1)
                set -a notes (printf '%s%s%s' $c_dup (_pathed_t 'render.dup' $j) $c_off)
                break
            end
        end

        set -l marker ' '
        test $i -le $m; and set marker '+'
        set -l num $i
        set -l pad (math $width - (string length -- $i))
        while test $pad -gt 0
            set num " $num"
            set pad (math $pad - 1)
        end
        printf '  %s%s%s%s  %s  %s\n' $c_idx $marker $num $c_off (_pathed_short $p) (string join ' ' $notes)
    end

    printf '%s%s%s\n' $c_dim (_pathed_t 'render.summary' $m $t $dups $missing) $c_off
end
