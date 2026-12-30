extends Control

@onready var parallax_bg: ParallaxBackground = $ParallaxBackground
@onready var summary_label: Label = $UI/Margin/RootVBox/HeaderRow/SummaryLabel
@onready var tab_quests_btn: Button = $UI/Margin/RootVBox/TabRow/TabQuestsBtn
@onready var tab_relics_btn: Button = $UI/Margin/RootVBox/TabRow/TabRelicsBtn
@onready var tab_map_btn: Button = $UI/Margin/RootVBox/TabRow/TabMapBtn
@onready var content_scroll: ScrollContainer = $UI/Margin/RootVBox/ContentPanel/ContentScroll
@onready var content_host: VBoxContainer = $UI/Margin/RootVBox/ContentPanel/ContentScroll/ContentHost
@onready var back_btn: Button = $UI/Margin/RootVBox/BottomRow/BackBtn

var current_tab: String = "quests"


func _ready() -> void:
	get_tree().paused = false
	var pm := GameProgress.ensure(get_tree())
	if pm:
		if pm.is_practice_mode():
			pm.exit_practice_mode()
		pm.pause_journey_timer()
	var em := ExplorationManager.ensure(get_tree())
	if em:
		em.clear_toast()
		em.clear_challenge_return_anchor()
	show_tab("quests")
	if tab_quests_btn:
		tab_quests_btn.grab_focus()


func _process(delta: float) -> void:
	if parallax_bg:
		parallax_bg.scroll_offset.x -= 12.0 * delta


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_btn_pressed()


func show_tab(tab_name: String) -> void:
	current_tab = tab_name
	_update_header()
	_highlight_tabs()
	_clear_content()
	if content_scroll:
		content_scroll.scroll_vertical = 0
	match current_tab:
		"relics":
			_build_relics_view()
		"map":
			_build_map_view()
		_:
			_build_quests_view()


func _update_header() -> void:
	var em := ExplorationManager.ensure(get_tree())
	if em == null:
		return
	var q_total := ExplorationCatalog.QUESTS.size()
	var q_done := em.get_active_completed_quest_count()
	var r_total := ExplorationCatalog.RELICS.size()
	var r_done := em.get_active_relic_count()
	var s_total := ExplorationCatalog.SECRETS.size()
	var s_done := em.get_active_secret_count()
	var ch_total := ExplorationCatalog.CHALLENGES.size()

	# Contadores 100% calculados a partir dos dados reais ativos (zero divergencia entre abas e totais)
	if tab_quests_btn:
		tab_quests_btn.text = "MISSÕES (%d)" % q_total
	if tab_relics_btn:
		tab_relics_btn.text = "RELÍQUIAS (%d/%d)" % [r_done, r_total]
	if tab_map_btn:
		tab_map_btn.text = "MAPA E DESAFIOS (%d)" % ch_total

	if summary_label:
		summary_label.text = "TOTAL: %d PCT | MIS: %d/%d | REL: %d/%d | SEG: %d/%d" % [
			em.get_overall_completion_percent(),
			q_done, q_total,
			r_done, r_total,
			s_done, s_total,
		]


func _highlight_tabs() -> void:
	var active_col := Color("#fbbf24")
	var idle_col := Color("#cbd5e1")
	if tab_quests_btn:
		tab_quests_btn.add_theme_color_override("font_color", active_col if current_tab == "quests" else idle_col)
	if tab_relics_btn:
		tab_relics_btn.add_theme_color_override("font_color", active_col if current_tab == "relics" else idle_col)
	if tab_map_btn:
		tab_map_btn.add_theme_color_override("font_color", active_col if current_tab == "map" else idle_col)


func _clear_content() -> void:
	if content_host == null:
		return
	for c in content_host.get_children():
		c.queue_free()


func _make_card(border_col: Color) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.08, 0.16, 0.90)
	style.border_color = border_col
	style.set_border_width_all(1)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 5.0
	card.add_theme_stylebox_override("panel", style)
	return card


