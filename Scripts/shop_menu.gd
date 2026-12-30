extends Control

const CLASSIC_2D_HERO_TEX: Texture2D = preload("res://pastas/player/android/android_player.png")
const KYRA_ICON_TEX: Texture2D = preload("res://pastas/kyra/kyra_icon.png")
const KYRA_PET_TEX: Texture2D = preload("res://pastas/kyra/kyra_pet_3d.png")
const IGNIS_TEX: Texture2D = preload("res://pastas/mascots/ignis_sheet.png")
const BOREAL_TEX: Texture2D = preload("res://pastas/mascots/boreal_sheet.png")
const ASTRAL_TEX: Texture2D = preload("res://pastas/mascots/astral_sheet.png")

@onready var parallax_bg: ParallaxBackground = $ParallaxBackground
@onready var wallet_label: Label = $UI/Margin/Layout/Header/WalletBadge/WalletLabel
@onready var tab_skins_btn: Button = $UI/Margin/Layout/TabsRow/SkinsTabBtn
@onready var tab_mascots_btn: Button = $UI/Margin/Layout/TabsRow/MascotsTabBtn
@onready var back_btn: Button = $UI/Margin/Layout/Header/BackBtn
@onready var items_grid: GridContainer = $UI/Margin/Layout/Body/CatalogPanel/CatalogScroll/ItemsGrid
@onready var preview_sprite: Sprite2D = $UI/Margin/Layout/Body/PreviewPanel/PreviewContent/StageBox/PreviewHolder/PreviewSprite
@onready var preview_name: Label = $UI/Margin/Layout/Body/PreviewPanel/PreviewContent/ItemName
@onready var preview_sub: Label = $UI/Margin/Layout/Body/PreviewPanel/PreviewContent/ItemSub
@onready var preview_desc: Label = $UI/Margin/Layout/Body/PreviewPanel/PreviewContent/ItemDesc
@onready var preview_status: Label = $UI/Margin/Layout/Body/PreviewPanel/PreviewContent/ItemStatus
@onready var action_btn: Button = $UI/Margin/Layout/Body/PreviewPanel/PreviewContent/ActionBtn
@onready var feedback_label: Label = $UI/Margin/Layout/Body/PreviewPanel/PreviewContent/FeedbackLabel

var active_tab: String = "skins" # somente 2 abas: "skins" e "mascots"
var focused_item_id: String = "classic_green"
var _anim_time: float = 0.0
var _item_buttons: Dictionary = {}


func _ready() -> void:
	get_tree().paused = false
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.pause_journey_timer()
		if not pm.wallet_changed.is_connected(_on_wallet_changed):
			pm.wallet_changed.connect(_on_wallet_changed)
		focused_item_id = pm.selected_skin_id
	_refresh_wallet()
	_select_tab("skins", false)
	if tab_skins_btn:
		tab_skins_btn.grab_focus()


func _exit_tree() -> void:
	var pm := GameProgress.current
	if pm and pm.wallet_changed.is_connected(_on_wallet_changed):
		pm.wallet_changed.disconnect(_on_wallet_changed)


func _process(delta: float) -> void:
	_anim_time += delta
	if parallax_bg:
		parallax_bg.scroll_offset.x -= 10.0 * delta
	if preview_sprite and preview_sprite.texture != null:
		if active_tab == "skins" or focused_item_id == "none":
			preview_sprite.frame = int(_anim_time * 3.0) % 4
		else:
			preview_sprite.frame = int(_anim_time * 5.0) % 4


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_btn_pressed()


func _on_wallet_changed(_w: int) -> void:
	_refresh_wallet()


func _refresh_wallet() -> void:
	var pm := GameProgress.ensure(get_tree())
	var balance := pm.coin_wallet if pm else 0
	if wallet_label:
		wallet_label.text = "CARTEIRA: %d MOEDAS" % balance


func _select_tab(tab_name: String, play_haptic: bool = true) -> void:
	if tab_name != "skins" and tab_name != "mascots":
		tab_name = "skins"
	active_tab = tab_name
	if play_haptic:
		GameSettings.trigger_haptic_event("menu")
	var pm := GameProgress.ensure(get_tree())
	if active_tab == "skins":
		focused_item_id = pm.selected_skin_id if pm else "classic_green"
	else:
		focused_item_id = pm.selected_mascot_id if pm else "none"
	_update_tab_styles()
	_rebuild_catalog()
	_refresh_preview()
	_set_feedback("", Color("#94a3b8"))


