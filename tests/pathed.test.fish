#!/usr/bin/env fish
# pathed 的回归测试：不依赖 fishtape，直接 `fish tests/pathed.test.fish`
# 每个用例在独立的 XDG_CONFIG_HOME 里跑，不会碰你真实的 fish 配置。

set -g root (mktemp -d)
set -g plugin (realpath (status dirname)/..)
set -g pf $plugin/functions/pathed.fish
set -g fishbin (status fish-path)
set -g pass 0
set -g fail 0

# 会话脚本：PATH 与 fish_user_paths 都由环境变量注入，最后打印状态方便断言
set -g runner $root/session.fish
printf '%s\n' \
    'if test -n "$TEST_FUP"' \
    '    set -U fish_user_paths (string split : -- $TEST_FUP)' \
    end \
    'source $PLUGIN_FILE' \
    'switch "$TEST_MODE"' \
    '    case list' \
    '        pathed --list' \
    '    case config' \
    '        pathed --config' \
    '    case "*"' \
    '        pathed' \
    end \
    'printf "\nRESULT:%s\n" (string join : -- $fish_user_paths)' \
    'printf "PATHRESULT:%s\n" (string join : -- $PATH)' >$runner

# 跑一个会话；tag 唯一，决定独立的 XDG_CONFIG_HOME
function session_raw --argument-names tag path fup
    set -l xdg $root/$tag/xdg
    mkdir -p $xdg/fish
    set -l home $HOME
    if set -q TEST_HOME; and test -n "$TEST_HOME"
        set home $TEST_HOME
    end
    set -l loc zh_CN.UTF-8
    if set -q TEST_LOCALE; and test -n "$TEST_LOCALE"
        set loc $TEST_LOCALE
    end
    printf '%s\n' $argv[4..-1] | env XDG_CONFIG_HOME=$xdg PATH="$path" TEST_FUP="$fup" TEST_MODE="$TEST_MODE" \
        HOME="$home" LANG="$loc" LC_ALL= LC_MESSAGES= PATHED_LANG="$PATHED_LANG" PLUGIN_FILE=$pf $fishbin $runner 2>&1
end

function write_lang --argument-names tag code
    set -l dir $root/$tag/xdg/pathed/lang
    mkdir -p $dir
    printf '%s\n' $argv[3..-1] >$dir/$code.fish
end

function write_config --argument-names tag
    set -l dir $root/$tag/xdg/pathed
    mkdir -p $dir
    printf '%s\n' $argv[2..-1] >$dir/config.fish
end

# PATH 取 $root/<tag>/path 下所有子目录（字典序）
function session --argument-names tag fup
    set -l pdir $root/$tag/path
    mkdir -p $pdir
    set -l p
    for d in (ls $pdir)
        set -a p $pdir/$d
    end
    set -l pstr ''
    test (count $p) -gt 0; and set pstr (string join : $p)
    session_raw $tag "$pstr" "$fup" $argv[3..-1]
end

function fixture --argument-names tag
    for d in $argv[2..-1]
        mkdir -p $root/$tag/path/$d
    end
end

function pick --argument-names key
    set -l hit (string match "$key:*" $argv[2..-1])
    string replace -r -- "^$key:" '' $hit
end

function check --argument-names label expected actual
    if test "$expected" = "$actual"
        set -g pass (math $pass + 1)
        printf '  ok   %s\n' $label
    else
        set -g fail (math $fail + 1)
        printf '  FAIL %s：期望 [%s] 实际 [%s]\n' $label "$expected" "$actual"
    end
end

function check_contains --argument-names label needle
    set -l haystack $argv[3..-1]
    if string match -q "*$needle*" $haystack
        set -g pass (math $pass + 1)
        printf '  ok   %s\n' $label
    else
        set -g fail (math $fail + 1)
        printf '  FAIL %s：输出里找不到「%s」\n' $label $needle
    end
end

echo 'pathed 测试'

# 1. 来源划分：fish_user_paths 会被 fish 前置到 PATH
fixture t1 a b c
set -l out (session t1 $root/t1/path/b l q)
check '可编辑层 = fish_user_paths' $root/t1/path/b (pick RESULT $out)
check '可编辑层排在 PATH 最前' \
    "$root/t1/path/b:$root/t1/path/a:$root/t1/path/c" (pick PATHRESULT $out)

