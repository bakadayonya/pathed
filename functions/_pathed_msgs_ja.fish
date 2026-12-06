function _pathed_msgs_ja
    set -g __pathed_msg_ja \
        'usage.head=使い方：' \
        'usage.interactive=  pathed            PATH を対話的に編集' \
        'usage.list=  pathed --list     現在の PATH を表示（由来マーク付き）' \
        'usage.config=  pathed --config   有効な設定を表示' \
        'usage.help=  pathed --help     このヘルプを表示' \
        'usage.version=  pathed --version  バージョンを表示' \
        'usage.model_head=PATH は 2 つの層からなります：' \
        'usage.model_managed=  1. 編集可能層 = universal 変数 fish_user_paths、再起動後も有効' \
        'usage.model_inherited=  2. 継承層 = 親プロセスの環境から来た項目、読み取り専用' \
        'usage.model_foot=編集は第 1 層にのみ書き込みます。第 2 層は D で今回のセッションだけ外せます。' \
        'usage.config_hint=設定ファイル：%s' \
        'banner=? でコマンド一覧、q で終了（保存は s）' \
        'render.header=PATH %d 件 = 編集可能 %d + 継承 %d' \
        'render.note=  永続化されるのは「編集可能層」だけです。継承層は環境から来ます' \
        'render.empty=（空）' \
        'render.sep=  ── 以下は環境からの継承（読み取り専用、D で今回だけ外せる）──' \
        'render.missing=(存在しない)' \
        'render.dup=(重複 #%d)' \
        'help.d=  d N [N...]   編集可能層の項目を削除（2 / 2 3 / 1-3 可）' \
        'help.D=  D N [N...]   継承層の項目を今回のセッションだけ外す' \
        'help.e=  e N [パス]     N 番目をその場で変更（パス省略時は入力）' \
        'help.a=  a パス        末尾に追加' \
        'help.i=  i N パス      N 番目に挿入（N = 編集可能件数+1 で末尾）' \
        'help.m=  m            半自動の重複整理：重複グループを 1 つずつ確認' \
        'help.s=  s            fish_user_paths に保存して即時反映' \
        'help.u=  u            直前の変更を取り消し（最大 20 回）' \
        'help.r=  r            バッファを捨てて再読み込み' \
        'help.R=  R            設定ファイルを再読み込み（言語/テーマ/プロンプト）' \
        'help.q=  q            終了（未保存があれば s/d/c を確認）' \
        'err.unknown=pathed: 不明なコマンド「%s」。? でヘルプ' \
        'err.bad_index=pathed: 無効なインデックス「%s」（例：d 2 / d 1-3）' \
        'err.need_index=pathed: インデックスが必要です。例：d 2' \
        'err.range=pathed: インデックスが範囲外：%d（全 %d 件）' \
        'err.inherited_del=pathed: #%s は環境由来のため永続的に削除できません。' \
        'err.inherited_del_hint=        今回だけ外すなら D、完全に消すには上流（親環境 / 他の conf.d）を変更してください。' \
        'err.force_managed=pathed: #%d は編集可能層です。永続化するには d を使ってください。' \
        'err.edit_inherited=pathed: #%d は環境由来のため永続的に変更できません。' \
        'err.edit_inherited_hint=        i で編集可能層に新しいパスを挿入できます（優先されます）が、元の継承項目は末尾に残ります。' \
        'err.add_usage=pathed: 使い方：a <パス>' \
        'err.insert_usage=pathed: 使い方：i <位置> <パス>' \
        'err.insert_range=pathed: 位置は 1..%d の範囲で指定してください' \
        'err.edit_usage=pathed: 使い方：e <インデックス> [パス]' \
        'err.edit_dup=pathed: そのパスは #%d に既にあります。先に m で整理するか重複を削除してください' \
        'op.edit_dup_prompt=  [s] 中止 / [x] それでも書き込む: ' \
        'err.config=pathed: 設定ファイルの読み込みに失敗：%s' \
        'err.lang=pathed: 不明な言語 %s。自動検出に切り替えます' \
        'err.theme=pathed: 不明なテーマ %s。auto に戻します' \
        'op.deleted=  - #%d %s' \
        'op.deleted_session=  - #%d %s（今回のセッションのみ）' \
        'op.added=  + #%d %s' \
        'op.edited=  ~ #%d %s → %s' \
        'op.exists=既に存在：#%d %s' \
        'op.move_prompt=  [m] ここへ移動 / [s] 中止 / [x] それでも追加: ' \
        'op.skipped=  中止しました' \
        'op.at=既に #%d にあります。移動の必要はありません' \
        'edit.current=現在 #%d: %s' \
        'edit.prompt=新しいパス（空でキャンセル）: ' \
        'edit.cancel=キャンセルしました' \
        'edit.same=現在の値と同じです' \
        'dedup.none=✓ 重複はありません' \
        'dedup.head=重複が見つかりました（実パスで比較するため、/bin と /usr/bin も同一とみなします）：' \
        'dedup.managed=編集可能' \
        'dedup.inherited=継承' \
        'dedup.row=  #%-2d [%s] %s' \
        'dedup.prompt=  残す # 番号を入力（Enter = #%s、s = 中止）: ' \
        'dedup.skipped=  中止しました' \
        'dedup.notgroup=  pathed: #%s はこのグループにありません。中止しました' \
        'dedup.inherited_note=（継承項目、今回のセッションのみ削除）' \
        'dedup.kept=  ✓ #%d を残しました' \
        'dedup.nochange=変更はありません' \
        'save.done=✓ 保存しました：fish_user_paths %d 件、現在の PATH %d 件' \
        'save.deduped=⚠ 保存前に重複 %d 件を自動で除外しました（fish 自体も fish_user_paths を重複排除します）' \
        'save.shadowed=⚠ 継承項目 %d 件は編集可能層の同名項目に隠され、単独では表示されなくなります' \
        'conf.reloaded=✓ 設定を再読み込みしました' \
        'undo.none=pathed: 取り消せる変更はありません' \
        'undo.done=元に戻しました' \
        'reload.confirm=未保存の変更は失われます。続行しますか？[y/N]: ' \
        'reload.cancel=キャンセルしました' \
        'reload.done=再読み込みしました' \
        'quit.prompt=未保存の変更：[s] 保存して終了 / [d] 破棄 / [c] キャンセル: ' \
        'quit.continue=編集を続けます' \
        'quit.discard=変更を破棄しました' \
        'eof=pathed: 入力が終了しました' \
        'eof.dirty=pathed: 入力が終了しました。未保存の変更は破棄されました' \
        'conf.title=設定ファイル：%s' \
        'conf.none=（見つかりません。%s を作成できます）' \
        'conf.lang=言語：%s' \
        'conf.lang_auto=（auto、%s=%s による）' \
        'conf.lang_none=（auto、LC_ALL/LC_MESSAGES/LANG が見つからないため en にフォールバック）' \
        'conf.theme=テーマ：%s' \
        'conf.prompt=プロンプトテンプレート：%s' \
        'conf.sample=例（未保存状態）：%s' \
        'conf.colors=色：' \
        'conf.color_row=  %-8s %s' \
        'conf.color_none=（なし）' \
        'usage.dump=  pathed --dump-lang <code>  言語パックを書き出す（翻訳・追加用）' \
        'conf.lang_dir=言語パックのディレクトリ：%s' \
        'conf.lang_map=locale マップ：%s' \
        'err.lang_unavailable=pathed: %s の言語パックがありません。フォールバックします' \
        'err.lang_pack=pathed: 言語パックの読み込みに失敗：%s' \
        'err.no_lang=pathed: その言語パックはありません：%s' \
        'conf.nocolor=（無効：出力が端末でない、または NO_COLOR / TERM=dumb）'
end
