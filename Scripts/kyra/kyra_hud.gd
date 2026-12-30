extends CanvasLayer

@onready var root_ctrl: Control = $Root
@onready var panel: PanelContainer = $Root/KyraPanel
@onready var state_label: Label = $Root/KyraPanel/HBox/InfoVBox/TopRow/StateLabel
@onready var evo_label: Label = $Root/KyraPanel/HBox/InfoVBox/TopRow/EvoLabel
@onready var bar_bg: ColorRect = $Root/KyraPanel/HBox/InfoVBox/EnergyBarBG
@onready var bar_fill: ColorRect = $Root/KyraPanel/HBox/InfoVBox/EnergyBarBG/EnergyBarFill
@onready var energy_label: Label = $Root/KyraPanel/HBox/InfoVBox/BottomRow/EnergyLabel
@onready var skills_label: Label = $Root/KyraPanel/HBox/InfoVBox/BottomRow/SkillsLabel

var _pet: PetController = null


func bind_pet(pet: Node) -> void:
	if pet is PetController:
		_pet = pet as PetController
		_refresh()


func _process(_delta: float) -> void:
	if not is_instance_valid(_pet):
		var found := get_tree().get_first_node_in_group("kyra_pet")
		if found is PetController:
			_pet = found as PetController
	if is_instance_valid(_pet):
		_refresh()


func _refresh() -> void:
	if _pet == null or _pet.energy == null or _pet.evolution == null:
		return

	var status_txt := _pet.get_status_label()
	if state_label:
		state_label.text = "KYRA: %s" % status_txt
		if _pet.mantle and _pet.mantle.is_active:
			state_label.add_theme_color_override("font_color", Color("#fbbf24"))
		elif _pet.abilities and _pet.abilities.is_baryon_active:
			state_label.add_theme_color_override("font_color", Color("#fb7185"))
		elif _pet.mount_ctrl and _pet.mount_ctrl.is_mounted:
			state_label.add_theme_color_override("font_color", Color("#3ddc84"))
		else:
			state_label.add_theme_color_override("font_color", Color("#fb923c"))

	if evo_label:
		if _pet.evolution.is_evolved():
			evo_label.text = "MONTARIA" if (_pet.mount_ctrl and _pet.mount_ctrl.is_mounted) else "EVO OK [G]"
			evo_label.add_theme_color_override("font_color", Color("#3ddc84"))
		else:
			evo_label.text = "EVO %d/%d" % [_pet.evolution.evolution_coins, PetEvolution.COINS_REQUIRED]
			evo_label.add_theme_color_override("font_color", Color("#fde047"))

	var ratio := _pet.energy.get_ratio()
	if bar_fill and bar_bg:
		var full_w := maxf(1.0, bar_bg.size.x)
		if full_w <= 2.0:
			full_w = 138.0
		bar_fill.size.x = full_w * ratio
		if _pet.mantle and _pet.mantle.is_active:
			bar_fill.color = Color("#fbbf24")
		elif _pet.abilities and _pet.abilities.is_baryon_active:
			bar_fill.color = Color("#ef4444")
		else:
			bar_fill.color = NaturalEnergy.get_biome_color(_pet.current_biome)

	if energy_label:
		energy_label.text = "EN %d/%d" % [int(round(_pet.energy.current_energy)), int(_pet.energy.max_energy)]

	if skills_label:
		var mode_tag := "F:MANTO" if _pet.evolution.is_evolved() else "F:BARYON"
		skills_label.text = "Q:BIJ E:SUP R:OND %s" % mode_tag
