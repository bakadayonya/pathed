set -g __pathed_version '0.3.0'

function pathed --description '交互式编辑 PATH（持久化到 fish_user_paths）'
    argparse h/help l/list c/config v/version -- $argv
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

# ══════════════════════════════════════════════════════════════════════
# 配置：默认值 → 配置文件 → 环境变量
#
# 配置文件：$XDG_CONFIG_HOME/pathed/config.fish（或 ~/.config/pathed/config.fish）
#   set -g pathed_lang en
#   set -g pathed_theme dark
#   set -g pathed_prompt '{dirty}pathed [{managed}/{total}]> '
#   set -g pathed_color_index '--bold magenta'
#
# 环境变量覆盖：PATHED_CONFIG / PATHED_LANG / PATHED_THEME / PATHED_PROMPT
# ══════════════════════════════════════════════════════════════════════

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

# 按 locale 猜语言：LC_ALL > LC_MESSAGES > LANG，缺失时回退 en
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
        string match -q 'zh*' $v; and set -g __pathed_detected_lang zh
        return 0
    end
end

function _pathed_load_config
    set -q pathed_lang; or set -g pathed_lang auto
    set -q pathed_theme; or set -g pathed_theme auto
    set -q pathed_prompt; or set -g pathed_prompt '{dirty}pathed> '

    set -g __pathed_config_file (_pathed_config_file)
    if test -f "$__pathed_config_file"
        # 先做语法检查：fish 里被 source 的文件有语法错误会连调用者一起中断，
        # 那样一个坏配置就能让 pathed 彻底起不来。
        set -l fish_bin (status fish-path)
        if test -z "$fish_bin"
            set fish_bin fish
        end
        if $fish_bin --no-execute $__pathed_config_file 2>/dev/null
            source $__pathed_config_file
        else
            printf '%s\n' (_pathed_t 'err.config' $__pathed_config_file) >&2
        end
    end

    set -q PATHED_LANG; and test -n "$PATHED_LANG"; and set -g pathed_lang $PATHED_LANG
    set -q PATHED_THEME; and test -n "$PATHED_THEME"; and set -g pathed_theme $PATHED_THEME
    set -q PATHED_PROMPT; and test -n "$PATHED_PROMPT"; and set -g pathed_prompt $PATHED_PROMPT

    set -g pathed_lang $pathed_lang[1]
    set -g pathed_theme $pathed_theme[1]

    # 语言：显式 zh/en 优先，auto 时按 LC_ALL → LC_MESSAGES → LANG 检测
    if test -z "$pathed_lang"; or test "$pathed_lang" = auto
        set -g pathed_lang auto
        _pathed_lang_detect
        set -g __pathed_lang $__pathed_detected_lang
    else if contains -- $pathed_lang zh en
        set -g __pathed_lang $pathed_lang
    else
        printf '%s\n' (_pathed_t 'err.lang' $pathed_lang) >&2
        set -g pathed_lang auto
        _pathed_lang_detect
        set -g __pathed_lang $__pathed_detected_lang
    end

    if test -z "$pathed_theme"
        set -g pathed_theme auto
    else if not contains -- $pathed_theme auto dark light none mono
        printf '%s\n' (_pathed_t 'err.theme' $pathed_theme) >&2
        set -g pathed_theme auto
    end

    set -g __pathed_theme $pathed_theme

    set -g __pathed_use_color 1
    if set -q NO_COLOR; or not isatty stdout; or test "$TERM" = dumb
        set -g __pathed_use_color 0
    end
end

# ══════════════════════════════════════════════════════════════════════
# 颜色：主题提供默认，pathed_color_<角色> 逐项覆盖
# 角色：index dim warn dup ok prompt err
# ══════════════════════════════════════════════════════════════════════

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

# 角色的转义前缀（无颜色时为空）
function _pathed_c --argument-names role
    test "$__pathed_use_color" = 1; or return 0
    set -l spec (_pathed_color $role)
    test -z "$spec"; and return 0
    set_color (string split ' ' -- $spec)
end

function _pathed_off
    test "$__pathed_use_color" = 1; and set_color normal
end

# 把一段文本按角色上色；无颜色时原样返回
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

# 提示符模板：{dirty} {managed} {total} {cwd}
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

# ══════════════════════════════════════════════════════════════════════
# 文案：zh / en。未知 key 原样返回，便于发现遗漏。
# ══════════════════════════════════════════════════════════════════════

