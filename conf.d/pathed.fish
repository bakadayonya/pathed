# pathed 在启动时只做一件很轻的事：注册事件钩子。
# 不要在这里读取或改写 PATH —— 那是 pathed 交互模式的事，
# 放在 conf.d 里会拖慢每个 shell 的启动。

function _pathed_install --on-event pathed_install
    echo 'pathed 已安装：运行 `pathed` 编辑 PATH，进去后按 ? 看命令。'
end

function _pathed_update --on-event pathed_update
    echo 'pathed 已更新。'
end

function _pathed_uninstall --on-event pathed_uninstall
    # fish 只会删掉 functions/pathed.fish 这个文件，已经 source 进内存的辅助函数
    # 会留到当前 shell 退出，这里顺手清掉。
    set -e -g __pathed_managed __pathed_tail __pathed_dirty __pathed_hist __pathed_ans __pathed_lang __pathed_theme __pathed_refresh
    for v in (set --names | string match -er '^__pathed_msg_')
        set -e -g $v
    end
    # -e 才会返回整行；只用 -r 拿到的是匹配到的子串
    for fn in (string match -re '^_pathed_' (functions -a))
        functions --erase $fn
    end
    echo 'pathed 已卸载；fish_user_paths 原样保留，需要的话用 `set -U fish_user_paths` 清理。'
end
