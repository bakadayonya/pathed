# pathed 配置示例
#
# 用法：复制到 ~/.config/pathed/config.fish（或 $XDG_CONFIG_HOME/pathed/config.fish），
# 按需取消注释。这是一段普通 fish，每次启动 `pathed` 时会 source 一次。
#
# 优先级：默认值 < 本文件 < 环境变量（PATHED_LANG / PATHED_THEME / PATHED_PROMPT / PATHED_CONFIG）
# 查看当前生效值：pathed --config

# ── 语言：auto（默认，按 LC_ALL → LC_MESSAGES → LANG 检测）/ zh / en ──
set -g pathed_lang auto
# set -g pathed_lang zh
# set -g pathed_lang en

# ── 主题：auto（默认，等同 dark）/ light / none / mono ────────────────
set -g pathed_theme auto
# set -g pathed_theme light
# set -g pathed_theme none          # 完全无色，适合纯文本终端

# ── locale → 语言 映射（glob=lang，第一条命中生效）────────────────────
# 内置语言：zh / en / ja / eo。没有对应语言包时会警告并回退 en。
set -g pathed_lang_map 'zh*=zh' 'ja*=ja' 'eo*=eo'

# ── 语言包目录（默认 $XDG_CONFIG_HOME/pathed/lang）────────────────────
# 放 <code>.fish，内容为 `set -g __pathed_msg_user_<code> 'key=文本' ...`，
# 用 `pathed --dump-lang en` 生成底稿。
# set -g -x PATHED_LANG_DIR ~/dotfiles/pathed-lang

# ── 刷新方式：append（默认，追加输出）/ clear（清屏重画）────────────
set -g pathed_refresh append
# set -g pathed_refresh clear

# ── 提示符模板 ────────────────────────────────────────────────────────
# 占位符：{dirty} 未保存时是 *；{managed} 可编辑条数；{total} 总条数；{cwd} 当前目录
set -g pathed_prompt '{dirty}pathed> '
# set -g pathed_prompt '{dirty}[{managed}/{total}] {cwd}> '
# set -g pathed_prompt 'PATH> '

# ── 单角色颜色覆盖（值就是 set_color 的参数串）────────────────────────
# 角色：index dim warn dup ok prompt err
# set -g pathed_color_index '--bold magenta'
# set -g pathed_color_dim 'brblack'
# set -g pathed_color_warn 'red'
# set -g pathed_color_dup 'yellow'
# set -g pathed_color_ok 'green'
# set -g pathed_color_prompt '--bold blue'
# set -g pathed_color_err 'red'