set -g __pathed_msg_zh \
    'usage.head=用法：' \
    'usage.interactive=  pathed            交互式编辑 PATH' \
    'usage.list=  pathed --list     只打印当前 PATH（带来源标记）' \
    'usage.config=  pathed --config   显示生效中的配置' \
    'usage.help=  pathed --help     显示本帮助' \
    'usage.version=  pathed --version  显示版本' \
    'usage.model_head=PATH 由两部分组成：' \
    'usage.model_managed=  1. 可编辑层 = universal 变量 fish_user_paths，重启后依然生效' \
    'usage.model_inherited=  2. 继承层   = 父进程环境带进来的条目，只读' \
    'usage.model_foot=编辑只写入第 1 层；第 2 层只能用 D 在当前会话里临时移除。' \
    'usage.config_hint=配置文件：%s' \
    'banner=输入 ? 查看命令，q 退出（改动需 s 保存）' \
    'render.header=PATH %d 条 = 可编辑 %d + 继承 %d' \
    'render.note=  只有「可编辑层」能被持久化；继承层来自环境' \
    'render.empty=（空）' \
    'render.sep=  ── 以下继承自环境（只读，D 可临时移除）──' \
    'render.missing=(不存在)' \
    'render.dup=(重复 #%d)' \
    'help.d=  d N [N...]   删除可编辑层条目（2 / 2 3 / 1-3 均可）' \
    'help.D=  D N [N...]   仅在当前会话移除继承层条目（重启后恢复）' \
    'help.e=  e N [路径]    原地修改第 N 条（省略路径则交互输入）' \
    'help.a=  a 路径        追加到末尾' \
    'help.i=  i N 路径      插入到第 N 位（N = 可编辑条数+1 即追加）' \
    'help.m=  m            半自动去重：列出重复组，逐组选择保留哪条' \
    'help.s=  s            保存到 fish_user_paths 并立即生效' \
    'help.u=  u            撤销上一次修改（最多 20 步）' \
    'help.r=  r            丢弃缓冲、重新载入' \
    'help.R=  R            重新加载配置文件（语言/主题/提示符）' \
    'help.q=  q            退出（有未保存改动会询问）' \
    'err.unknown=pathed: 未知命令「%s」，输入 ? 查看帮助' \
    'err.bad_index=pathed: 无效索引「%s」（示例：d 2 / d 1-3）' \
    'err.need_index=pathed: 需要至少一个索引，例如 d 2' \
    'err.range=pathed: 索引越界：%d（当前共 %d 条）' \
    'err.inherited_del=pathed: #%s 继承自环境，无法持久化删除。' \
    'err.inherited_del_hint=        临时移除请用 D；永久移除请改上游（父环境 / 其他 conf.d）。' \
    'err.force_managed=pathed: #%d 属于可编辑层，请用 d 删除（才持久）。' \
    'err.edit_inherited=pathed: #%d 继承自环境，无法持久化修改。' \
    'err.edit_inherited_hint=        可以 i 在可编辑层插入一条新路径（优先生效），但旧的继承条目仍会在末尾。' \
    'err.add_usage=pathed: 用法 a <路径>' \
    'err.insert_usage=pathed: 用法 i <位置> <路径>' \
    'err.insert_range=pathed: 位置需在 1..%d 之间' \
    'err.edit_usage=pathed: 用法 e <索引> [新路径]' \
    'err.edit_dup=pathed: 新路径已存在于 #%d，请先 m 去重或删掉重复项' \
    'op.edit_dup_prompt=  [s] 跳过 / [x] 仍然写入: ' \
    'err.config=pathed: 配置文件加载失败：%s' \
    'err.lang=pathed: 未知语言 %s，改为自动检测' \
    'err.theme=pathed: 未知主题 %s，回退到 auto' \
    'op.deleted=  - #%d %s' \
    'op.deleted_session=  - #%d %s（仅本次会话）' \
    'op.added=  + #%d %s' \
    'op.edited=  ~ #%d %s → %s' \
    'op.exists=已存在：#%d %s' \
    'op.move_prompt=  [m] 移动到这里 / [s] 跳过 / [x] 仍然添加: ' \
    'op.skipped=  已跳过' \
    'op.at=已在位置 #%d，无需移动' \
    'edit.current=当前 #%d: %s' \
    'edit.prompt=新路径（回车取消）: ' \
    'edit.cancel=已取消' \
    'edit.same=与原值相同，无需修改' \
    'dedup.none=✓ 没有发现重复条目' \
    'dedup.head=发现重复（按真实路径判定，/bin 与 /usr/bin 这类符号链接算同一个）：' \
    'dedup.managed=可编辑' \
    'dedup.inherited=继承' \
    'dedup.row=  #%-2d [%s] %s' \
    'dedup.prompt=  保留哪个 # 序号？（回车 = #%s，s = 跳过）: ' \
    'dedup.skipped=  已跳过' \
    'dedup.notgroup=  pathed: #%s 不在本组，已跳过' \
    'dedup.inherited_note=（继承条目，仅本次会话移除）' \
    'dedup.kept=  ✓ 保留 #%d' \
    'dedup.nochange=未做任何修改' \
    'save.done=✓ 已保存：fish_user_paths %d 条，当前 PATH %d 条' \
    'save.deduped=⚠ 保存前自动去掉 %d 条重复（fish 写 fish_user_paths 时也会去重）' \
    'save.shadowed=⚠ %d 条继承条目已被可编辑层同名条目覆盖，保存后不再单独出现' \
    'conf.reloaded=✓ 配置已重新载入' \
    'undo.none=pathed: 没有可撤销的修改' \
    'undo.done=已撤销上一次修改' \
    'reload.confirm=有未保存的修改，重新载入会丢弃它们，继续？[y/N]: ' \
    'reload.cancel=已取消' \
    'reload.done=已重新载入' \
    'quit.prompt=有未保存的修改：[s] 保存并退出 / [d] 丢弃 / [c] 取消: ' \
    'quit.continue=继续编辑' \
    'quit.discard=已丢弃修改' \
    'eof=pathed: 输入结束' \
    'eof.dirty=pathed: 输入结束，未保存的修改已丢弃' \
    'conf.title=配置文件：%s' \
    'conf.none=（未找到，可创建 %s）' \
    'conf.lang=语言：%s' \
    'conf.lang_auto=（auto，依据 %s=%s）' \
    'conf.lang_none=（auto，未检测到 LC_ALL/LC_MESSAGES/LANG，回退 en）' \
    'conf.theme=主题：%s' \
    'conf.prompt=提示符模板：%s' \
    'conf.sample=示例（未保存状态）：%s' \
    'conf.colors=颜色：' \
    'conf.color_row=  %-8s %s' \
    'conf.color_none=（无色）' \
    'conf.nocolor=（未启用：输出不是终端，或 NO_COLOR / TERM=dumb）'

