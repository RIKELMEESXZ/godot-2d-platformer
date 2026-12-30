class_name KyraSystem
extends RefCounted

const KYRA_PET_SCENE: PackedScene = preload("res://Scenes/kyra_pet.tscn")
const KYRA_HUD_SCENE: PackedScene = preload("res://Scenes/kyra_hud.tscn")


static func infer_biome_from_scene(scene: Node) -> String:
	if scene == null:
		return "cavern"
	var p := scene.scene_file_path
	if p.contains("world2"):
		return "lunar"
	if p.contains("world3"):
		return "core"
	if p.contains("world4"):
		return "aquatic"
	if p.ends_with("procedural_stage.tscn") and "active_biome" in scene:
		return str(scene.active_biome)
	return "cavern"


static func attach_to_stage(stage: Node, player: CharacterBody2D) -> Node:
	if stage == null or not is_instance_valid(player):
		return null
	var tree := stage.get_tree()
	var pm := GameProgress.ensure(tree) if tree != null else GameProgress.current
	# Regra obrigatoria Etapa 25: mascotes sao 100% opcionais; padrao = NENHUM (nao instancia pet nem HUD!)
	if pm == null or not pm.has_active_mascot():
		return null
	var mascot_id := pm.get_active_mascot_id()
	if not CustomizationCatalog.has_mascot(mascot_id):
		return null

	var existing := stage.get_node_or_null("KyraPet")
	if existing != null:
		return existing

	var biome := infer_biome_from_scene(stage)
	var pet := KYRA_PET_SCENE.instantiate()
	pet.name = "KyraPet"
	pet.current_biome = biome
	pet.mascot_id = mascot_id
	stage.call_deferred("add_child", pet)
	pet.call_deferred("bind_player", player, biome)

	if stage.get_node_or_null("KyraHUD") == null:
		var khud := KYRA_HUD_SCENE.instantiate()
		khud.name = "KyraHUD"
		stage.call_deferred("add_child", khud)
		khud.call_deferred("bind_pet", pet)

	# ZERO pedestais/fontes de energia artificiais nas fases: energia flui naturalmente + moedas + cristais!
	return pet
