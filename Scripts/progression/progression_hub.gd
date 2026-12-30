extends Control

@onready var parallax_bg: ParallaxBackground = $ParallaxBackground
@onready var summary_label: Label = $UI/Margin/RootVBox/HeaderRow/SummaryLabel
@onready var tab_skills_btn: Button = $UI/Margin/RootVBox/TabRow/TabSkillsBtn
@onready var tab_inv_btn: Button = $UI/Margin/RootVBox/TabRow/TabInvBtn
@onready var tab_shop_btn: Button = $UI/Margin/RootVBox/TabRow/TabShopBtn
@onready var tab_status_btn: Button = $UI/Margin/RootVBox/TabRow/TabStatusBtn
@onready var content_scroll: ScrollContainer = $UI/Margin/RootVBox/ContentPanel/ContentScroll
@onready var content_host: VBoxContainer = $UI/Margin/RootVBox/ContentPanel/ContentScroll/ContentHost
@onready var feedback_label: Label = $UI/Margin/RootVBox/BottomRow/FeedbackLabel
@onready var back_btn: Button = $UI/Margin/RootVBox/BottomRow/BackBtn

static var return_scene_path: String = "res://Scenes/MainMenu.tscn"

var current_tab: String = "skills"
var active_skill_cat: String = "mobility"


func _ready() -> void:
	get_tree().paused = false
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.pause_journey_timer()
		pm.clear_toast()
	if ExplorationManager.current != null:
		ExplorationManager.current.clear_toast()
	if PowerupManager.current != null:
		PowerupManager.current.clear_toast()
	ProgressionManager.ensure(get_tree())
	show_tab("skills")
	if tab_skills_btn:
		tab_skills_btn.grab_focus()


func _process(delta: float) -> void:
	if parallax_bg:
		parallax_bg.scroll_offset.x -= 12.0 * delta


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_btn_pressed()


func show_tab(tab_name: String) -> void:
	current_tab = tab_name
	_refresh_header()
	_highlight_tabs()
	_clear_content()
	if content_scroll:
		content_scroll.scroll_vertical = 0
	match current_tab:
		"inventory":
			_build_inventory_tab()
		"shop":
			_build_shop_tab()
		"status":
			_build_status_tab()
		_:
			_build_skills_tab()


func _refresh_header() -> void:
	var prog := ProgressionManager.ensure(get_tree())
	if summary_label and prog:
		summary_label.text = "NV.%d | KYRA NV.%d | SP: %d | GEMAS: %d" % [
			prog.hero_level, prog.kyra_level, prog.skill_points, prog.expedition_gems
		]


func _highlight_tabs() -> void:
	var act := Color("#fbbf24")
	var idle := Color("#cbd5e1")
	if tab_skills_btn:
		tab_skills_btn.add_theme_color_override("font_color", act if current_tab == "skills" else idle)
	if tab_inv_btn:
		tab_inv_btn.add_theme_color_override("font_color", act if current_tab == "inventory" else idle)
	if tab_shop_btn:
		tab_shop_btn.add_theme_color_override("font_color", act if current_tab == "shop" else idle)
	if tab_status_btn:
		tab_status_btn.add_theme_color_override("font_color", act if current_tab == "status" else idle)


func _clear_content() -> void:
	if content_host == null:
		return
	for c: Node in content_host.get_children():
		c.queue_free()


func _set_feedback(msg: String, col: Color) -> void:
	if feedback_label:
		feedback_label.text = msg
		feedback_label.add_theme_color_override("font_color", col)