set -g __pathed_msg_en \
    'usage.head=Usage:' \
    'usage.interactive=  pathed            interactively edit PATH' \
    'usage.list=  pathed --list     print PATH with origin markers' \
    'usage.config=  pathed --config   show the effective configuration' \
    'usage.help=  pathed --help     show this help' \
    'usage.version=  pathed --version  show the version' \
    'usage.model_head=Two layers make up PATH:' \
    'usage.model_managed=  1. editable = the universal variable fish_user_paths, survives restarts' \
    'usage.model_inherited=  2. inherited = entries from the parent environment, read-only' \
    'usage.model_foot=Edits go to layer 1 only; use D to drop layer-2 entries for this session.' \
    'usage.config_hint=config file: %s' \
    'banner=type ? for commands, q to quit (s saves)' \
    'render.header=PATH: %d entries = %d editable + %d inherited' \
    'render.note=  only the editable layer is persisted; inherited entries come from the environment' \
    'render.empty=(empty)' \
    'render.sep=  ── inherited (read-only; D drops for this session) ──' \
    'render.missing=(missing)' \
    'render.dup=(duplicate #%d)' \
    'help.d=  d N [N...]   delete editable entries (2 / 2 3 / 1-3)' \
    'help.D=  D N [N...]   drop inherited entries for this session only' \
    'help.e=  e N [path]    edit entry N in place (prompts when path omitted)' \
    'help.a=  a path        append' \
    'help.i=  i N path      insert at position N (N = editable count + 1 appends)' \
    'help.m=  m             semi-automatic dedup: walk duplicate groups one by one' \
    'help.s=  s             save to fish_user_paths and apply now' \
    'help.u=  u             undo the last change (up to 20 steps)' \
    'help.r=  r             discard the buffer and reload' \
    'help.R=  R             reload the config file (language/theme/prompt)' \
    'help.q=  q             quit (asks s/d/c when there are unsaved changes)' \
    'err.unknown=pathed: unknown command "%s", type ? for help' \
    'err.bad_index=pathed: bad index "%s" (examples: d 2 / d 1-3)' \
    'err.need_index=pathed: at least one index is required, e.g. d 2' \
    'err.range=pathed: index out of range: %d (there are %d entries)' \
    'err.inherited_del=pathed: #%s comes from the environment and cannot be deleted persistently.' \
    'err.inherited_del_hint=        Use D to drop it for this session; change the upstream config to remove it for good.' \
    'err.force_managed=pathed: #%d is editable, use d so the change persists.' \
    'err.edit_inherited=pathed: #%d comes from the environment and cannot be edited persistently.' \
    'err.edit_inherited_hint=        Insert a new path with i (it wins); the inherited entry stays at the end.' \
    'err.add_usage=pathed: usage: a <path>' \
    'err.insert_usage=pathed: usage: i <position> <path>' \
    'err.insert_range=pathed: position must be within 1..%d' \
    'err.edit_usage=pathed: usage: e <index> [path]' \
    'err.edit_dup=pathed: that path already exists at #%d; run m or delete the duplicate first' \
    'op.edit_dup_prompt=  [s] skip / [x] write anyway: ' \
    'err.config=pathed: failed to load config file: %s' \
    'err.lang=pathed: unknown language %s, switching to auto detection' \
    'err.theme=pathed: unknown theme %s, falling back to auto' \
    'op.deleted=  - #%d %s' \
    'op.deleted_session=  - #%d %s (this session only)' \
    'op.added=  + #%d %s' \
    'op.edited=  ~ #%d %s → %s' \
    'op.exists=already present: #%d %s' \
    'op.move_prompt=  [m] move here / [s] skip / [x] add anyway: ' \
    'op.skipped=  skipped' \
    'op.at=already at #%d, nothing to move' \
    'edit.current=current #%d: %s' \
    'edit.prompt=new path (empty cancels): ' \
    'edit.cancel=cancelled' \
    'edit.same=identical to the current value' \
    'dedup.none=✓ no duplicates found' \
    'dedup.head=duplicates found (compared by real path, so /bin and /usr/bin count as one):' \
    'dedup.managed=editable' \
    'dedup.inherited=inherited' \
    'dedup.row=  #%-2d [%s] %s' \
    'dedup.prompt=  keep which #? (Enter = #%s, s = skip): ' \
    'dedup.skipped=  skipped' \
    'dedup.notgroup=  pathed: #%s is not in this group, skipped' \
    'dedup.inherited_note=(inherited; removed for this session only)' \
    'dedup.kept=  ✓ kept #%d' \
    'dedup.nochange=no changes' \
    'save.done=✓ saved: fish_user_paths has %d entries, PATH has %d' \
    'save.deduped=⚠ dropped %d duplicate(s) before saving (fish dedupes fish_user_paths anyway)' \
    'save.shadowed=⚠ %d inherited entr(ies) are shadowed by editable ones and will not appear separately' \
    'conf.reloaded=✓ config reloaded' \
    'undo.none=pathed: nothing to undo' \
    'undo.done=undone' \
    'reload.confirm=unsaved changes will be lost, continue? [y/N]: ' \
    'reload.cancel=cancelled' \
    'reload.done=reloaded' \
    'quit.prompt=unsaved changes: [s] save and quit / [d] discard / [c] cancel: ' \
    'quit.continue=continuing' \
    'quit.discard=changes discarded' \
    'eof=pathed: end of input' \
    'eof.dirty=pathed: end of input, unsaved changes discarded' \
    'conf.title=config file: %s' \
    'conf.none=(not found, create %s)' \
    'conf.lang=language: %s' \
    'conf.lang_auto=(auto, from %s=%s)' \
    'conf.lang_none=(auto, no LC_ALL/LC_MESSAGES/LANG found, falling back to en)' \
    'conf.theme=theme: %s' \
    'conf.prompt=prompt template: %s' \
    'conf.sample=sample (unsaved): %s' \
    'conf.colors=colors:' \
    'conf.color_row=  %-8s %s' \
    'conf.color_none=(none)' \
    'conf.nocolor=(disabled: stdout is not a terminal, or NO_COLOR / TERM=dumb)'