func _build_quests_view() -> void:
	var em := ExplorationManager.ensure(get_tree())
	if em == null or content_host == null:
		return

	var q_done := em.get_active_completed_quest_count()
	var q_total := ExplorationCatalog.QUESTS.size()
	var intro := Label.new()
	intro.text = "MISSÕES ATIVAS NOS QUATRO MUNDOS (%d/%d CONCLUÍDAS)" % [q_done, q_total]
	intro.add_theme_color_override("font_color", Color("#7dd3fc"))
	content_host.add_child(intro)

	for q: Dictionary in ExplorationCatalog.QUESTS:
		var qid := str(q["id"])
		var goal := int(q.get("goal", 1))
		var prog := mini(goal, em.get_quest_progress(qid))
		var done := em.is_quest_completed(qid)
		var claimed := em.is_quest_claimed(qid)

		var border_col := Color("#3ddc84") if claimed else (Color("#fbbf24") if done else Color("#334155"))
		var card := _make_card(border_col)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var left := VBoxContainer.new()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.add_theme_constant_override("separation", 2)
		row.add_child(left)

		var title := Label.new()
		title.text = "[%s] %s (%d/%d)" % [str(q.get("category", "GERAL")), str(q["title"]), prog, goal]
		title.add_theme_color_override("font_color", Color("#3ddc84") if done else Color("#f8fafc"))
		left.add_child(title)

		var desc := Label.new()
		desc.text = str(q["desc"])
		desc.add_theme_color_override("font_color", Color("#94a3b8"))
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		left.add_child(desc)

		var right := VBoxContainer.new()
		right.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(right)

		var rew_lbl := Label.new()
		var extra_txt := " +1 VIDA" if bool(q.get("extra_life", false)) else ""
		rew_lbl.text = "+%d MOEDAS%s" % [int(q.get("reward_coins", 15)), extra_txt]
		rew_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rew_lbl.add_theme_color_override("font_color", Color("#fde047"))
		right.add_child(rew_lbl)

		if claimed:
			var st := Label.new()
			st.text = "RESGATADA [OK]"
			st.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			st.add_theme_color_override("font_color", Color("#3ddc84"))
			right.add_child(st)
		elif done:
			var claim_btn := Button.new()
			claim_btn.text = "RESGATAR"
			claim_btn.add_theme_color_override("font_color", Color("#fbbf24"))
			claim_btn.pressed.connect(func() -> void:
				GameSettings.trigger_haptic_event("menu")
				em.claim_quest_reward(qid)
				show_tab("quests")
			)
			right.add_child(claim_btn)
		else:
			var st := Label.new()
			st.text = "EM ANDAMENTO"
			st.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			st.add_theme_color_override("font_color", Color("#64748b"))
			right.add_child(st)

		content_host.add_child(card)


func _build_relics_view() -> void:
	var em := ExplorationManager.ensure(get_tree())
	if em == null or content_host == null:
		return

	var r_done := em.get_active_relic_count()
	var r_total := ExplorationCatalog.RELICS.size()
	var intro := Label.new()
	intro.text = "RELÍQUIAS DISPONÍVEIS NOS QUATRO MUNDOS (%d/%d ENCONTRADAS)" % [r_done, r_total]
	intro.add_theme_color_override("font_color", Color("#fbbf24"))
	content_host.add_child(intro)

	for wid: String in ExplorationCatalog.WORLD_IDS:
		var w_header := Label.new()
		w_header.text = str(ExplorationCatalog.WORLD_NAMES.get(wid, wid))
		w_header.add_theme_color_override("font_color", ExplorationCatalog.WORLD_ACCENTS.get(wid, Color("#38bdf8")))
		content_host.add_child(w_header)

		for r: Dictionary in ExplorationCatalog.RELICS:
			if str(r["world_id"]) != wid:
				continue
			var rid := str(r["id"])
			var owned := em.is_relic_collected(rid)
			var card := _make_card(ExplorationCatalog.WORLD_ACCENTS.get(wid, Color("#38bdf8")) if owned else Color("#334155"))
			var vbox := VBoxContainer.new()
			vbox.add_theme_constant_override("separation", 2)
			card.add_child(vbox)

			var title := Label.new()
			title.text = "%s — %s" % [str(r["name"]), "ENCONTRADA [OK]" if owned else "NÃO ENCONTRADA"]
			title.add_theme_color_override("font_color", Color("#3ddc84") if owned else Color("#94a3b8"))
			vbox.add_child(title)

			var desc := Label.new()
			desc.text = str(r["desc"]) if owned else "EXPLORE AS ROTAS ELEVADAS DESTE MUNDO PARA ENCONTRAR."
			desc.add_theme_color_override("font_color", Color("#cbd5e1") if owned else Color("#64748b"))
			desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vbox.add_child(desc)

			content_host.add_child(card)