func _build_skills_tab() -> void:
	var prog := ProgressionManager.ensure(get_tree())
	var cat_row := HBoxContainer.new()
	cat_row.add_theme_constant_override("separation", 6)
	content_host.add_child(cat_row)

	for cat: String in ProgressionCatalog.SKILL_CATEGORIES:
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.text = str(ProgressionCatalog.SKILL_CAT_NAMES[cat])
		b.add_theme_color_override("font_color", Color("#3ddc84") if active_skill_cat == cat else Color("#94a3b8"))
		b.pressed.connect(func() -> void:
			active_skill_cat = cat
			show_tab("skills")
		)
		cat_row.add_child(b)

	for sk: Dictionary in ProgressionCatalog.SKILLS:
		if str(sk["cat"]) != active_skill_cat:
			continue
		var sid: String = str(sk["id"])
		var owned: bool = prog.has_skill(sid)
		var check := prog.can_unlock_skill(sid)

		var card := _make_card(Color("#3ddc84") if owned else (Color("#38bdf8") if bool(check["ok"]) else Color("#334155")))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var title := Label.new()
		title.text = "%s (NV.%d | %d SP)" % [str(sk["name"]), int(sk["req_level"]), int(sk["cost_sp"])]
		title.add_theme_color_override("font_color", Color("#3ddc84") if owned else Color("#fbbf24"))
		info.add_child(title)

		var desc := Label.new()
		desc.text = str(sk["desc"])
		desc.add_theme_color_override("font_color", Color("#cbd5e1"))
		info.add_child(desc)

		var btn := Button.new()
		if owned:
			btn.text = "ATIVA"
			btn.disabled = true
		elif bool(check["ok"]):
			btn.text = "DESBLOQUEAR"
			btn.add_theme_color_override("font_color", Color("#3ddc84"))
			btn.pressed.connect(func() -> void:
				if prog.unlock_skill(sid):
					_set_feedback("HABILIDADE DESBLOQUEADA: %s" % str(sk["name"]), Color("#3ddc84"))
					show_tab("skills")
			)
		else:
			btn.text = str(check["reason"])
			btn.disabled = true
		row.add_child(btn)
		content_host.add_child(card)


func _build_inventory_tab() -> void:
	var prog := ProgressionManager.ensure(get_tree())
	var eq_header := Label.new()
	eq_header.text = "SLOTS EQUIPADOS (6 CATEGORIAS)"
	eq_header.add_theme_color_override("font_color", Color("#7dd3fc"))
	content_host.add_child(eq_header)

	var slot_grid := GridContainer.new()
	slot_grid.columns = 3
	slot_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_grid.add_theme_constant_override("h_separation", 6)
	slot_grid.add_theme_constant_override("v_separation", 4)
	content_host.add_child(slot_grid)

	for slot: String in ProgressionCatalog.SLOT_ORDER:
		var item_id: String = str(prog.equipped_slots.get(slot, ""))
		var eq: Dictionary = ProgressionCatalog.get_equipment(item_id)
		var card := _make_card(ProgressionCatalog.RARITY_COLORS.get(str(eq.get("rarity", "COMMON")), Color("#334155")) if not eq.is_empty() else Color("#334155"))
		var vb := VBoxContainer.new()
		card.add_child(vb)
		var l1 := Label.new()
		l1.text = "%s: %s" % [str(ProgressionCatalog.SLOT_NAMES[slot]), str(eq.get("name", "VAZIO"))]
		l1.add_theme_color_override("font_color", Color("#fbbf24") if not eq.is_empty() else Color("#64748b"))
		vb.add_child(l1)
		if not eq.is_empty():
			var ub := Button.new()
			ub.text = "REMOVER"
			ub.pressed.connect(func() -> void:
				prog.unequip_slot(slot)
				_set_feedback("SLOT %s ESVAZIADO." % str(ProgressionCatalog.SLOT_NAMES[slot]), Color("#7dd3fc"))
				show_tab("inventory")
			)
			vb.add_child(ub)
		slot_grid.add_child(card)

	var bag_lbl := Label.new()
	bag_lbl.text = "EQUIPAMENTOS CONQUISTADOS (%d/%d)" % [prog.owned_equipment.size(), ProgressionCatalog.EQUIPMENT.size()]
	bag_lbl.add_theme_color_override("font_color", Color("#fbbf24"))
	content_host.add_child(bag_lbl)

	if prog.owned_equipment.is_empty():
		var empty_l := Label.new()
		empty_l.text = "CONQUISTE EQUIPAMENTOS EM BAÚS, MUNDOS OU NA ABA LOJA!"
		empty_l.add_theme_color_override("font_color", Color("#94a3b8"))
		content_host.add_child(empty_l)
		return

	for iid: String in prog.owned_equipment:
		var eq: Dictionary = ProgressionCatalog.get_equipment(iid)
		if eq.is_empty():
			continue
		var rar: String = str(eq["rarity"])
		var is_eq: bool = str(prog.equipped_slots.get(str(eq["slot"]), "")) == iid
		var card := _make_card(ProgressionCatalog.RARITY_COLORS.get(rar, Color("#cbd5e1")))
		var row := HBoxContainer.new()
		card.add_child(row)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(vb)
		var t := Label.new()
		t.text = "[%s] %s (%s | NV.%d)" % [str(ProgressionCatalog.RARITY_NAMES[rar]), str(eq["name"]), str(eq["world_origin"]), int(eq["req_level"])]
		t.add_theme_color_override("font_color", ProgressionCatalog.RARITY_COLORS.get(rar, Color.WHITE))
		vb.add_child(t)
		var d := Label.new()
		d.text = str(eq["desc"])
		d.add_theme_color_override("font_color", Color("#cbd5e1"))
		vb.add_child(d)

		var eb := Button.new()
		eb.text = "EQUIPADO" if is_eq else "EQUIPAR"
		eb.disabled = is_eq or prog.hero_level < int(eq["req_level"])
		eb.pressed.connect(func() -> void:
			if prog.equip_item(iid):
				_set_feedback("EQUIPADO: %s" % str(eq["name"]), Color("#3ddc84"))
				show_tab("inventory")
		)
		row.add_child(eb)
		content_host.add_child(card)


