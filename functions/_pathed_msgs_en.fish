function _pathed_msgs_en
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
        'usage.dump=  pathed --dump-lang <code>  dump a language pack (for translating)' \
        'conf.lang_dir=lang dir: %s' \
        'conf.lang_map=locale map: %s' \
        'err.lang_unavailable=pathed: no language pack for %s, falling back' \
        'err.lang_pack=pathed: failed to load language pack: %s' \
        'err.no_lang=pathed: no such language pack: %s' \
        'conf.nocolor=(disabled: stdout is not a terminal, or NO_COLOR / TERM=dumb)'
end