func _build_map_view() -> void:
	var em := ExplorationManager.ensure(get_tree())
	if em == null or content_host == null:
		return

	var intro := Label.new()
	intro.text = "MAPA VISUAL DOS QUATRO MUNDOS (%d PCT CONCLUÍDO)" % em.get_overall_completion_percent()
	intro.add_theme_color_override("font_color", Color("#3ddc84"))
	content_host.add_child(intro)

	# Mapa visual horizontal simplificado conectando Mundo 1 -> Mundo 2 -> Mundo 3 -> Mundo 4
	var chain_card := _make_card(Color("#38bdf8"))
	var chain_vbox := VBoxContainer.new()
	chain_vbox.add_theme_constant_override("separation", 4)
	chain_card.add_child(chain_vbox)

	var chain_row := HBoxContainer.new()
	chain_row.alignment = BoxContainer.ALIGNMENT_CENTER
	chain_row.add_theme_constant_override("separation", 4)
	chain_vbox.add_child(chain_row)

	for i: int in range(ExplorationCatalog.WORLD_IDS.size()):
		var wid := ExplorationCatalog.WORLD_IDS[i]
		var sum := em.get_world_summary(wid)
		var accent: Color = ExplorationCatalog.WORLD_ACCENTS.get(wid, Color("#38bdf8"))
		var unlocked := bool(sum["unlocked"])
		var node_box := PanelContainer.new()
		node_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.06, 0.11, 0.22, 0.95) if unlocked else Color(0.06, 0.06, 0.09, 0.85)
		st.border_color = accent if unlocked else Color("#475569")
		st.set_border_width_all(1)
		st.content_margin_left = 4.0
		st.content_margin_right = 4.0
		st.content_margin_top = 3.0
		st.content_margin_bottom = 3.0
		node_box.add_theme_stylebox_override("panel", st)
		var nl := Label.new()
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var short_nm := str(ExplorationCatalog.WORLD_SHORT_NAMES.get(wid, wid))
		nl.text = "%s\n%d PCT" % [short_nm, int(sum["percent"])] if unlocked else "%s\nBLOQ." % short_nm
		nl.add_theme_color_override("font_color", accent if unlocked else Color("#64748b"))
		node_box.add_child(nl)
		chain_row.add_child(node_box)

		if i < ExplorationCatalog.WORLD_IDS.size() - 1:
			var arrow := Label.new()
			arrow.text = "->"
			arrow.add_theme_color_override("font_color", Color("#fbbf24"))
			chain_row.add_child(arrow)

	# Conexoes reais de portais secretos existentes nas fases
	var links_lbl := Label.new()
	links_lbl.text = "PORTAIS REAIS: 1-1 <-> 2-1 | 2-3 -> 3-1 | 3-1 -> 4-1 | 4-1 -> 1-1"
	links_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	links_lbl.add_theme_color_override("font_color", Color("#94a3b8"))
	chain_vbox.add_child(links_lbl)
	content_host.add_child(chain_card)

	# Cards detalhados por mundo + acesso direto ao Desafio Opcional de cada mundo
	for wid: String in ExplorationCatalog.WORLD_IDS:
		var s := em.get_world_summary(wid)
		var accent: Color = ExplorationCatalog.WORLD_ACCENTS.get(wid, Color("#38bdf8"))
		var unlocked := bool(s["unlocked"])
		var card := _make_card(accent if unlocked else Color("#475569"))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var left := VBoxContainer.new()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.add_theme_constant_override("separation", 2)
		row.add_child(left)

		var head := Label.new()
		var state_txt := "DESBLOQUEADO" if unlocked else "BLOQUEADO"
		head.text = "%s — %s (%d PCT)" % [str(ExplorationCatalog.WORLD_NAMES[wid]), state_txt, int(s["percent"])]
		head.add_theme_color_override("font_color", accent if unlocked else Color("#94a3b8"))
		left.add_child(head)

		var stats1 := Label.new()
		stats1.text = "FASES: %d/%d | CHEFE: %s | SEGREDOS: %d/%d | RELÍQUIA: %d/%d" % [
			int(s["stages"]), int(s["stages_total"]),
			"OK" if bool(s["boss_done"]) else "PEND.",
			int(s["secrets"]), int(s["secrets_total"]),
			int(s["relics"]), int(s["relics_total"]),
		]
		stats1.add_theme_color_override("font_color", Color("#cbd5e1"))
		left.add_child(stats1)

		var ch_dict := ExplorationCatalog.get_challenge_for_world(wid)
		if not ch_dict.is_empty():
			var ch_id := str(ch_dict["id"])
			var ch_done := em.is_challenge_completed(ch_id)
			var ch_btn := Button.new()
			ch_btn.disabled = not unlocked
			ch_btn.text = "DESAFIO [OK]" if ch_done else "DESAFIO"
			ch_btn.add_theme_color_override("font_color", Color("#3ddc84") if ch_done else Color("#fbbf24"))
			ch_btn.pressed.connect(func() -> void:
				GameSettings.trigger_haptic_event("menu")
				em.clear_challenge_return_anchor()
				SpecialChallengeRoom.configure_challenge(ch_id, "res://Scenes/exploration_journal.tscn")
				get_tree().change_scene_to_file("res://Scenes/special_challenge.tscn")
			)
			row.add_child(ch_btn)

		content_host.add_child(card)


func _on_tab_quests_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	show_tab("quests")


func _on_tab_relics_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	show_tab("relics")


func _on_tab_map_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	show_tab("map")


func _on_back_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