# 2. 删除可编辑条目并保存 → 也从 PATH 消失
fixture t2 a b c
set out (session t2 $root/t2/path/b 'd 1' s q)
check '删除后 fish_user_paths 为空' '' (pick RESULT $out)
check '删除后 PATH 不再包含该条目' "$root/t2/path/a:$root/t2/path/c" (pick PATHRESULT $out)

# 3. 按索引插入 + 原地修改（n1/n2 不在 PATH 里）
fixture t3 a b
mkdir -p $root/t3/extra/n1 $root/t3/extra/n2
set out (session t3 $root/t3/path/a "i 1 $root/t3/extra/n1" "e 2 $root/t3/extra/n2" s q)
check 插入和修改都落到可编辑层 "$root/t3/extra/n1:$root/t3/extra/n2" (pick RESULT $out)
check 'PATH 顺序随之更新' \
    "$root/t3/extra/n1:$root/t3/extra/n2:$root/t3/path/b" (pick PATHRESULT $out)

# 4. 添加已存在（继承层）的路径 → 半自动去重：移动
fixture t4 a b
set out (session t4 $root/t4/path/a "a $root/t4/path/a" m s q)
check 重复路径选择移动后不产生副本 "$root/t4/path/a" (pick RESULT $out)
check 'PATH 中也没有重复' "$root/t4/path/a:$root/t4/path/b" (pick PATHRESULT $out)

# 5. 同样场景选择跳过 → 完全不改动
fixture t5 a b
set out (session t5 $root/t5/path/a "a $root/t5/path/a" s s q)
check '选择跳过时 fish_user_paths 不变' "$root/t5/path/a" (pick RESULT $out)
check 'PATH 保持原样' "$root/t5/path/a:$root/t5/path/b" (pick PATHRESULT $out)

# 6. 继承层只读：d 报错，D 只影响本次会话
fixture t6 a b
set out (session t6 $root/t6/path/a 'd 2' 'D 2' s q)
check_contains 拒绝持久化删除继承条目 '继承自环境，无法持久化删除' $out
check 'D 之后本次 PATH 不含 #2' $root/t6/path/a (pick PATHRESULT $out)
check 'D 不写入 fish_user_paths' $root/t6/path/a (pick RESULT $out)

# 7. 去重向导：PATH 自身有重复
fixture t7 a b
set out (session_raw t7 "$root/t7/path/a:$root/t7/path/a:$root/t7/path/b" '' m '' s q)
check '去重后 PATH 无重复' "$root/t7/path/a:$root/t7/path/b" (pick PATHRESULT $out)

# 8. 撤销
fixture t8 a b
set out (session t8 $root/t8/path/a "a $root/t8/path/b" m u s q)
check 'u 撤销上一次添加' $root/t8/path/a (pick RESULT $out)
check '撤销后 b 只剩继承的一份' "$root/t8/path/a:$root/t8/path/b" (pick PATHRESULT $out)

# 9. 跨进程持久化：第二个 shell 启动时 fish 自动前置 fish_user_paths
fixture t9 a b
mkdir -p $root/t9/extra/x
session_raw t9 $root/t9/path/a '' "i 1 $root/t9/extra/x" s q >/dev/null
set out (session_raw t9 $root/t9/path/b '' l q)
check '新会话自动应用持久化的 fish_user_paths' \
    "$root/t9/extra/x:$root/t9/path/b" (pick PATHRESULT $out)

# 10. 未知命令 / 帮助
fixture t10 a
set out (session t10 '' zzz '?' q)
check_contains 未知命令有提示 未知命令 $out
check_contains '帮助里能看到 d 命令' 'd N' $out

# 11. 配置文件切换语言
fixture t11 a
write_config t11 'set -g pathed_lang en'
set out (session t11 '' l q)
check_contains 配置文件可切换为英文 'entries =' $out

# 12. 环境变量 PATHED_LANG 覆盖配置文件
fixture t12 a
write_config t12 'set -g pathed_lang zh'
set -g PATHED_LANG en
set out (session t12 '' l q)
set -e PATHED_LANG
check_contains 'PATHED_LANG 覆盖配置文件' 'entries =' $out