func _update_tab_styles() -> void:
	if tab_skins_btn:
		tab_skins_btn.add_theme_color_override("font_color", Color("#3ddc84") if active_tab == "skins" else Color("#94a3b8"))
	if tab_mascots_btn:
		tab_mascots_btn.add_theme_color_override("font_color", Color("#fb923c") if active_tab == "mascots" else Color("#94a3b8"))


func _rebuild_catalog() -> void:
	if items_grid == null:
		return
	for ch in items_grid.get_children():
		ch.queue_free()
	_item_buttons.clear()

	var pm := GameProgress.ensure(get_tree())
	if active_tab == "skins":
		items_grid.columns = 2
		for s: Dictionary in CustomizationCatalog.SKINS:
			var sid := str(s["id"])
			var owned := pm != null and pm.is_skin_owned(sid)
			var equipped := pm != null and pm.selected_skin_id == sid
			var price := int(s["price"])
			var status_txt := "SELECIONADO" if equipped else ("POSSUÍDO" if owned else ("%d MOEDAS" % price if price > 0 else "GRÁTIS"))
			var card := _make_item_button(sid, str(s["name"]), status_txt, s["accent"], equipped, true)
			items_grid.add_child(card)
			_item_buttons[sid] = card
	else:
		items_grid.columns = 2
		var none_eq := pm == null or pm.selected_mascot_id == "none"
		var none_card := _make_item_button("none", "NENHUM", "SELECIONADO" if none_eq else "JOGAR SOLO", Color("#94a3b8"), none_eq, false)
		items_grid.add_child(none_card)
		_item_buttons["none"] = none_card

		for m: Dictionary in CustomizationCatalog.MASCOTS:
			var mid := str(m["id"])
			var owned := pm != null and pm.is_mascot_owned(mid)
			var equipped := pm != null and pm.selected_mascot_id == mid
			var price := int(m["price"])
			var status_txt := "SELECIONADO" if equipped else ("POSSUÍDO" if owned else ("%d MOEDAS" % price if price > 0 else "GRÁTIS"))
			var card := _make_item_button(mid, str(m["name"]), status_txt, m["accent"], equipped, false)
			items_grid.add_child(card)
			_item_buttons[mid] = card


func _make_item_button(item_id: String, title: String, status_txt: String, accent: Color, is_selected: bool, is_skin: bool) -> Button:
	var btn := Button.new()
	btn.name = "Card_" + item_id
	btn.custom_minimum_size = Vector2(168, 46)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.clip_text = true

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.13, 0.22, 0.94) if is_selected else Color(0.03, 0.06, 0.13, 0.90)
	st.border_color = Color("#3ddc84") if is_selected else (accent if item_id == focused_item_id else Color("#3b527a"))
	st.set_border_width_all(2 if (is_selected or item_id == focused_item_id) else 1)
	st.content_margin_left = 6.0
	st.content_margin_right = 6.0
	st.content_margin_top = 4.0
	st.content_margin_bottom = 4.0
	btn.add_theme_stylebox_override("normal", st)

	var st_h := st.duplicate() as StyleBoxFlat
	st_h.bg_color = Color(0.09, 0.18, 0.30, 0.96)
	st_h.border_color = Color("#fef08a")
	btn.add_theme_stylebox_override("hover", st_h)
	btn.add_theme_stylebox_override("focus", st_h)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left = 6.0
	hbox.offset_right = -6.0
	hbox.offset_top = 3.0
	hbox.offset_bottom = -3.0
	hbox.add_theme_constant_override("separation", 6)
	btn.add_child(hbox)

	var icon_rect := TextureRect.new()
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.custom_minimum_size = Vector2(28, 28)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if is_skin:
		var atlas := AtlasTexture.new()
		atlas.atlas = CLASSIC_2D_HERO_TEX
		atlas.region = Rect2(0, 0, 16, 16)
		icon_rect.texture = atlas
		CustomizationCatalog.apply_skin_to_canvas_item(icon_rect, item_id)
	elif item_id == "none":
		var atlas := AtlasTexture.new()
		atlas.atlas = CLASSIC_2D_HERO_TEX
		atlas.region = Rect2(0, 0, 16, 16)
		icon_rect.texture = atlas
		icon_rect.modulate = Color(0.65, 0.72, 0.82, 0.9)
	elif item_id == "kyra":
		icon_rect.texture = KYRA_ICON_TEX
	else:
		var sheet := IGNIS_TEX if item_id == "ignis" else (BOREAL_TEX if item_id == "boreal" else ASTRAL_TEX)
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(0, 0, 32, 32)
		icon_rect.texture = atlas
	hbox.add_child(icon_rect)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vbox.add_theme_constant_override("separation", 2)
	hbox.add_child(vbox)

	var name_lbl := Label.new()
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.text = title
	name_lbl.clip_text = true
	name_lbl.add_theme_color_override("font_color", accent)
	vbox.add_child(name_lbl)

	var st_lbl := Label.new()
	st_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st_lbl.text = status_txt
	st_lbl.clip_text = true
	st_lbl.add_theme_color_override("font_color", Color("#3ddc84") if is_selected else Color("#fef08a"))
	vbox.add_child(st_lbl)

	btn.pressed.connect(func() -> void:
		GameSettings.trigger_haptic_event("menu")
		focused_item_id = item_id
		_refresh_preview()
		_rebuild_catalog()
	)
	return btn


