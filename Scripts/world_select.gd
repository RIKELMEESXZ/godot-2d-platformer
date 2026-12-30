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
	if summary_label and pm:
		summary_label.text = "MOEDAS: %d | CRISTAIS: %d/24 | SELOS: %d/4" % [
			pm.total_coins_lifetime,
			pm.get_total_collected_crystals(),
			_count_world_seals(pm),
		]

	if worlds_grid == null:
		return
	for c in worlds_grid.get_children():
		c.queue_free()
	_first_focus_btn = null

	for w: Dictionary in WorldRegistry.WORLDS:
		var wid: String = str(w["id"])
		var accent: Color = w["accent"]
		var playable: bool = bool(w["playable"])
		var unlocked: bool = playable and (pm == null or pm.is_world_unlocked(wid))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL

		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.04, 0.08, 0.16, 0.90) if unlocked else Color(0.05, 0.06, 0.10, 0.78)
		style.border_color = accent if unlocked else Color(0.28, 0.34, 0.44, 0.85)
		style.set_border_width_all(2)
		style.content_margin_left = 7.0
		style.content_margin_right = 7.0
		style.content_margin_top = 5.0
		style.content_margin_bottom = 5.0
		card.add_theme_stylebox_override("panel", style)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 3)
		card.add_child(vbox)

		var head_row := HBoxContainer.new()
		head_row.add_theme_constant_override("separation", 4)
		vbox.add_child(head_row)

		var title := Label.new()
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.clip_text = true
		title.text = "M%d — %s" % [int(w["number"]), str(w["name"])]
		title.add_theme_color_override("font_color", accent if unlocked else Color("#94a3b8"))
		head_row.add_child(title)

		var lock_lbl := Label.new()
		lock_lbl.text = "ABERTO" if unlocked else "BLOQ."
		lock_lbl.add_theme_color_override("font_color", Color("#3ddc84") if unlocked else Color("#fb7185"))
		head_row.add_child(lock_lbl)

		var arena: Dictionary = w.get("arena", {})
		var boss_name := str(arena.get("label", "CHEFE")).replace("ARENA: ", "")
		var sub := Label.new()
		sub.clip_text = true
		sub.text = "CHEFE: %s" % boss_name
		sub.add_theme_color_override("font_color", Color("#cbd5e1") if unlocked else Color("#64748b"))
		vbox.add_child(sub)

		var stages: Array = w.get("stages", [])
		var done_stages := 0
		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 3)
		vbox.add_child(btn_row)

		for s_idx: int in range(stages.size()):
			var st_dict: Dictionary = stages[s_idx]
			var st_key: String = str(st_dict["key"])
			var st_scene: String = str(st_dict["scene"])
			var done := pm != null and (st_key in pm.completed_stages or pm.is_world_stage_completed(st_key))
			if done:
				done_stages += 1
			var b := Button.new()
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = not unlocked
			b.text = ("%d-%d+" % [int(w["number"]), s_idx + 1]) if done else ("%d-%d" % [int(w["number"]), s_idx + 1])
			b.pressed.connect(_launch_stage.bind(wid, st_key, st_scene))
			btn_row.add_child(b)
			if unlocked and _first_focus_btn == null:
				_first_focus_btn = b

		var boss_done := false
		if not arena.is_empty():
			var a_key: String = str(arena["key"])
			var a_scene: String = str(arena["scene"])
			boss_done = pm != null and (
				(wid == "world_1" and pm.is_achievement_unlocked("sanctuary_victor"))
				or pm.is_world_stage_completed(a_key)
			)
			var ab := Button.new()
			ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ab.disabled = not unlocked
			ab.text = "CHEFE+" if boss_done else "CHEFE"
			ab.add_theme_color_override("font_color", Color("#3ddc84") if boss_done else Color("#fbbf24"))
			ab.pressed.connect(_launch_stage.bind(wid, a_key, a_scene, boss_done))
			btn_row.add_child(ab)

		var status := Label.new()
		status.clip_text = true
		var b_title: String = str(w.get("badge_title", ""))
		if boss_done:
			status.text = "FASES: %d/%d | %s [OK]" % [done_stages, stages.size(), b_title]
			status.add_theme_color_override("font_color", Color("#3ddc84"))
		elif unlocked:
			status.text = "FASES: %d/%d | CHEFE: PENDENTE" % [done_stages, stages.size()]
			status.add_theme_color_override("font_color", Color("#7dd3fc"))
		else:
			status.text = "VENÇA O MUNDO ANTERIOR PARA DESBLOQUEAR"
			status.add_theme_color_override("font_color", Color("#64748b"))
		vbox.add_child(status)

		worlds_grid.add_child(card)


func _count_world_seals(pm: GameProgress) -> int:
	var c := 0
	if pm.is_achievement_unlocked("sanctuary_victor"):
		c += 1
	for bid: String in ["lunar_conqueror", "core_master", "abyss_master"]:
		if bid in pm.world_badges:
			c += 1
	return c


func _launch_stage(world_id: String, stage_key: String, scene_path: String, is_boss_plus: bool = false) -> void:
	GameSettings.trigger_haptic_event("menu")
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.set_boss_plus_active(is_boss_plus)
		pm.reset_world_lives(world_id)
	if world_id == "world_1" and pm:
		if stage_key == "stage_3_boss":
			get_tree().change_scene_to_file(pm.start_boss_rematch("world_1", is_boss_plus))
			return
		get_tree().change_scene_to_file(pm.start_practice_stage(stage_key))
		return
	get_tree().change_scene_to_file(scene_path)


func _on_proc_cavern_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	const ProcScript = preload("res://Scripts/procedural_stage.gd")
	ProcScript.configure_next_run(0, "cavern")
	get_tree().change_scene_to_file("res://Scenes/procedural_stage.tscn")


func _on_proc_lunar_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	const ProcScript = preload("res://Scripts/procedural_stage.gd")
	ProcScript.configure_next_run(0, "lunar")
	get_tree().change_scene_to_file("res://Scenes/procedural_stage.tscn")


func _on_proc_core_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	const ProcScript = preload("res://Scripts/procedural_stage.gd")
	ProcScript.configure_next_run(0, "core")
	get_tree().change_scene_to_file("res://Scenes/procedural_stage.tscn")


func _on_proc_aquatic_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	const ProcScript = preload("res://Scripts/procedural_stage.gd")
	ProcScript.configure_next_run(0, "aquatic")
	get_tree().change_scene_to_file("res://Scenes/procedural_stage.tscn")


func _on_back_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