# 13. 提示符模板与占位符
fixture t13 a
write_config t13 'set -g pathed_prompt "{dirty}[{managed}/{total}]> "'
set -g TEST_MODE config
set out (session t13 '')
set -e TEST_MODE
check_contains 提示符模板里的占位符被展开 '*[0/1]> ' $out

# 14. 主题 none + 单角色覆盖
fixture t14 a
write_config t14 'set -g pathed_theme none' 'set -g pathed_color_index "--bold red"'
set -g TEST_MODE config
set out (session t14 '')
set -e TEST_MODE
check_contains 单角色颜色覆盖主题 '--bold red' $out
check_contains 未覆盖的角色无色 无色 $out

# 15. 未知语言回退
fixture t15 a
set -g PATHED_LANG xx
set out (session t15 '' l q)
set -e PATHED_LANG
check_contains 未知语言有提示 未知语言 $out
check_contains '未知语言回退到 zh' '条 =' $out

# 16. 未知主题回退
fixture t16 a
write_config t16 'set -g pathed_theme nope'
set -g TEST_MODE config
set out (session t16 '')
set -e TEST_MODE
check_contains 未知主题有提示 未知主题 $out
check_contains '未知主题回退到 auto' '主题：auto' $out

# 17. 多组重复、索引交错：每组处理完都要重新扫描
fixture t17 a b z
set out (session_raw t17 "$root/t17/path/a:$root/t17/path/b:$root/t17/path/z:$root/t17/path/b:$root/t17/path/a" '' m '' '' s q)
check 多组去重后不留重复 \
    "$root/t17/path/a:$root/t17/path/b:$root/t17/path/z" (pick PATHRESULT $out)

# 18. 重复索引只删一次
fixture t18 a b
set out (session t18 "$root/t18/path/a:$root/t18/path/b" 'd 1 1' s q)
check 'd 1 1 只删一条' "$root/t18/path/b" (pick RESULT $out)

# 19. 保存前自动去掉 managed 内的重复
fixture t19 a
set out (session t19 $root/t19/path/a "a $root/t19/path/a" x s l q)
check_contains 保存前去重有提示 '保存前自动去掉 1 条重复' $out
check '去重后 fish_user_paths 只剩一条' "$root/t19/path/a" (pick RESULT $out)

# 20. 编辑撞上继承层：默认跳过，x 才写入
fixture t20 a b
set out (session t20 $root/t20/path/a "e 1 $root/t20/path/b" s s q)
check 编辑撞继承层默认跳过 "$root/t20/path/a" (pick RESULT $out)
set out (session_raw t20 "$root/t20/path/a:$root/t20/path/b" "$root/t20/path/a" "e 1 $root/t20/path/b" x s q)
check '选择 x 后确实写入' "$root/t20/path/b" (pick RESULT $out)

# 21. ~ 展开
fixture t21 a
set -g TEST_HOME $root/t21/home
mkdir -p $TEST_HOME
set out (session t21 $root/t21/path/a 'a ~/x' s q)
set -e TEST_HOME
check '添加时展开 ~' "$root/t21/path/a:$root/t21/home/x" (pick RESULT $out)

# 22. EOF 丢弃改动有提示
fixture t22 a
set out (session t22 $root/t22/path/a "a $root/t22/path/a2")
check_contains 'EOF 丢弃改动有提示' 未保存的修改已丢弃 $out

# 23. 配置文件语法错误 → 提示且仍可用
fixture t23 a
write_config t23 'if true'
set -g TEST_MODE list
set out (session t23 '')
set -e TEST_MODE
check_contains 坏配置有提示 配置文件加载失败 $out
check_contains 坏配置不影响使用 PATH $out

# 24. e 0 报用法错误
fixture t24 a
set out (session t24 '' 'e 0 /x' q)
check_contains 'e 0 给出用法提示' '用法 e' $out

# 25. --version
fixture t25 a
set out (session t25 '' 'R' l q)
check_contains 'R 重新加载配置有反馈' 配置已重新载入 $out

# 26. --version（直接调用，不走会话脚本）
set out (env XDG_CONFIG_HOME=$root/t26/xdg $fishbin -c "source $pf; pathed --version" 2>&1)
check_contains 'pathed --version 输出版本号' 'pathed 0.7.0' $out