function _pathed_t --argument-names key
    set -l table __pathed_msg_$__pathed_lang
    set -q $table; or set table __pathed_msg_zh
    set -l hit (string match -- "$key=*" $$table)
    if not set -q hit[1]; and test "$__pathed_lang" != zh
        set hit (string match -- "$key=*" $__pathed_msg_zh)
    end
    if not set -q hit[1]
        set hit "$key="
    end
    printf (string replace -r -- '^[^=]*=' '' $hit) $argv[2..-1]
end

# ══════════════════════════════════════════════════════════════════════
# 模型
# 可编辑层 __pathed_managed  ↔  fish_user_paths（持久化）
# 继承层   __pathed_tail     ↔  当前 PATH 里不属于 fish_user_paths 的条目
# 保存时：fish_user_paths = managed，PATH = managed ++ tail
# ══════════════════════════════════════════════════════════════════════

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

# 归一化比较键：去掉尾部斜杠；真实存在时解析符号链接（/bin 与 /usr/bin 视为同一个）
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

# ══════════════════════════════════════════════════════════════════════
# 渲染
# ══════════════════════════════════════════════════════════════════════

function _pathed_render
    set -l m (count $__pathed_managed)
    set -l t (count $__pathed_tail)
    set -l all $__pathed_managed $__pathed_tail
    set -l keys
    for p in $all
        set -a keys (_pathed_key $p)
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

    printf '\n%s%s%s\n' $c_dim (_pathed_t 'render.header' (count $all) $m $t) $c_off
    printf '%s%s%s\n' $c_dim (_pathed_t 'render.note') $c_off

    if not set -q all[1]
        printf '%s%s%s\n' $c_dim (_pathed_t 'render.empty') $c_off
        return 0
    end

    set -l i 0
    for p in $all
        set i (math $i + 1)

        if test $i = (math $m + 1); and test $t -gt 0
            printf '%s%s%s\n' $c_dim (_pathed_t 'render.sep') $c_off
        end

        set -l notes
        if not test -d $p
            set -a notes (printf '%s%s%s' $c_warn (_pathed_t 'render.missing') $c_off)
        end
        set -l j 0
        for k in $keys
            set j (math $j + 1)
            if test $j -ne $i; and test "$k" = "$keys[$i]"
                set -a notes (printf '%s%s%s' $c_dup (_pathed_t 'render.dup' $j) $c_off)
                break
            end
        end

        set -l marker ' '
        test $i -le $m; and set marker '+'
        printf '  %s%s%2d%s  %s  %s\n' $c_idx $marker $i $c_off $p (string join ' ' $notes)
    end
