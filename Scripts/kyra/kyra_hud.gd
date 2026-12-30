extends CanvasLayer

const KYRA_ICON_TEX: Texture2D = preload("res://pastas/kyra/kyra_icon.png")
const IGNIS_TEX: Texture2D = preload("res://pastas/mascots/ignis_sheet.png")
const BOREAL_TEX: Texture2D = preload("res://pastas/mascots/boreal_sheet.png")
const ASTRAL_TEX: Texture2D = preload("res://pastas/mascots/astral_sheet.png")

@onready var root_ctrl: Control = $Root
@onready var panel: PanelContainer = $Root/KyraPanel
@onready var icon_rect: TextureRect = $Root/KyraPanel/HBox/Icon
@onready var state_label: Label = $Root/KyraPanel/HBox/InfoVBox/TopRow/StateLabel
@onready var evo_label: Label = $Root/KyraPanel/HBox/InfoVBox/TopRow/EvoLabel
@onready var bar_bg: ColorRect = $Root/KyraPanel/HBox/InfoVBox/EnergyBarBG
@onready var bar_fill: ColorRect = $Root/KyraPanel/HBox/InfoVBox/EnergyBarBG/EnergyBarFill
@onready var energy_label: Label = $Root/KyraPanel/HBox/InfoVBox/BottomRow/EnergyLabel
@onready var skills_label: Label = $Root/KyraPanel/HBox/InfoVBox/BottomRow/SkillsLabel

var _pet: PetController = null
var _bound_mascot_id: String = ""
var _last_state_txt: String = ""
var _last_evo_txt: String = ""
var _last_en_txt: String = ""
var _last_skills_txt: String = ""
var _last_bar_w: float = -1.0


func bind_pet(pet: Node) -> void:
	if pet is PetController:
		_pet = pet as PetController
		_sync_mascot_chrome()
		_refresh()


func _process(_delta: float) -> void:
	if not is_instance_valid(_pet):
		var found := get_tree().get_first_node_in_group("kyra_pet")
		if found is PetController:
			_pet = found as PetController
			_sync_mascot_chrome()
	if is_instance_valid(_pet):
		if _pet.mascot_id != _bound_mascot_id:
			_sync_mascot_chrome()
		_refresh()


func _sync_mascot_chrome() -> void:
	if _pet == null:
		return
	_bound_mascot_id = _pet.mascot_id
	var spec := CustomizationCatalog.get_mascot(_bound_mascot_id)
	var accent: Color = spec.get("accent", Color("#fb923c"))
	if panel:
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.05, 0.04, 0.12, 0.84)
		st.border_color = Color(accent.r, accent.g, accent.b, 0.88)
		st.set_border_width_all(1)
		st.content_margin_left = 4.0
		st.content_margin_right = 5.0
		st.content_margin_top = 3.0
		st.content_margin_bottom = 3.0
		panel.add_theme_stylebox_override("panel", st)
	if icon_rect:
		if _bound_mascot_id == "kyra":
			icon_rect.texture = KYRA_ICON_TEX
		else:
			var sheet := IGNIS_TEX if _bound_mascot_id == "ignis" else (BOREAL_TEX if _bound_mascot_id == "boreal" else ASTRAL_TEX)
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(0, 0, 32, 32)
			icon_rect.texture = atlas


func _refresh() -> void:
	if _pet == null or _pet.energy == null or _pet.evolution == null:
		return
	var spec := CustomizationCatalog.get_mascot(_pet.mascot_id)
	var m_name := str(spec.get("name", "KYRA"))
	var accent: Color = spec.get("accent", Color("#fb923c"))
	var status_txt := _pet.get_status_label()

	if state_label:
		var next_state := "%s: %s" % [m_name, status_txt]
		if next_state != _last_state_txt:
			_last_state_txt = next_state
			state_label.text = next_state
			if _pet.mantle and _pet.mantle.is_active:
				state_label.add_theme_color_override("font_color", Color("#fbbf24"))
			elif _pet.abilities and _pet.abilities.is_baryon_active:
				state_label.add_theme_color_override("font_color", Color("#fb7185"))
			elif _pet.mount_ctrl and _pet.mount_ctrl.is_mounted:
				state_label.add_theme_color_override("font_color", Color("#3ddc84"))
			else:
				state_label.add_theme_color_override("font_color", accent)

	if evo_label:
		var next_evo := ("MONTARIA" if (_pet.mount_ctrl and _pet.mount_ctrl.is_mounted) else "EVO OK [G]") if _pet.evolution.is_evolved() else ("EVO %d/%d" % [_pet.evolution.evolution_coins, PetEvolution.COINS_REQUIRED])
		if next_evo != _last_evo_txt:
			_last_evo_txt = next_evo
			evo_label.text = next_evo
			evo_label.add_theme_color_override("font_color", Color("#3ddc84") if _pet.evolution.is_evolved() else Color("#fde047"))

	var ratio := _pet.energy.get_ratio()
	if bar_fill and bar_bg:
		var full_w := maxf(1.0, bar_bg.size.x)
		if full_w <= 2.0:
			full_w = 138.0
		var next_w := roundf(full_w * ratio)
		if next_w != _last_bar_w:
			_last_bar_w = next_w
			bar_fill.size.x = next_w
		if _pet.mantle and _pet.mantle.is_active:
			bar_fill.color = Color("#fbbf24")
		elif _pet.abilities and _pet.abilities.is_baryon_active:
			bar_fill.color = Color("#ef4444")
		else:
			bar_fill.color = accent

	if energy_label:
		var next_en := "EN %d/%d" % [int(round(_pet.energy.current_energy)), int(_pet.energy.max_energy)]
		if next_en != _last_en_txt:
			_last_en_txt = next_en
			energy_label.text = next_en

	if skills_label:
		var mode_tag := "F:MANTO" if _pet.evolution.is_evolved() else ("F:BARYON" if _pet.mascot_id == "kyra" else "F:FÚRIA")
		var next_sk := "Q:ATK E:SUP R:OND %s" % mode_tag
		if next_sk != _last_skills_txt:
			_last_skills_txt = next_sk
			skills_label.text = next_sk
