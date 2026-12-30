extends Control

const RELICS_TEX: Texture2D = preload("res://pastas/exploration/relics_sheet.png")
const UI_THEME: Theme = preload("res://pastas/ui/underground_theme.tres")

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
		pm.pause_journey_timer()
	var em := ExplorationManager.ensure(get_tree())
	if em:
		em.clear_toast()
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
	if summary_label and em:
		summary_label.text = "TOTAL: %d PCT | SEG: %d/%d | REL: %d/%d | BAÚS: %d/%d" % [
			em.get_overall_completion_percent(),
			em.discovered_secrets.size(), ExplorationCatalog.SECRETS.size(),
			em.collected_relics.size(), ExplorationCatalog.RELICS.size(),
			em.opened_chests.size(), ExplorationCatalog.CHESTS.size(),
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
	for c: Node in content_host.get_children():
		c.queue_free()


func _build_quests_view() -> void:
	var em := ExplorationManager.ensure(get_tree())
	var intro := Label.new()
	intro.text = "MISSÕES DE EXPLORAÇÃO (%d/%d CONCLUÍDAS)" % [em.completed_quests.size(), ExplorationCatalog.QUESTS.size()]
	intro.add_theme_color_override("font_color", Color("#7dd3fc"))
	content_host.add_child(intro)

	for q: Dictionary in ExplorationCatalog.QUESTS:
		var qid: String = str(q["id"])
		var done: bool = em.is_quest_completed(qid)
		var prog: int = em.get_quest_progress(qid)
		var goal: int = int(q["goal"])

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.05, 0.14, 0.12, 0.90) if done else Color(0.04, 0.08, 0.16, 0.88)
		st.border_color = Color("#3ddc84") if done else Color("#334155")
		st.set_border_width_all(1)
		st.content_margin_left = 8.0
		st.content_margin_right = 8.0
		st.content_margin_top = 4.0
		st.content_margin_bottom = 4.0
		card.add_theme_stylebox_override("panel", st)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var left := VBoxContainer.new()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.add_theme_constant_override("separation", 2)
		row.add_child(left)

		var title := Label.new()
		title.text = "[%s] %s" % [str(q["category"]), str(q["title"])]
		title.add_theme_color_override("font_color", Color("#3ddc84") if done else Color("#fbbf24"))
		left.add_child(title)

		var desc := Label.new()
		desc.text = str(q["desc"])
		desc.add_theme_color_override("font_color", Color("#cbd5e1"))
		left.add_child(desc)

		var right := VBoxContainer.new()
		right.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(right)

		var claimed: bool = em.is_quest_claimed(qid)
		var rew_extra := " +1 VIDA" if bool(q.get("extra_life", false)) else ""
		if done and not claimed:
			var claim_btn := Button.new()
			claim_btn.text = "RESGATAR +%dM%s" % [int(q.get("reward_coins", 0)), rew_extra]
			claim_btn.add_theme_color_override("font_color", Color("#fbbf24"))
			claim_btn.pressed.connect(func() -> void:
				em.claim_quest_reward(qid)
				show_tab("quests")
			)
			right.add_child(claim_btn)
		else:
			var status_lbl := Label.new()
			status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			status_lbl.text = "RESGATADA" if claimed else ("%d/%d" % [prog, goal])
			status_lbl.add_theme_color_override("font_color", Color("#3ddc84") if claimed else Color("#38bdf8"))
			right.add_child(status_lbl)

			var rew_lbl := Label.new()
			rew_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			rew_lbl.text = "+%d MOEDAS%s" % [int(q.get("reward_coins", 0)), rew_extra]
			rew_lbl.add_theme_color_override("font_color", Color("#fde047"))
			right.add_child(rew_lbl)

		content_host.add_child(card)