end

# 读一行；EOF 时写入默认值并返回 1。结果放在全局 __pathed_ans。
# 用全局而不是命令替换，避免 read 在子 shell 里吞掉 stdin。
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

# ══════════════════════════════════════════════════════════════════════
# 交互循环
# ══════════════════════════════════════════════════════════════════════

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
        _pathed_render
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
        case l ls list
            true
        case d del delete
            _pathed_cmd_delete $rest
        case D
            _pathed_cmd_force_delete $rest
        case e edit
            _pathed_cmd_edit $rest
        case a add
            _pathed_cmd_add $rest
        case i insert
            _pathed_cmd_insert $rest
        case m dedup
            _pathed_cmd_dedup
        case s save
            _pathed_cmd_save
        case u undo
            _pathed_cmd_undo
        case r reload
            _pathed_cmd_reload
        case R
            _pathed_cmd_reload_config
        case '*'
            printf '%s\n' (_pathed_t 'err.unknown' $cmd) >&2
    end
    return 0
end

function _pathed_usage
    for key in usage.head usage.interactive usage.list usage.config usage.help usage.version
        printf '%s\n' (_pathed_t $key)
    end
    printf '\n'
    for key in usage.model_head usage.model_managed usage.model_inherited usage.model_foot
        printf '%s\n' (_pathed_t $key)
    end
    printf '\n%s\n' (_pathed_t 'usage.config_hint' (_pathed_config_file))
end

function _pathed_help
    for key in help.d help.D help.e help.a help.i help.m help.s help.u help.r help.R help.q
        printf '%s\n' (_pathed_t $key)
    end
end