# 27. auto：按 locale 选语言
fixture t27 a
set -g TEST_LOCALE en_US.UTF-8
set -g TEST_MODE list
set out (session t27 '')
set -e TEST_MODE
set -e TEST_LOCALE
check_contains 'locale=en_US 时自动用英文' 'entries =' $out

fixture t28 a
set -g TEST_LOCALE zh_CN.UTF-8
set -g TEST_MODE list
set out (session t28 '')
set -e TEST_MODE
set -e TEST_LOCALE
check_contains 'locale=zh_CN 时自动用中文' '条 =' $out

# 28. 显式 PATHED_LANG 优先于 locale
fixture t29 a
set -g TEST_LOCALE en_US.UTF-8
set -g PATHED_LANG zh
set -g TEST_MODE list
set out (session t29 '')
set -e TEST_MODE
set -e PATHED_LANG
set -e TEST_LOCALE
check_contains 'PATHED_LANG 优先于 locale' '条 =' $out

# 29. 配置文件里的语言优先于 locale
fixture t30 a
write_config t30 'set -g pathed_lang en'
set -g TEST_LOCALE zh_CN.UTF-8
set -g TEST_MODE list
set out (session t30 '')
set -e TEST_MODE
set -e TEST_LOCALE
check_contains '配置文件语言优先于 locale' 'entries =' $out

# 30. --config 显示 auto 的判定依据
fixture t31 a
set -g TEST_LOCALE zh_CN.UTF-8
set -g TEST_MODE config
set out (session t31 '')
set -e TEST_MODE
set -e TEST_LOCALE
check_contains '--config 显示 auto 依据' 'LANG=zh_CN.UTF-8' $out

# 31. 用户新增语言包（部分词条 + 其余回退）
fixture t32 a
write_lang t32 xx 'set -g __pathed_msg_user_xx "render.header=XX %d/%d/%d"'
write_config t32 'set -g pathed_lang xx'
set -g TEST_MODE list
set out (session t32 '')
set -e TEST_MODE
check_contains 自定义语言包生效 'XX 1/0/1' $out
check_contains '未翻译的 key 按 en → zh 回退' 'only the editable layer' $out

# 32. 用户语言包覆盖内置 zh 的单个 key
fixture t33 a
write_lang t33 zh 'set -g __pathed_msg_user_zh "render.header=覆盖 %d/%d/%d"'
write_config t33 'set -g pathed_lang zh'
set -g TEST_MODE list
set out (session t33 '')
set -e TEST_MODE
check_contains 覆盖内置词条生效 '覆盖 1/0/1' $out
check_contains '其余词条仍用内置 zh' '只有「可编辑层」' $out

# 33. 自定义 locale 映射规则
fixture t34 a
write_config t34 'set -g pathed_lang_map "en_US*=zh"'
set -g TEST_LOCALE en_US.UTF-8
set -g TEST_MODE list
set out (session t34 '')
set -e TEST_MODE
set -e TEST_LOCALE
check_contains 自定义映射规则生效 '条 =' $out

# 34. --dump-lang 导出可用语言包
set out (env XDG_CONFIG_HOME=$root/t35/xdg $fishbin -c "source $pf; pathed --dump-lang en" 2>&1)
check_contains 'dump 输出语言包变量名' 'set -g __pathed_msg_user_en' $out
check_contains 'dump 输出包含词条' 'usage.head=Usage:' $out

# 35. dump 不存在的语言
set out (env XDG_CONFIG_HOME=$root/t36/xdg $fishbin -c "source $pf; pathed --dump-lang zz" 2>&1)
check_contains 'dump 不存在的语言会报错' 没有这个语言包 $out

# 36. 内置日语包：locale 自动检测
fixture t37 a
set -g TEST_LOCALE ja_JP.UTF-8
set -g TEST_MODE list
set out (session t37 '')
set -e TEST_MODE
set -e TEST_LOCALE
check_contains 'LANG=ja_JP 自动用日语' '件 =' $out