func _build_shop_tab() -> void:
	var prog := ProgressionManager.ensure(get_tree())
	var intro := Label.new()
	intro.text = "LOJA DE RECOMPENSAS (GEMAS DE EXPEDIÇÃO: %d | SEM AFETAR MOEDAS DE VIDA)" % prog.expedition_gems
	intro.add_theme_color_override("font_color", Color("#3ddc84"))
	content_host.add_child(intro)

	for eq: Dictionary in ProgressionCatalog.EQUIPMENT:
		var iid: String = str(eq["id"])
		var owned: bool = iid in prog.owned_equipment
		var price: int = int(eq["shop_price"])
		var card := _make_card(ProgressionCatalog.RARITY_COLORS.get(str(eq["rarity"]), Color("#38bdf8")))
		var row := HBoxContainer.new()
		card.add_child(row)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(vb)
		var t := Label.new()
		t.text = "[%s] %s - %s" % [str(ProgressionCatalog.SLOT_NAMES[str(eq["slot"])]), str(eq["name"]), str(eq["world_origin"])]
		t.add_theme_color_override("font_color", ProgressionCatalog.RARITY_COLORS.get(str(eq["rarity"]), Color.WHITE))
		vb.add_child(t)
		var d := Label.new()
		d.text = str(eq["desc"])
		d.add_theme_color_override("font_color", Color("#cbd5e1"))
		vb.add_child(d)

		var btn := Button.new()
		btn.text = "ADQUIRIDO" if owned else ("COMPRAR (%d G)" % price)
		btn.disabled = owned or prog.expedition_gems < price
		btn.pressed.connect(func() -> void:
			var res := prog.buy_equipment(iid)
			_set_feedback(str(res["reason"]), Color("#3ddc84") if bool(res["ok"]) else Color("#fb7185"))
			show_tab("shop")
		)
		row.add_child(btn)
		content_host.add_child(card)

	for off: Dictionary in ProgressionCatalog.SHOP_CONSUMABLES:
		var oid: String = str(off["id"])
		var price: int = int(off["price"])
		var card := _make_card(Color("#38bdf8"))
		var row := HBoxContainer.new()
		card.add_child(row)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(vb)
		var t := Label.new()
		t.text = str(off["name"])
		t.add_theme_color_override("font_color", Color("#fbbf24"))
		vb.add_child(t)
		var d := Label.new()
		d.text = str(off["desc"])
		d.add_theme_color_override("font_color", Color("#cbd5e1"))
		vb.add_child(d)
		var btn := Button.new()
		btn.text = "COMPRAR (%d G)" % price
		btn.pressed.connect(func() -> void:
			var res := prog.buy_shop_offer(oid)
			_set_feedback(str(res["reason"]), Color("#3ddc84") if bool(res["ok"]) else Color("#fb7185"))
			show_tab("shop")
		)
		row.add_child(btn)
		content_host.add_child(card)


