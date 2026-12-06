# pathed — 交互式 PATH 编辑器

> fish ≥ 3.4 · fisher 4.x · 73 条测试 · MIT

一个 fisher 插件：像编辑列表一样编辑 `PATH`——删除、原地修改、追加、按索引插入、半自动去重，
按 `s` 写进 fish 的持久层，重启依然生效。

```console
$ pathed

PATH 5 条 = 可编辑 2 + 继承 3
  只有「可编辑层」能被持久化；继承层来自环境
  + 1  /home/you/.local/bin
  + 2  /opt/foo/bin
  ── 以下继承自环境（只读，D 可临时移除）──
    3  /usr/local/bin
    4  /usr/bin
    5  /bin

pathed> i 2 /opt/bar/bin
pathed> d 1
pathed> m
pathed> s
✓ 已保存：fish_user_paths 2 条，当前 PATH 5 条
```

（为了简洁，上面省掉了每条命令后的重绘。）

## 安装

需要 fish ≥ 3.4（在 4.9.3 上开发测试）和 [fisher](https://github.com/jorgebucaran/fisher) 4.x：

```console
fisher install bakadayonya/pathed
```

要锁定版本就带上 tag：

```console
fisher install bakadayonya/pathed@v0.7.0
```

卸载：

```console
fisher remove bakadayonya/pathed
```

插件只往 `~/.config/fish/{functions,completions,conf.d}` 放文件，不会改你的 `config.fish`；
卸载后 `fish_user_paths` 原样保留。没有别的依赖，去重、排序全部用 fish 内建实现。

## 命令

| 命令 | 作用 |
| --- | --- |
| `d N [N...]` | 删除可编辑层条目，支持 `d 2` / `d 2 3` / `d 1-3` / `d 1,2` |
| `D N [N...]` | 只在当前会话移除继承层条目（重启回来） |
| `e N [路径]` | 原地修改第 N 条；省略路径则交互输入 |
| `a 路径` | 追加到末尾 |
| `i N 路径` | 插入到第 N 位（`N = 可编辑条数 + 1` 即追加） |
| `m` | 半自动去重：列出重复组，逐组选择保留哪条 |
| `s` | 保存到 `fish_user_paths` 并立即生效 |
| `u` | 撤销上一次修改（最多 20 步） |
| `L` | 切换界面语言（列出可用语言，可选写入配置文件） |
| `V` | 切换刷新方式：追加输出 / 清屏重画（仅当前会话） |
| `S` | 设置菜单（二级）：语言 / 主题 / 刷新 / 提示符 / 颜色 / 保存 |
| `R` | 重新加载配置文件（语言/主题/提示符即时生效） |
| `r` | 丢弃缓冲、重新载入 |
| `q` | 退出（有未保存改动会问 `s` 保存 / `d` 丢弃 / `c` 取消） |
| `?` | 帮助 |

非交互用法：`pathed --list` 只打印当前 PATH，`pathed --config` 查看生效中的配置，
`pathed --dump-lang <code>` 导出语言包，`pathed --version` 看版本，`pathed --help` 看用法。

## 为什么 PATH 分成两层

fish 的 PATH 在启动时是这么来的：

```
PATH = $fish_user_paths（universal，持久化） ++ 父进程继承来的其余条目
```

`fish_user_paths` 是 fish 官方的持久层（`fish_add_path -U` 写的也是它，保存在
`~/.config/fish/fish_variables` 里）。所以这个插件：

* **可编辑层（`+` 标记）** = `fish_user_paths`，删改插都会持久化；
* **继承层** = 父进程环境带进来的条目，只读——`d` 会明确拒绝并告诉你用 `D` 临时移除。

这不是偷懒。另一条路是在 `conf.d` 里整段重写 `set -gx PATH ...`，但那样会把 PATH
冻结成保存那一刻的快照：换 nvm 版本、装新工具、发行版调整默认路径都不会再反映进来。
管理 `fish_user_paths` 才是和 fish 语义一致的解法，也不会和 nvm.fish、`fish_add_path` 打架。

代价是：**继承层的条目无法持久化删除**。要真正去掉它们，得改上游（父环境变量、`/etc/environment`、
别的 `conf.d` 脚本）。插件不替你做这种隐式改写。

## 保存前的自动整理

`fish_user_paths` 写进 fish 时本来就会被重建 PATH 的逻辑去重，所以保存时会先做两件事，
保证「保存后看到的 PATH」和「下次开 shell 的 PATH」一致：

* 可编辑层内部的重复条目自动合并（保留最靠前的那条），并提示去掉了多少；
* 被可编辑层同名条目覆盖的继承条目不再单列（`a` 选 `x` 仍然添加时会遇到这种情况）。

两者都会给出提示，且都能用 `u` 撤销。

## 配置：颜色、提示符、语言

配置文件默认是 `~/.config/pathed/config.fish`（跟随 `$XDG_CONFIG_HOME`），就是一段普通 fish，
每次 `pathed` 启动时 source 一次，改完不用重装插件：

```fish
set -g pathed_lang auto                                    # auto（默认）/ zh / en / ja / eo
set -g pathed_theme light                                  # auto（默认）/ dark / light / none / mono
set -g pathed_prompt '{dirty}path [{managed}/{total}]> '   # 提示符模板
set -g pathed_color_index '--bold magenta'                 # 单角色覆盖
```

| 变量 | 作用 |
| --- | --- |
| `pathed_lang` | 界面语言：`auto`（默认，按 locale 检测）、`zh`、`en`、`ja`、`eo` |
| `pathed_theme` | 配色主题：`auto`/`dark`（默认）、`light`、`none`/`mono`（无色） |
| `pathed_prompt` | 提示符模板，支持占位符 |
| `pathed_color_<角色>` | 覆盖某个角色的颜色，值就是 `set_color` 的参数串 |
| `pathed_refresh` | 刷新方式：`append`（默认，追加）/ `clear`（清屏重画） |

角色有：`index`（序号）、`dim`（标题/分隔线）、`warn`（不存在）、`dup`（重复）、
`ok`（成功提示）、`prompt`（提示符）、`err`（错误）。

提示符占位符：

| 占位符 | 含义 |
| --- | --- |
| `{dirty}` | 有未保存改动时是 `*`，否则为空 |
| `{managed}` | 可编辑层条数 |
| `{total}` | PATH 总条数 |
| `{cwd}` | 当前目录（`prompt_pwd`） |

优先级：**默认值 < 配置文件 < 环境变量**，环境变量有
`PATHED_CONFIG`（换配置文件路径）、`PATHED_LANG`、`PATHED_THEME`、`PATHED_PROMPT`、`PATHED_REFRESH`。
`V` 只在当前会话里切换刷新方式，要持久化就写 `set -g pathed_refresh clear`。

`S` 打开的是二级菜单：一级列出可调项，二级列出可选值，改完在菜单里选「保存当前设置」
才会写进配置文件的受管块（`# >>> pathed: settings >>>`），文件其余内容保持不动。
语言、主题、刷新方式、提示符、颜色都能在这里改，不用翻文档或手写 fish。

列表和 `--config` 里的家目录会缩略成 `~`（`/home/you/bin` → `~/bin`），内部存的仍是绝对路径。
另外输出不是终端、设了 `NO_COLOR`、或 `TERM=dumb` 时自动关色（只影响显示，不影响配置）。
如果终端里也没颜色，先查一下这两个变量，必要时在配置里加 `set -e NO_COLOR`。

看当前生效的配置：

```console
$ pathed --config
config file: ~/.config/pathed/config.fish
language: en
lang dir: ~/.config/pathed/lang
locale map: zh*=zh ja*=ja eo*=eo
theme: light
prompt template: {dirty}path [{managed}/{total}]>
sample (unsaved): *path [1/3]>
colors:
  index    --bold magenta
  dim      brblack
  warn     red
  dup      magenta
  ok       green
  prompt   --bold blue
  err      red
```

改完配置不用退出重进：在 `pathed` 里按 `R` 会重新加载配置（语言/主题/提示符立刻生效）。
`auto` 按 **`LC_ALL` → `LC_MESSAGES` → `LANG`** 的顺序取第一个非空值，再套 `pathed_lang_map`
（默认 `zh*=zh ja*=ja eo*=eo`，其余含 `C`/`POSIX` 一律 en）。想强制某种语言就直接写
`zh`/`en`/`ja`/`eo`，优先级是 **环境变量 `PATHED_LANG` > 配置文件 > `auto` 检测**。

### 语言包与 locale 映射（可外化）

内置语言有 **zh / en / ja / eo**，文件是 `functions/_pathed_msgs_<lang>.fish`。想加语言或改文案，
往 `~/.config/pathed/lang/<code>.fish` 放一个包即可，不用改插件：

```fish
# ~/.config/pathed/lang/fr.fish
set -g __pathed_msg_user_fr \
    'render.header=PATH : %d entrées = %d modifiables + %d héritées' \
    'render.note=  seule la couche modifiable est persistée' \
    'banner=? pour les commandes, q pour quitter (s sauvegarde)'
```

* 变量名必须是 `__pathed_msg_user_<code>`，语言代码用文件名（`fr.fish` → `pathed_lang fr`）；
* 只写想覆盖的 key，缺的按 **en → zh** 回退，所以可以只翻一部分；
* 用户包优先于内置包，也能只覆盖 zh/en/ja/eo 的某几行；
* 起手式：`pathed --dump-lang en > ~/.config/pathed/lang/fr.fish`，把 `en` 改成 `fr` 再逐行翻译；
* 目录可用 `PATHED_LANG_DIR` 覆盖；改完在 `pathed` 里按 `R` 重新加载（会清掉文案缓存）。

`pathed_lang_map` 决定 locale → 语言，规则是 `glob=语言`，第一条命中生效：

```fish
set -g pathed_lang_map 'zh*=zh' 'ja*=ja' 'eo*=eo'   # 默认值
```

全不命中时用 en。`--config` 会把语言包目录和映射规则都打出来。

## 半自动去重

"半自动"体现在两个地方：

1. **新增时检测**：`a` / `i` 的路径如果已经存在，不会闷头加一条，而是问
   `[m] 移动到这里 / [s] 跳过 / [x] 仍然添加`，默认移动。
2. **`m` 全量扫描**：按"真实路径"分组，逐组问保留哪一条（回车 = 保留最靠前的那条，
   即将来最快命中的那条），`s` 跳过该组。

比较用的是 `realpath`，所以这些都会被认为是同一个目录：

* 尾部斜杠：`/usr/bin/` 与 `/usr/bin`
* 符号链接：`/bin` 与 `/usr/bin`（在 usrmerge 系统上）
* 同一目录的不同写法

列表里会实时标出 `(重复 #N)` 和 `(不存在)`，不用等 `m` 才发现问题。

继承层的重复项被移除时只会影响当前会话（列表里会写明），因为环境里那份删不掉。

## 持久化细节

* `s` 写 universal 变量：`set -U fish_user_paths ...`，同一进程内立刻 `set -gx PATH`；
* 新开的 shell 由 fish 自己在启动时前置 `fish_user_paths`，插件不参与；
* `cat ~/.config/fish/fish_plugins` 管理的是插件清单，和 PATH 无关；
* 你的 `config.fish` 不会被修改。

## 文件结构

```
pathed/
├── functions/
│   ├── pathed.fish              # 入口：参数解析、模块加载
│   ├── _pathed_config.fish      # 配置、颜色、提示符
│   ├── _pathed_i18n.fish        # 语言包、locale 映射、语言持久化
│   ├── _pathed_model.fish       # 两层模型、索引解析、undo
│   ├── _pathed_render.fish      # 渲染（对齐、汇总、刷新模式）
│   ├── _pathed_commands.fish    # d/D/e/a/i/m/s/u/r/R/L/V 各条命令
│   ├── _pathed_repl.fish        # 交互循环与命令分发
│   └── _pathed_msgs_{zh,en,ja,eo}.fish   # 内置语言包（按需加载）
├── completions/pathed.fish      # --help / --list / --dump-lang 补全
├── conf.d/pathed.fish           # install/update/uninstall 事件钩子
├── tests/pathed.test.fish       # 73 条回归测试
├── examples/config.fish         # 配置示例（不会被安装到 fish 配置里）
├── LICENSE
└── README.md
```

## 测试

```console
fish tests/pathed.test.fish
```

每个用例在独立的临时 `XDG_CONFIG_HOME` 里跑，不碰真实配置：

```
pathed 测试
  ok   可编辑层 = fish_user_paths
  ok   可编辑层排在 PATH 最前
  ok   删除后 fish_user_paths 为空
  ...
73 通过，0 失败
```

覆盖：来源划分、删除+持久化、插入+原地修改、重复添加的移动/跳过、继承层拒绝与 `D`、
`m` 去重（含多组索引交错）、`u` 撤销、跨进程持久化、未知命令与帮助、配置文件切语言、
`PATHED_LANG` 覆盖、提示符占位符展开、主题与单角色颜色覆盖、未知语言/主题回退、
重复索引只删一次、保存前去重与遮蔽整理、编辑撞继承层、`~` 展开、EOF 丢弃提示、
坏配置回退、`R` 重载配置、`--version`、locale 自动检测与优先级、自定义语言包与覆盖、
`pathed_lang_map` 映射、`--dump-lang`、内置 ja/eo 语言包、渲染汇总行、`L` 切语言与
写回配置文件、`V` 刷新模式、`?` 帮助不被清屏冲掉、`S` 二级菜单改主题/刷新/颜色、
`S` 保存设置、家目录缩略为 `~`。

## 本地开发

```console
git clone https://github.com/bakadayonya/pathed
cd pathed
fisher install (pwd)     # fisher 接受本地目录
fish tests/pathed.test.fish
```

改完代码后 `fisher update (pwd)` 重新同步；测完 `fisher remove (pwd)`。
测试全部在临时 `XDG_CONFIG_HOME` 里跑，不会碰你真实的 fish 配置。

## 已知限制

* 继承层不能持久化删除/修改（见上）；
* 不校验目录是否存在——`(不存在)` 只是提示，仍然允许保存，方便先配好再用；
* 路径里含 `:` 无法放进 PATH（fish 的 PATH 本身就用 `:` 分隔）；
* 配置文件有语法错误时会被检测到并回退到默认配置（fish 里 source 坏文件会连调用者一起中断，
  所以启动前会先用 `fish --no-execute` 校验一次）；
* 只管理 `fish_user_paths`，不接管其他来源的 PATH 片段。

## License

MIT
