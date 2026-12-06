function _pathed_msgs_zh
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
        'usage.dump=  pathed --dump-lang <code>  导出语言包（翻译/新增语言用）' \
        'conf.lang_dir=语言包目录：%s' \
        'conf.lang_map=locale 映射：%s' \
        'err.lang_unavailable=pathed: 没有可用的语言包 %s，已回退' \
        'err.lang_pack=pathed: 语言包加载失败：%s' \
        'err.no_lang=pathed: 没有这个语言包：%s' \
        'conf.nocolor=（未启用：输出不是终端，或 NO_COLOR / TERM=dumb）'
end