function _pathed_print_config
    if test -f "$__pathed_config_file"
        printf '%s\n' (_pathed_t 'conf.title' $__pathed_config_file)
    else
        printf '%s\n' (_pathed_t 'conf.none' $__pathed_config_file)
    end
    printf '%s\n' (_pathed_t 'conf.lang' $__pathed_lang)
    if test "$pathed_lang" = auto
        if test -n "$__pathed_lang_var"
            printf '%s\n' (_pathed_t 'conf.lang_auto' $__pathed_lang_var $__pathed_lang_val)
        else
            printf '%s\n' (_pathed_t 'conf.lang_none')
        end
    end
    printf '%s\n' (_pathed_t 'conf.theme' $__pathed_theme)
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

# ══════════════════════════════════════════════════════════════════════
# 历史 / 工具
# ══════════════════════════════════════════════════════════════════════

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

# 按真实路径去重（保留第一个），与 fish 对 fish_user_paths 的自动去重保持一致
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

# 纯 fish 实现的降序排序，不依赖外部 sort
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

# ══════════════════════════════════════════════════════════════════════
# 删除 / 临时移除 / 修改 / 添加 / 插入
# ══════════════════════════════════════════════════════════════════════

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
        printf '%s\n' (_pathed_paint err (_pathed_t 'op.deleted' $i $__pathed_managed[$i]))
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
        printf '%s\n' (_pathed_paint err (_pathed_t 'op.deleted_session' $i $__pathed_tail[$j]))
        set -e __pathed_tail[$j]
    end
    _pathed_mark_dirty
end

# 去掉首尾引号，并展开开头的 ~
function _pathed_unquote --argument-names s
    set -l q (string trim -- $s)
    string match -qr -- '^".*"$|^\x27.*\x27$' $q
    and set q (string sub -s 2 -e -1 -- $q)
    string replace -r -- '^~(?=/|$)' $HOME $q
end

# 把 p 插到可编辑层第 at 位；已存在（任意层）时询问移动/跳过/仍然添加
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
        printf '%s\n' (_pathed_t 'op.exists' $found $all[$found])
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
    printf '%s\n' (_pathed_paint ok (_pathed_t 'op.added' $at $p))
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
        printf '%s\n' (_pathed_t 'op.exists' $dup $all[$dup])
        _pathed_prompt (_pathed_t 'op.edit_dup_prompt') s
        if not string match -qr -- '^[xX]' $__pathed_ans
            printf '%s\n' (_pathed_t 'op.skipped')
            return 0
        end
    end

    _pathed_push_undo
    set -g __pathed_managed[$i] $new
    _pathed_mark_dirty
    printf '%s\n' (_pathed_paint ok (_pathed_t 'op.edited' $i $old $new))
end

# ══════════════════════════════════════════════════════════════════════
# 半自动去重
# ══════════════════════════════════════════════════════════════════════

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
                printf '%s\n' (_pathed_paint err (_pathed_t 'op.deleted' $i $__pathed_managed[$i]))
                set -e __pathed_managed[$i]
            else
                set -l j (math $i - (count $__pathed_managed))
                printf '%s\n' (_pathed_paint err (_pathed_t 'op.deleted_session' $i $__pathed_tail[$j]))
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

# ══════════════════════════════════════════════════════════════════════
# 保存 / 撤销 / 重新载入 / 退出
# ══════════════════════════════════════════════════════════════════════

function _pathed_cmd_save
    # fish 写 fish_user_paths 时会自动去重，这里先对齐，避免保存后 PATH 与变量不一致
    set -l uniq (_pathed_unique $__pathed_managed)
    set -l dropped (math (count $__pathed_managed) - (count $uniq))
    if test $dropped -gt 0
        set -g __pathed_managed $uniq
        printf '%s\n' (_pathed_t 'save.deduped' $dropped)
    end
    # fish 重建 PATH 时，同名条目只会保留 fish_user_paths 里那份；
    # 这里先按同样规则把被遮蔽的继承条目从缓冲里去掉，保证保存后看到的就是实际 PATH。
    set -l mkeys
    for p in $__pathed_managed
        set -a mkeys (_pathed_key $p)
    end
    set -l tail
    for p in $__pathed_tail
        contains -- (_pathed_key $p) $mkeys; and continue
        set -a tail $p
    end
    set -l shadowed (math (count $__pathed_tail) - (count $tail))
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