func _build_status_tab() -> void:
	var prog := ProgressionManager.ensure(get_tree())
	var card := _make_card(Color("#3ddc84"))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var h_lbl := Label.new()
	h_lbl.text = "PROTAGONISTA: NÍVEL %d/50  |  XP: %d/%d  |  PONTOS SP: %d" % [
		prog.hero_level, prog.hero_xp, ProgressionCatalog.xp_for_next_level(prog.hero_level), prog.skill_points
	]
	h_lbl.add_theme_color_override("font_color", Color("#3ddc84"))
	vb.add_child(h_lbl)

	var k_lbl := Label.new()
	k_lbl.text = "KYRA (RAPOSA ESPIRITUAL): NÍVEL %d/50  |  XP: %d/%d  |  ENERGIA MÁX: %.0f" % [
		prog.kyra_level, prog.kyra_xp, ProgressionCatalog.xp_for_next_level(prog.kyra_level), prog.get_kyra_max_energy()
	]
	k_lbl.add_theme_color_override("font_color", Color("#c084fc"))
	vb.add_child(k_lbl)

	var rule_lbl := Label.new()
	rule_lbl.text = "REGRA DE EVOLUÇÃO: COM KYRA ATIVA, O CRESCIMENTO FÍSICO OCORRE NA KYRA (15 MOEDAS). SEM KYRA, O PROTAGONISTA CRESCE (25/50M)."
	rule_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rule_lbl.add_theme_color_override("font_color", Color("#cbd5e1"))
	vb.add_child(rule_lbl)

	var ctrl_row := HBoxContainer.new()
	ctrl_row.add_theme_constant_override("separation", 8)
	vb.add_child(ctrl_row)

	var kyra_btn := Button.new()
	kyra_btn.name = "ToggleKyraCompanionBtn"
	kyra_btn.text = "KYRA COMPANHEIRA: ATIVA" if prog.kyra_companion_enabled else "KYRA COMPANHEIRA: SOLO (SEM KYRA)"
	kyra_btn.add_theme_color_override("font_color", Color("#c084fc") if prog.kyra_companion_enabled else Color("#fbbf24"))
	kyra_btn.pressed.connect(func() -> void:
		prog.kyra_companion_enabled = not prog.kyra_companion_enabled
		prog.save_progression()
		_set_feedback("MODO KYRA ATUALIZADO PARA PRÓXIMAS FASES.", Color("#3ddc84"))
		show_tab("status")
	)
	ctrl_row.add_child(kyra_btn)

	var diff_btn := Button.new()
	diff_btn.name = "CycleDifficultyBtn"
	diff_btn.text = "DIFICULDADE: %s" % GameSettings.get_difficulty_label()
	diff_btn.add_theme_color_override("font_color", Color("#fbbf24"))
	diff_btn.pressed.connect(func() -> void:
		GameSettings.cycle_difficulty()
		_set_feedback("DIFICULDADE ALTERADA PARA %s." % GameSettings.get_difficulty_label(), Color("#fbbf24"))
		show_tab("status")
	)
	ctrl_row.add_child(diff_btn)

	content_host.add_child(card)


func _make_card(border_col: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.08, 0.16, 0.90)
	st.border_color = border_col
	st.set_border_width_all(1)
	st.content_margin_left = 8.0
	st.content_margin_right = 8.0
	st.content_margin_top = 4.0
	st.content_margin_bottom = 4.0
	p.add_theme_stylebox_override("panel", st)
	return p


func _on_tab_skills_pressed() -> void:
	show_tab("skills")


func _on_tab_inv_pressed() -> void:
	show_tab("inventory")


func _on_tab_shop_pressed() -> void:
	show_tab("shop")


func _on_tab_status_pressed() -> void:
	show_tab("status")


func _on_back_btn_pressed() -> void:
	var dest := return_scene_path if not return_scene_path.is_empty() else "res://Scenes/MainMenu.tscn"
	return_scene_path = "res://Scenes/MainMenu.tscn"
	get_tree().change_scene_to_file(dest)
