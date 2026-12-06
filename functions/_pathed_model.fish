# _pathed_model.fish — pathed 的一个模块，由 functions/pathed.fish 在启动时 source。
# 这里不定义 autoload 入口，所以文件名不要求与函数同名。

function _pathed_load
    set -g __pathed_managed $fish_user_paths
    set -g __pathed_tail
    set -g __pathed_dirty 0
    set -g __pathed_hist
    set -g __pathed_ans

    set -l keys
    for p in $__pathed_managed
        set -a keys (_pathed_key $p)
    end
    for p in $PATH
        contains -- (_pathed_key $p) $keys; and continue
        set -a __pathed_tail $p
    end
end

function _pathed_key --argument-names p
    set -l q (string replace -r -- '/+$' '' $p)
    test -z "$q"; and set q /
    if test -d $q
        set -l real (builtin realpath -- $q 2>/dev/null)
        test -n "$real"; and begin
            echo $real
            return 0
        end
    end
    echo $q
end

function _pathed_at --argument-names i
    set -l m (count $__pathed_managed)
    if test $i -le $m
        echo $__pathed_managed[$i]
    else
        echo $__pathed_tail[(math $i - $m)]
    end
end

function _pathed_total
    math (count $__pathed_managed) + (count $__pathed_tail)
end

function _pathed_mark_dirty
    set -g __pathed_dirty 1
end

function _pathed_push_undo
    set -a __pathed_hist (printf '%s\x1e%s' \
        (string join \x1f -- $__pathed_managed) \
        (string join \x1f -- $__pathed_tail))
    while test (count $__pathed_hist) -gt 20
        set -e __pathed_hist[1]
    end
end

function _pathed_unsplit --argument-names s
    test -z "$s"; and return 0
    string split \x1f -- $s
end

function _pathed_parse_indices --argument-names spec
    set -l norm (string replace -r -- '\s+' ' ' (string trim -- $spec))
    set -l out
    for token in (string split ' ' -- (string replace ',' ' ' -- $norm))
        test -z "$token"; and continue
        if string match -qr -- '^\d+-\d+$' $token
            set -l ab (string split '-' -- $token)
            set -l cur $ab[1]
            while test $cur -le $ab[2]
                set -a out $cur
                set cur (math $cur + 1)
            end
        else if string match -qr -- '^\d+$' $token
            set -a out $token
        else
            printf '%s\n' (_pathed_t 'err.bad_index' $token) >&2
            return 1
        end
    end
    if not set -q out[1]
        printf '%s\n' (_pathed_t 'err.need_index') >&2
        return 1
    end
    set -l uniq
    for i in $out
        contains -- $i $uniq; or set -a uniq $i
    end
    set -l total (_pathed_total)
    for i in $uniq
        if test $i -lt 1; or test $i -gt $total
            printf '%s\n' (_pathed_t 'err.range' $i $total) >&2
            return 1
        end
    end
    printf '%s\n' $uniq
end

function _pathed_unique
    set -l keys
    set -l out
    for p in $argv
        set -l k (_pathed_key $p)
        contains -- $k $keys; and continue
        set -a keys $k
        set -a out $p
    end
    set -q out[1]; or return 0
    printf '%s\n' $out
end

function _pathed_sort_desc
    set -l sorted
    for x in $argv
        set -l out
        set -l placed 0
        for y in $sorted
            if test $placed = 0; and test $x -gt $y
                set -a out $x
                set placed 1
            end
            set -a out $y
        end
        test $placed = 0; and set -a out $x
        set sorted $out
    end
    printf '%s\n' $sorted
end

# 显示用：把家目录前缀缩成 ~（不改内部存储的绝对路径）
function _pathed_short --argument-names p
    test -n "$p"; or return 0
    set -l home (string escape --style=regex -- $HOME)
    string replace -r -- '^'$home'(?=/|$)' '~' $p
end