func _build_relics_view() -> void:
	var em := ExplorationManager.ensure(get_tree())
	var intro := Label.new()
	intro.text = "COLEÇÃO DE RELÍQUIAS DOS QUATRO MUNDOS (%d/%d)" % [em.collected_relics.size(), ExplorationCatalog.RELICS.size()]
	intro.add_theme_color_override("font_color", Color("#fbbf24"))
	content_host.add_child(intro)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	content_host.add_child(grid)

	for r: Dictionary in ExplorationCatalog.RELICS:
		var rid: String = str(r["id"])
		var owned: bool = em.is_relic_collected(rid)
		var is_spirit: bool = bool(r.get("spiritual", false))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.06, 0.10, 0.20, 0.92) if owned else Color(0.03, 0.05, 0.10, 0.85)
		st.border_color = (Color("#c084fc") if is_spirit else Color("#fbbf24")) if owned else Color("#334155")
		st.set_border_width_all(1)
		st.content_margin_left = 6.0
		st.content_margin_right = 6.0
		st.content_margin_top = 5.0
		st.content_margin_bottom = 5.0
		card.add_theme_stylebox_override("panel", st)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)

		var atlas := AtlasTexture.new()
		atlas.atlas = RELICS_TEX
		atlas.region = Rect2(int(r.get("icon_idx", 0)) * 32, 0, 32, 32)
		var icon := TextureRect.new()
		icon.texture = atlas
		icon.custom_minimum_size = Vector2(28.0, 28.0)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.modulate = Color.WHITE if owned else Color(0.22, 0.25, 0.34, 0.85)
		row.add_child(icon)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)

		var name_lbl := Label.new()
		name_lbl.text = str(r["name"]) if owned else "RELÍQUIA DESCONHECIDA"
		name_lbl.add_theme_color_override("font_color", (Color("#e879f9") if is_spirit else Color("#fbbf24")) if owned else Color("#64748b"))
		info.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = str(r["desc"]) if owned else ("EXPLORE O %s" % str(ExplorationCatalog.WORLD_NAMES.get(str(r["world_id"]), "MUNDO")))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_color_override("font_color", Color("#cbd5e1") if owned else Color("#475569"))
		info.add_child(desc_lbl)

		grid.add_child(card)


func _build_map_view() -> void:
	var em := ExplorationManager.ensure(get_tree())
	var intro := Label.new()
	intro.text = "MAPA DE EXPLORAÇÃO E PORTAIS DE DESAFIO (%d PCT CONCLUÍDO)" % em.get_overall_completion_percent()
	intro.add_theme_color_override("font_color", Color("#3ddc84"))
	content_host.add_child(intro)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	content_host.add_child(grid)

	for wid: String in ExplorationCatalog.WORLD_IDS:
		var s: Dictionary = em.get_world_summary(wid)
		var accent: Color = ExplorationCatalog.WORLD_ACCENTS.get(wid, Color("#38bdf8"))
		var ch_list := ExplorationCatalog.get_world_ids_for(ExplorationCatalog.CHALLENGES, wid)
		var ch_id: String = ch_list[0] if not ch_list.is_empty() else ""
		var ch_done: bool = not ch_id.is_empty() and em.is_challenge_completed(ch_id)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.04, 0.08, 0.16, 0.92)
		st.border_color = accent
		st.set_border_width_all(2)
		st.content_margin_left = 8.0
		st.content_margin_right = 8.0
		st.content_margin_top = 6.0
		st.content_margin_bottom = 6.0
		card.add_theme_stylebox_override("panel", st)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 3)
		card.add_child(vbox)

		var head := Label.new()
		head.text = "%s (%d PCT)" % [str(ExplorationCatalog.WORLD_NAMES.get(wid, wid)), int(s["percent"])]
		head.add_theme_color_override("font_color", accent)
		vbox.add_child(head)

		var stats1 := Label.new()
		stats1.text = "SEGREDOS: %d/%d | RELÍQUIAS: %d/%d" % [
			int(s["secrets"]), int(s["secrets_total"]),
			int(s["relics"]), int(s["relics_total"]),
		]
		stats1.add_theme_color_override("font_color", Color("#e2e8f0"))
		vbox.add_child(stats1)

		var stats2 := Label.new()
		stats2.text = "BAÚS: %d/%d | GUIA: %d/%d | DESAFIO: %d/%d" % [
			int(s["chests"]), int(s["chests_total"]),
			int(s["npcs"]), int(s["npcs_total"]),
			int(s["challenges"]), int(s["challenges_total"]),
		]
		stats2.add_theme_color_override("font_color", Color("#94a3b8"))
		vbox.add_child(stats2)

		if not ch_id.is_empty():
			var cbtn := Button.new()
			cbtn.name = "Launch_%s" % ch_id
			cbtn.text = "REJOGAR DESAFIO [OK]" if ch_done else "JOGAR DESAFIO ESPECIAL"
			cbtn.add_theme_color_override("font_color", Color("#3ddc84") if ch_done else Color("#fbbf24"))
			cbtn.pressed.connect(_launch_challenge.bind(ch_id))
			vbox.add_child(cbtn)

		grid.add_child(card)


func _launch_challenge(challenge_id: String) -> void:
	SpecialChallengeRoom.configure_challenge(challenge_id, "res://Scenes/exploration_journal.tscn")
	get_tree().change_scene_to_file("res://Scenes/special_challenge.tscn")


func _on_tab_quests_pressed() -> void:
	show_tab("quests")


func _on_tab_relics_pressed() -> void:
	show_tab("relics")


func _on_tab_map_pressed() -> void:
	show_tab("map")


func _on_back_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
