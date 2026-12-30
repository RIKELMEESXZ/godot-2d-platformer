extends Control

@onready var parallax_bg: ParallaxBackground = $ParallaxBackground
@onready var world1_tab_btn: Button = $UI/Margin/RootVBox/WorldTabs/World1TabBtn
@onready var world2_tab_btn: Button = $UI/Margin/RootVBox/WorldTabs/World2TabBtn
@onready var world3_tab_btn: Button = $UI/Margin/RootVBox/WorldTabs/World3TabBtn
@onready var world4_tab_btn: Button = $UI/Margin/RootVBox/WorldTabs/World4TabBtn
@onready var stages_header: Label = $UI/Margin/RootVBox/Columns/LeftPanel/LeftVBox/StagesHeader
@onready var stage1_btn: Button = $UI/Margin/RootVBox/Columns/LeftPanel/LeftVBox/Stage1Btn
@onready var stage2_btn: Button = $UI/Margin/RootVBox/Columns/LeftPanel/LeftVBox/Stage2Btn
@onready var stage3_btn: Button = $UI/Margin/RootVBox/Columns/LeftPanel/LeftVBox/Stage3Btn
@onready var boss_btn: Button = $UI/Margin/RootVBox/Columns/LeftPanel/LeftVBox/BossRematchBtn
@onready var special_challenge_btn: Button = $UI/Margin/RootVBox/Columns/LeftPanel/LeftVBox/SpecialChallengeBtn
@onready var boss_best_lbl: Label = $UI/Margin/RootVBox/Columns/LeftPanel/LeftVBox/BossBestLbl
@onready var ach_header: Label = $UI/Margin/RootVBox/Columns/RightPanel/RightVBox/AchHeader
@onready var ach_list: VBoxContainer = $UI/Margin/RootVBox/Columns/RightPanel/RightVBox/AchScroll/AchList
@onready var back_btn: Button = $UI/Margin/RootVBox/BottomRow/BackBtn

var selected_world_id: String = "world_1"


func _ready() -> void:
	get_tree().paused = false
	var pm := GameProgress.ensure(get_tree())
	if pm:
		if pm.is_practice_mode():
			pm.exit_practice_mode()
		pm.pause_journey_timer()
	var em := ExplorationManager.ensure(get_tree())
	if em:
		em.clear_challenge_return_anchor()
	_refresh_ui()
	if stage1_btn:
		stage1_btn.grab_focus()


func _process(delta: float) -> void:
	if parallax_bg:
		parallax_bg.scroll_offset.x -= 12.0 * delta


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_btn_pressed()


func select_world(world_id: String) -> void:
	if WorldRegistry.get_world(world_id).is_empty():
		return
	selected_world_id = world_id
	_refresh_ui()


func _refresh_ui() -> void:
	var pm := GameProgress.ensure(get_tree())
	if pm == null:
		return

	var tab_map := {
		"world_1": world1_tab_btn,
		"world_2": world2_tab_btn,
		"world_3": world3_tab_btn,
		"world_4": world4_tab_btn,
	}
	for wid: String in tab_map.keys():
		var btn: Button = tab_map[wid]
		if btn == null:
			continue
		var w_acc: Color = ExplorationCatalog.WORLD_ACCENTS.get(wid, Color("#38bdf8"))
		btn.add_theme_color_override("font_color", w_acc if wid == selected_world_id else Color("#94a3b8"))

	var w_info := WorldRegistry.get_world(selected_world_id)
	var accent: Color = w_info.get("accent", Color("#38bdf8"))
	var unlocked := pm.is_world_unlocked(selected_world_id)
	if stages_header:
		stages_header.text = "M%d — %s" % [int(w_info.get("number", 1)), str(w_info.get("name", ""))]
		stages_header.add_theme_color_override("font_color", accent if unlocked else Color("#94a3b8"))

	var stages: Array = w_info.get("stages", [])
	var btns: Array[Button] = [stage1_btn, stage2_btn, stage3_btn]
	for idx: int in range(btns.size()):
		var b: Button = btns[idx]
		if b == null or idx >= stages.size():
			continue
		var st_dict: Dictionary = stages[idx]
		var st_key: String = str(st_dict["key"])
		var st_lbl: String = str(st_dict["label"])
		var open := unlocked
		if selected_world_id == "world_1":
			open = pm.is_stage_unlocked_in_profile(st_key)
		b.disabled = not open
		b.text = st_lbl if open else ("%s [BLOQ.]" % st_lbl.substr(0, mini(st_lbl.length(), 14)))

	var arena: Dictionary = w_info.get("arena", {})
	var boss_name := str(arena.get("label", "CHEFE")).replace("ARENA: ", "")
	var boss_plus_ready := pm.is_world_boss_defeated(selected_world_id)
	if boss_btn:
		boss_btn.disabled = not unlocked
		boss_btn.text = ("CHEFE+: %s" % boss_name) if boss_plus_ready else ("REVANCHE: %s" % boss_name)

	var ch := ExplorationCatalog.get_challenge_for_world(selected_world_id)
	if special_challenge_btn:
		if ch.is_empty():
			special_challenge_btn.visible = false
		else:
			special_challenge_btn.visible = true
			special_challenge_btn.disabled = not unlocked
			var em := ExplorationManager.ensure(get_tree())
			var ch_done := em != null and em.is_challenge_completed(str(ch["id"]))
			var ch_short := str(ch["name"]).replace("DESAFIO 1 - ", "").replace("DESAFIO 2 - ", "").replace("DESAFIO 3 - ", "").replace("DESAFIO 4 - ", "")
			special_challenge_btn.text = ("DESAFIO: %s [OK]" % ch_short) if ch_done else ("DESAFIO: %s" % ch_short)

	var best_ms := pm.get_boss_rematch_best_ms(selected_world_id)
	if boss_best_lbl:
		if best_ms > 0:
			boss_best_lbl.text = "RECORDE REVANCHE: %s" % GameProgress.format_time_ms(best_ms)
		else:
			boss_best_lbl.text = "TREINO LIVRE (NÃO AFETA RANKING)"

	_refresh_achievements(pm)