# 37. 内置世界语包：locale 自动检测
fixture t38 a
set -g TEST_LOCALE eo.UTF-8
set -g TEST_MODE list
set out (session t38 '')
set -e TEST_MODE
set -e TEST_LOCALE
check_contains 'LANG=eo 自动用世界语' 'eroj =' $out

# 38. 显式指定日语
fixture t39 a
write_config t39 'set -g pathed_lang ja'
set -g TEST_MODE list
set out (session t39 '')
set -e TEST_MODE
check_contains 'pathed_lang ja 生效' '件 =' $out

# 39. dump 内置日语包
set out (env XDG_CONFIG_HOME=$root/t40/xdg $fishbin -c "source $pf; pathed --dump-lang ja" 2>&1)
check_contains 'dump ja 输出变量名' 'set -g __pathed_msg_user_ja' $out
check_contains 'dump ja 输出日文词条' 'render.header=PATH %d 件' $out

# 40. 保存前的自动整理可以用 u 撤回
fixture t41 a
set out (session t41 $root/t41/path/a "a $root/t41/path/a" x s u l q)
check_contains 保存前的整理可撤销 '(重复 #' $out

# 41. 渲染底部汇总行
fixture t42 a
set -g TEST_MODE list
set out (session t42 '')
set -e TEST_MODE
check_contains 底部有汇总行 '可编辑 0 · 继承 1' $out

# 42. V 切换刷新方式
fixture t43 a
set out (session t43 '' 'V' q)
check_contains 'V 切换到清屏刷新' '刷新方式：清屏刷新' $out

# 43. L 交互式切换语言
fixture t44 a
set -g TEST_LOCALE en_US.UTF-8
set out (session t44 '' L zh n q)
set -e TEST_LOCALE
check_contains 'L 切换后立刻用中文' '条 =' $out

# 44. L 选择写入配置文件，并跨会话生效
fixture t45 a
mkdir -p $root/t45/xdg/pathed
set -g TEST_LOCALE en_US.UTF-8
session t45 '' L ja y q >/dev/null
set -e TEST_LOCALE
set -l cfg (string collect < $root/t45/xdg/pathed/config.fish)
check_contains 语言写进了配置文件的受管块 'set -g pathed_lang ja' $cfg
set -g TEST_LOCALE en_US.UTF-8
set -g TEST_MODE list
set out (session t45 '')
set -e TEST_MODE
set -e TEST_LOCALE
check_contains 新会话按配置用日语 '件 =' $out

# 45. --config 显示刷新方式
fixture t46 a
set -g TEST_MODE config
set out (session t46 '')
set -e TEST_MODE
check_contains '--config 显示刷新方式' '刷新方式：append' $out

# 46. ? 帮助不被清屏冲掉（sticky，不重绘）
fixture t47 a
set out (session t47 '' '?' q)
set -l hits (string match -a -- 'PATH 1 条*' $out)
check 帮助输出后不重绘列表 1 (count $hits)

# 47. S 菜单改主题
fixture t48 a
set out (session t48 '' S 2 3 q q)
check_contains 'S 菜单可以改主题' '主题已切换：light' $out

# 48. S 菜单保存设置
fixture t49 a
mkdir -p $root/t49/xdg/pathed
session t49 '' S 2 3 7 q q >/dev/null
set -l cfg (string collect < $root/t49/xdg/pathed/config.fish)
check_contains 'S 菜单写入了受管块' '# >>> pathed: settings >>>' $cfg
check_contains 保存的主题正确 'set -g pathed_theme light' $cfg

# 49. S 菜单改刷新方式
fixture t50 a
set out (session t50 '' S 3 2 q q)
check_contains 'S 菜单可以改刷新方式' 清屏刷新 $out

# 50. S 菜单改颜色
fixture t51 a
set out (session t51 '' S 5 1 2 q q)
check_contains 'S 菜单可以改颜色' '已设置 index' $out

# 51. 列表里家目录缩略成 ~
fixture t52 a
set -g TEST_HOME $root/t52/home
mkdir -p $TEST_HOME/bin
set out (session_raw t52 "$TEST_HOME/bin:/usr/bin" '' l q)
set -e TEST_HOME
check_contains '家目录显示成 ~' '~/bin' $out

echo
printf '%d 通过，%d 失败\n' $pass $fail
rm -rf $root
test $fail -eq 0