func _refresh_preview() -> void:
	var pm := GameProgress.ensure(get_tree())
	if preview_sprite == null:
		return

	if active_tab == "skins":
		var s := CustomizationCatalog.get_skin(focused_item_id)
		var sid := str(s["id"])
		preview_sprite.texture = CLASSIC_2D_HERO_TEX
		preview_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		preview_sprite.hframes = 4
		preview_sprite.vframes = 5
		preview_sprite.frame = 0
		preview_sprite.scale = Vector2(3.5, 3.5)
		preview_sprite.self_modulate = Color.WHITE
		CustomizationCatalog.apply_skin_to_canvas_item(preview_sprite, sid)

		preview_name.text = str(s["name"])
		preview_name.add_theme_color_override("font_color", s["accent"])
		preview_sub.text = "SKIN 2D COSMÉTICA"
		preview_desc.text = str(s["desc"])

		var owned := pm != null and pm.is_skin_owned(sid)
		var equipped := pm != null and pm.selected_skin_id == sid
		var price := int(s["price"])
		if equipped:
			preview_status.text = "STATUS: EQUIPADA"
			preview_status.add_theme_color_override("font_color", Color("#3ddc84"))
			action_btn.text = "SELECIONADO"
			action_btn.disabled = true
		elif owned:
			preview_status.text = "STATUS: POSSUÍDA"
			preview_status.add_theme_color_override("font_color", Color("#7dd3fc"))
			action_btn.text = "EQUIPAR"
			action_btn.disabled = false
		else:
			var can_buy := pm != null and pm.can_afford(price)
			preview_status.text = "PREÇO: %d MOEDAS" % price
			preview_status.add_theme_color_override("font_color", Color("#fbbf24") if can_buy else Color("#fb7185"))
			action_btn.text = "COMPRAR (%d)" % price
			action_btn.disabled = not can_buy
	else:
		preview_sprite.material = null
		if focused_item_id == "none" or focused_item_id.is_empty():
			preview_sprite.texture = CLASSIC_2D_HERO_TEX
			preview_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			preview_sprite.hframes = 4
			preview_sprite.vframes = 5
			preview_sprite.frame = 0
			preview_sprite.scale = Vector2(3.2, 3.2)
			preview_sprite.self_modulate = Color(0.85, 0.92, 1.0, 1.0)
			if pm:
				CustomizationCatalog.apply_skin_to_canvas_item(preview_sprite, pm.selected_skin_id)

			preview_name.text = "NENHUM MASCOTE"
			preview_name.add_theme_color_override("font_color", Color("#94a3b8"))
			preview_sub.text = "MODO CLÁSSICO SOLO"
			preview_desc.text = "JOGUE SOZINHO SEM COMPANHEIRO. 15 MOEDAS AMPLIAM O PRÓPRIO PROTAGONISTA."
			var equipped := pm == null or pm.selected_mascot_id == "none"
			preview_status.text = "STATUS: ATIVO (PADRÃO)" if equipped else "STATUS: DISPONÍVEL"
			preview_status.add_theme_color_override("font_color", Color("#3ddc84") if equipped else Color("#7dd3fc"))
			action_btn.text = "SELECIONADO" if equipped else "EQUIPAR"
			action_btn.disabled = equipped
		else:
			var m := CustomizationCatalog.get_mascot(focused_item_id)
			var mid := str(m.get("id", "kyra"))
			if mid == "kyra":
				preview_sprite.texture = KYRA_PET_TEX
				preview_sprite.hframes = 4
				preview_sprite.vframes = 1
				preview_sprite.scale = Vector2(1.0, 1.0)
			else:
				preview_sprite.texture = IGNIS_TEX if mid == "ignis" else (BOREAL_TEX if mid == "boreal" else ASTRAL_TEX)
				preview_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				preview_sprite.hframes = 4
				preview_sprite.vframes = 2
				preview_sprite.scale = Vector2(2.0, 2.0)
			preview_sprite.frame = 0
			preview_sprite.self_modulate = Color.WHITE

			preview_name.text = str(m["name"])
			preview_name.add_theme_color_override("font_color", m["accent"])
			preview_sub.text = str(m["subtitle"])
			preview_desc.text = str(m["desc"])

			var owned := pm != null and pm.is_mascot_owned(mid)
			var equipped := pm != null and pm.selected_mascot_id == mid
			var price := int(m["price"])
			if equipped:
				preview_status.text = "STATUS: EQUIPADO"
				preview_status.add_theme_color_override("font_color", Color("#3ddc84"))
				action_btn.text = "SELECIONADO"
				action_btn.disabled = true
			elif owned:
				preview_status.text = "STATUS: POSSUÍDO"
				preview_status.add_theme_color_override("font_color", Color("#7dd3fc"))
				action_btn.text = "EQUIPAR"
				action_btn.disabled = false
			else:
				var can_buy := pm != null and pm.can_afford(price)
				preview_status.text = "PREÇO: %d MOEDAS" % price
				preview_status.add_theme_color_override("font_color", Color("#fbbf24") if can_buy else Color("#fb7185"))
				action_btn.text = "COMPRAR (%d)" % price
				action_btn.disabled = not can_buy


