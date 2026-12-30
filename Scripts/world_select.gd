extends Control

@onready var parallax_bg: ParallaxBackground = $ParallaxBackground
@onready var summary_label: Label = $UI/Margin/RootVBox/HeaderRow/SummaryLabel
@onready var worlds_grid: GridContainer = $UI/Margin/RootVBox/WorldsGrid
@onready var proc_cavern_btn: Button = $UI/Margin/RootVBox/BottomRow/ProcCavernBtn
@onready var proc_lunar_btn: Button = $UI/Margin/RootVBox/BottomRow/ProcLunarBtn
@onready var back_btn: Button = $UI/Margin/RootVBox/BottomRow/BackBtn

var _first_focus_btn: Button = null


func _ready() -> void:
	get_tree().paused = false
	var pm := GameProgress.ensure(get_tree())
	if pm:
		if pm.is_practice_mode():
			pm.exit_practice_mode()
		pm.pause_journey_timer()
	_build_world_cards()
	if _first_focus_btn:
		_first_focus_btn.grab_focus()
	elif back_btn:
		back_btn.grab_focus()


func _process(delta: float) -> void:
	if parallax_bg:
		parallax_bg.scroll_offset.x -= 14.0 * delta


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_btn_pressed()


func _build_world_cards() -> void:
	var pm := GameProgress.ensure(get_tree())
	var em := ExplorationManager.ensure(get_tree())
	if summary_label and pm:
		var exp_pct: int = em.get_overall_completion_percent() if em else 0
		summary_label.text = "MOEDAS: %d | CRISTAIS: %d/24 | EXPLORAÇÃO: %d PCT" % [
			pm.total_coins_lifetime,
			pm.get_total_collected_crystals(),
			exp_pct,
		]

	if worlds_grid == null:
		return
	for c in worlds_grid.get_children():
		c.queue_free()
	_first_focus_btn = null

	for w: Dictionary in WorldRegistry.WORLDS:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL

		var accent: Color = w["accent"]
		var playable: bool = bool(w["playable"])
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.04, 0.08, 0.16, 0.90) if playable else Color(0.05, 0.06, 0.10, 0.78)
		style.border_color = accent if playable else Color(0.28, 0.34, 0.44, 0.85)
		style.set_border_width_all(2)
		style.content_margin_left = 8.0
		style.content_margin_right = 8.0
		style.content_margin_top = 6.0
		style.content_margin_bottom = 6.0
		card.add_theme_stylebox_override("panel", style)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 4)
		card.add_child(vbox)

		var title := Label.new()
		title.text = "MUNDO %d — %s" % [int(w["number"]), str(w["name"])]
		title.add_theme_color_override("font_color", accent if playable else Color("#94a3b8"))
		vbox.add_child(title)

		var sub := Label.new()
		sub.text = str(w["subtitle"])
		sub.add_theme_color_override("font_color", Color("#cbd5e1") if playable else Color("#64748b"))
		vbox.add_child(sub)

		if playable:
			var btn_row := HBoxContainer.new()
			btn_row.add_theme_constant_override("separation", 4)
			vbox.add_child(btn_row)

			var stages: Array = w["stages"]
			for s_idx: int in range(stages.size()):
				var st_dict: Dictionary = stages[s_idx]
				var st_key: String = str(st_dict["key"])
				var st_scene: String = str(st_dict["scene"])
				var done := pm != null and (st_key in pm.completed_stages or pm.is_world_stage_completed(st_key))
				var b := Button.new()
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.text = ("%d-%d*" % [int(w["number"]), s_idx + 1]) if done else ("%d-%d" % [int(w["number"]), s_idx + 1])
				b.pressed.connect(_launch_stage.bind(str(w["id"]), st_key, st_scene))
				btn_row.add_child(b)
				if _first_focus_btn == null:
					_first_focus_btn = b

			var arena: Dictionary = w["arena"]
			if not arena.is_empty():
				var a_key: String = str(arena["key"])
				var a_scene: String = str(arena["scene"])
				var a_done := pm != null and pm.is_world_stage_completed(a_key)
				var ab := Button.new()
				ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				ab.text = "CHEFE*" if a_done else "CHEFE"
				ab.add_theme_color_override("font_color", Color("#fbbf24"))
				ab.pressed.connect(_launch_stage.bind(str(w["id"]), a_key, a_scene))
				btn_row.add_child(ab)

			var status := Label.new()
			var b_id: String = str(w.get("badge_id", ""))
			var b_title: String = str(w.get("badge_title", ""))
			var conquered := pm != null and ((not b_id.is_empty() and b_id in pm.world_badges) or (b_id == "sanctuary_victor" and pm.is_achievement_unlocked("sanctuary_victor")))
			var ws_info: Dictionary = em.get_world_summary(str(w["id"])) if em else {}
			var exp_tag := " | SEG %d/%d REL %d/%d" % [
				int(ws_info.get("secrets", 0)), int(ws_info.get("secrets_total", 2)),
				int(ws_info.get("relics", 0)), int(ws_info.get("relics_total", 2)),
			]
			if conquered:
				status.text = "CONQUISTADO [%s]%s" % [b_title, exp_tag]
				status.add_theme_color_override("font_color", Color("#3ddc84"))
			else:
				status.text = "JOGÁVEL (3 FASES + ARENA)%s" % exp_tag
				status.add_theme_color_override("font_color", Color("#7dd3fc"))
			vbox.add_child(status)
		else:
			var soon_btn := Button.new()
			soon_btn.disabled = true
			soon_btn.text = "EM BREVE — EXPANSÃO FUTURA"
			vbox.add_child(soon_btn)

		worlds_grid.add_child(card)


func _launch_stage(world_id: String, stage_key: String, scene_path: String) -> void:
	var pm := GameProgress.ensure(get_tree())
	if world_id == "world_1" and pm:
		if stage_key == "stage_3_boss":
			get_tree().change_scene_to_file(pm.start_boss_rematch())
			return
		get_tree().change_scene_to_file(pm.start_practice_stage(stage_key))
		return
	get_tree().change_scene_to_file(scene_path)


func _on_proc_cavern_btn_pressed() -> void:
	const ProcScript = preload("res://Scripts/procedural_stage.gd")
	ProcScript.configure_next_run(0, "cavern")
	get_tree().change_scene_to_file("res://Scenes/procedural_stage.tscn")


func _on_proc_lunar_btn_pressed() -> void:
	const ProcScript = preload("res://Scripts/procedural_stage.gd")
	ProcScript.configure_next_run(0, "lunar")
	get_tree().change_scene_to_file("res://Scenes/procedural_stage.tscn")


func _on_proc_core_btn_pressed() -> void:
	const ProcScript = preload("res://Scripts/procedural_stage.gd")
	ProcScript.configure_next_run(0, "core")
	get_tree().change_scene_to_file("res://Scenes/procedural_stage.tscn")


func _on_proc_aquatic_btn_pressed() -> void:
	const ProcScript = preload("res://Scripts/procedural_stage.gd")
	ProcScript.configure_next_run(0, "aquatic")
	get_tree().change_scene_to_file("res://Scenes/procedural_stage.tscn")


func _on_exploration_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/exploration_journal.tscn")


func _on_back_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