func _refresh_achievements(pm: GameProgress) -> void:
	var valid_ids: Array[String] = []
	for item: Dictionary in GameProgress.ACHIEVEMENTS:
		valid_ids.append(str(item["id"]))
	var total_ach := GameProgress.ACHIEVEMENTS.size()
	var done_ach := 0
	for aid: String in valid_ids:
		if pm.is_achievement_unlocked(aid):
			done_ach += 1
	if ach_header:
		ach_header.text = "CONQUISTAS (%d/%d)" % [done_ach, total_ach]

	if ach_list == null:
		return
	for c in ach_list.get_children():
		c.queue_free()

	for item: Dictionary in GameProgress.ACHIEVEMENTS:
		var aid: String = str(item["id"])
		var title: String = str(item["title"])
		var unlocked := pm.is_achievement_unlocked(aid)
		var lbl := Label.new()
		lbl.text = ("[+] " + title) if unlocked else ("[ ] " + title)
		lbl.add_theme_color_override("font_color", Color("#3ddc84") if unlocked else Color("#64748b"))
		ach_list.add_child(lbl)

	# Selos de conquista dos 4 mundos
	var seals := [
		{"id": "lunar_conqueror", "title": "CONQUISTADOR LUNAR"},
		{"id": "core_master", "title": "SENHOR DO MAGMA"},
		{"id": "abyss_master", "title": "MESTRE DOS ABISMOS"},
	]
	for s: Dictionary in seals:
		var has_seal := str(s["id"]) in pm.world_badges
		var slbl := Label.new()
		slbl.text = ("[+] SELO: " + str(s["title"])) if has_seal else ("[ ] SELO: " + str(s["title"]))
		slbl.add_theme_color_override("font_color", Color("#fbbf24") if has_seal else Color("#475569"))
		ach_list.add_child(slbl)


func _launch_selected_stage(idx: int) -> void:
	GameSettings.trigger_haptic_event("menu")
	var pm := GameProgress.ensure(get_tree())
	if pm == null:
		return
	var w_info := WorldRegistry.get_world(selected_world_id)
	var stages: Array = w_info.get("stages", [])
	if idx < 0 or idx >= stages.size():
		return
	var st_dict: Dictionary = stages[idx]
	var st_key: String = str(st_dict["key"])
	var st_scene: String = str(st_dict["scene"])
	if selected_world_id == "world_1" and not pm.is_stage_unlocked_in_profile(st_key):
		return
	get_tree().change_scene_to_file(pm.start_practice_world_stage(selected_world_id, st_key, st_scene))


func _on_world_tab_pressed(world_id: String) -> void:
	GameSettings.trigger_haptic_event("menu")
	select_world(world_id)


func _on_stage1_btn_pressed() -> void:
	_launch_selected_stage(0)


func _on_stage2_btn_pressed() -> void:
	_launch_selected_stage(1)


func _on_stage3_btn_pressed() -> void:
	_launch_selected_stage(2)


func _on_boss_rematch_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	var pm := GameProgress.ensure(get_tree())
	if pm:
		var use_boss_plus := pm.is_world_boss_defeated(selected_world_id)
		get_tree().change_scene_to_file(pm.start_boss_rematch(selected_world_id, use_boss_plus))


func _on_special_challenge_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	var ch := ExplorationCatalog.get_challenge_for_world(selected_world_id)
	if ch.is_empty():
		return
	var em := ExplorationManager.ensure(get_tree())
	if em:
		em.clear_challenge_return_anchor()
	SpecialChallengeRoom.configure_challenge(str(ch["id"]), "res://Scenes/stage_select.tscn")
	get_tree().change_scene_to_file("res://Scenes/special_challenge.tscn")


func _on_back_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