func _set_feedback(msg: String, col: Color) -> void:
	if feedback_label:
		feedback_label.text = msg
		feedback_label.add_theme_color_override("font_color", col)


func _on_skins_tab_btn_pressed() -> void:
	_select_tab("skins", true)


func _on_mascots_tab_btn_pressed() -> void:
	_select_tab("mascots", true)


func _on_action_btn_pressed() -> void:
	var pm := GameProgress.ensure(get_tree())
	if pm == null:
		return
	GameSettings.trigger_haptic_event("menu")

	if active_tab == "skins":
		if pm.is_skin_owned(focused_item_id):
			if pm.equip_skin(focused_item_id):
				CombatVFX.play_crystal_sfx(self)
				_set_feedback("SKIN EQUIPADA!", Color("#3ddc84"))
		else:
			var res := pm.buy_skin(focused_item_id, true)
			if bool(res.get("ok", false)):
				CombatVFX.play_extra_life_sfx(self)
				_set_feedback("SKIN COMPRADA E EQUIPADA!", Color("#fbbf24"))
			else:
				_set_feedback("SALDO INSUFICIENTE NA CARTEIRA!", Color("#fb7185"))
	else:
		if focused_item_id == "none" or focused_item_id.is_empty():
			pm.equip_mascot("none")
			CombatVFX.play_crystal_sfx(self)
			_set_feedback("MODO SOLO ATIVADO!", Color("#7dd3fc"))
		elif pm.is_mascot_owned(focused_item_id):
			if pm.equip_mascot(focused_item_id):
				CombatVFX.play_crystal_sfx(self)
				_set_feedback("MASCOTE EQUIPADO!", Color("#3ddc84"))
		else:
			var res := pm.buy_mascot(focused_item_id, true)
			if bool(res.get("ok", false)):
				CombatVFX.play_extra_life_sfx(self)
				_set_feedback("MASCOTE COMPRADO E EQUIPADO!", Color("#fbbf24"))
			else:
				_set_feedback("SALDO INSUFICIENTE NA CARTEIRA!", Color("#fb7185"))

	_refresh_wallet()
	_rebuild_catalog()
	_refresh_preview()


func _on_back_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
