function _pathed_msgs_eo
    set -g __pathed_msg_eo \
        'usage.head=Uzado:' \
        'usage.interactive=  pathed            interage redakti PATH' \
        'usage.list=  pathed --list     montri PATH kun devenmarkoj' \
        'usage.config=  pathed --config   montri la efektivan agordon' \
        'usage.help=  pathed --help     montri ĉi tiun helpon' \
        'usage.version=  pathed --version  montri la version' \
        'usage.model_head=PATH konsistas el du tavoloj:' \
        'usage.model_managed=  1. redaktebla = la universalo fish_user_paths, restas post restarto' \
        'usage.model_inherited=  2. heredita = eroj el la gepatra medio, nurlegebla' \
        'usage.model_foot=Redaktoj iras nur al tavolo 1; uzu D por forigi tavolo-2 erojn dum ĉi tiu sesio.' \
        'usage.config_hint=agorda dosiero: %s' \
        'banner=tajpu ? por komandoj, q por eliri (s konservas)' \
        'render.header=PATH: %d eroj = %d redakteblaj + %d hereditaj' \
        'render.note=  nur la redaktebla tavolo estas konservata; hereditaj eroj venas el la medio' \
        'render.empty=(malplena)' \
        'render.sep=  ── hereditaj (nurlegeblaj; D forigas dum ĉi tiu sesio) ──' \
        'render.missing=(mankas)' \
        'render.dup=(duplikato #%d)' \
        'help.d=  d N [N...]   forigi redakteblajn erojn (2 / 2 3 / 1-3)' \
        'help.D=  D N [N...]   forigi hereditajn erojn nur dum ĉi tiu sesio' \
        'help.e=  e N [pado]    redakti eron N surloke (demandas se pado mankas)' \
        'help.a=  a pado        aldoni ĉe la fino' \
        'help.i=  i N pado      enmeti ĉe pozicio N (N = redakteblaj + 1 aldonas)' \
        'help.m=  m             duonmeme malduobligi: trairi grupojn unu post unu' \
        'help.s=  s             konservi en fish_user_paths kaj apliki tuj' \
        'help.u=  u             malfari la lastan ŝanĝon (ĝis 20 paŝoj)' \
        'help.r=  r             forĵeti la bufron kaj reŝargi' \
        'help.R=  R             reŝargi la agordan dosieron (lingvo/etoso/prompto)' \
        'help.q=  q             eliri (demandas s/d/c se estas nekonservitaj ŝanĝoj)' \
        'err.unknown=pathed: nekonata komando "%s", tajpu ? por helpo' \
        'err.bad_index=pathed: malbona indekso "%s" (ekzemploj: d 2 / d 1-3)' \
        'err.need_index=pathed: almenaŭ unu indekso necesas, ekz. d 2' \
        'err.range=pathed: indekso ekster limo: %d (estas %d eroj)' \
        'err.inherited_del=pathed: #%s venas el la medio kaj ne povas esti forigita daŭre.' \
        'err.inherited_del_hint=        Uzu D por forigi ĝin dum ĉi tiu sesio; ŝanĝu la supran agordon por forigi ĝin por ĉiam.' \
        'err.force_managed=pathed: #%d estas redaktebla, uzu d por ke la ŝanĝo restu.' \
        'err.edit_inherited=pathed: #%d venas el la medio kaj ne povas esti redaktita daŭre.' \
        'err.edit_inherited_hint=        Enmetu novan padon per i (ĝi prioritatas); la heredita ero restas ĉe la fino.' \
        'err.add_usage=pathed: uzado: a <pado>' \
        'err.insert_usage=pathed: uzado: i <pozicio> <pado>' \
        'err.insert_range=pathed: pozicio devas esti en 1..%d' \
        'err.edit_usage=pathed: uzado: e <indekso> [pado]' \
        'err.edit_dup=pathed: tiu pado jam ekzistas ĉe #%d; rulu m aŭ forigu la duplikaton unue' \
        'op.edit_dup_prompt=  [s] preterlasi / [x] skribi tamen: ' \
        'err.config=pathed: malsukcesis ŝargi agordan dosieron: %s' \
        'err.lang=pathed: nekonata lingvo %s, ŝaltas aŭtomatan detekton' \
        'err.theme=pathed: nekonata etoso %s, revenas al auto' \
        'op.deleted=  - #%d %s' \
        'op.deleted_session=  - #%d %s (nur ĉi tiu sesio)' \
        'op.added=  + #%d %s' \
        'op.edited=  ~ #%d %s → %s' \
        'op.exists=jam ekzistas: #%d %s' \
        'op.move_prompt=  [m] movi ĉi tien / [s] preterlasi / [x] aldoni tamen: ' \
        'op.skipped=  preterlasita' \
        'op.at=jam ĉe #%d, nenio por movi' \
        'edit.current=nuna #%d: %s' \
        'edit.prompt=nova pado (malplena nuligas): ' \
        'edit.cancel=nuligita' \
        'edit.same=identa al la nuna valoro' \
        'dedup.none=✓ neniuj duplikatoj trovitaj' \
        'dedup.head=duplikatoj trovitaj (komparitaj per reala pado, do /bin kaj /usr/bin kalkulas kiel unu):' \
        'dedup.managed=redaktebla' \
        'dedup.inherited=heredita' \
        'dedup.row=  #%-2d [%s] %s' \
        'dedup.prompt=  kiun # konservi? (Enter = #%s, s = preterlasi): ' \
        'dedup.skipped=  preterlasita' \
        'dedup.notgroup=  pathed: #%s ne estas en ĉi tiu grupo, preterlasita' \
        'dedup.inherited_note=(heredita; forigita nur por ĉi tiu sesio)' \
        'dedup.kept=  ✓ konservis #%d' \
        'dedup.nochange=neniuj ŝanĝoj' \
        'save.done=✓ konservita: fish_user_paths havas %d erojn, PATH havas %d' \
        'save.deduped=⚠ forigis %d duplikaton(j) antaŭ konservado (fish mem malduobligas fish_user_paths)' \
        'save.shadowed=⚠ %d hereditaj eroj estas kaŝitaj de redakteblaj samnomaj eroj kaj ne aperos aparte' \
        'conf.reloaded=✓ agordo reŝargita' \
        'undo.none=pathed: nenio por malfari' \
        'undo.done=malfarita' \
        'reload.confirm=nekonservitaj ŝanĝoj perditos, ĉu daŭrigi? [y/N]: ' \
        'reload.cancel=nuligita' \
        'reload.done=reŝargita' \
        'quit.prompt=nekonservitaj ŝanĝoj: [s] konservi kaj eliri / [d] forĵeti / [c] nuligi: ' \
        'quit.continue=daŭrigas' \
        'quit.discard=ŝanĝoj forĵetitaj' \
        'eof=pathed: fino de enigo' \
        'eof.dirty=pathed: fino de enigo, nekonservitaj ŝanĝoj forĵetitaj' \
        'conf.title=agorda dosiero: %s' \
        'conf.none=(ne trovita, kreu %s)' \
        'conf.lang=lingvo: %s' \
        'conf.lang_auto=(auto, el %s=%s)' \
        'conf.lang_none=(auto, LC_ALL/LC_MESSAGES/LANG ne trovita, revenas al en)' \
        'conf.theme=etoso: %s' \
        'conf.prompt=prompta ŝablono: %s' \
        'conf.sample=ekzemplo (nekonservita): %s' \
        'conf.colors=koloroj:' \
        'conf.color_row=  %-8s %s' \
        'conf.color_none=(neniu)' \
        'usage.dump=  pathed --dump-lang <code>  elporti lingvopakaĵon (por traduki)' \
        'conf.lang_dir=lingvopaka dosierujo: %s' \
        'conf.lang_map=locale-mapado: %s' \
        'err.lang_unavailable=pathed: neniu lingvopakaĵo por %s, revenas' \
        'err.lang_pack=pathed: malsukcesis ŝargi lingvopakaĵon: %s' \
        'err.no_lang=pathed: ne ekzistas tia lingvopakaĵo: %s' \
        'conf.nocolor=(malŝaltita: eligo ne estas terminalo, aŭ NO_COLOR / TERM=dumb)'
end
