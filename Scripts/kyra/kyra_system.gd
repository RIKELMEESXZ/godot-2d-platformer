class_name KyraSystem
extends RefCounted

const KYRA_PET_SCENE: PackedScene = preload("res://Scenes/kyra_pet.tscn")
const KYRA_HUD_SCENE: PackedScene = preload("res://Scenes/kyra_hud.tscn")
const SPIRIT_NODE_SCENE: PackedScene = preload("res://Scenes/spirit_energy_node.tscn")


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
	if not GameSettings.is_kyra_enabled():
		return null
	if ProgressionManager.current != null and not ProgressionManager.current.kyra_companion_enabled:
		return null
	var existing := stage.get_node_or_null("KyraPet")
	if existing != null:
		return existing

	var biome := infer_biome_from_scene(stage)
	var pet := KYRA_PET_SCENE.instantiate()
	pet.name = "KyraPet"
	pet.current_biome = biome
	stage.call_deferred("add_child", pet)
	pet.call_deferred("bind_player", player, biome)

	if stage.get_node_or_null("KyraHUD") == null:
		var khud := KYRA_HUD_SCENE.instantiate()
		khud.name = "KyraHUD"
		stage.call_deferred("add_child", khud)
		khud.call_deferred("bind_pet", pet)

	# Distribuir 3 fontes de energia natural tematicas do bioma ao longo da fase (fora de arenas de chefe)
	var path := stage.scene_file_path
	if not path.contains("boss_arena"):
		var offsets: Array[Vector2] = [
			Vector2(110.0, -18.0),
			Vector2(420.0, -28.0),
			Vector2(880.0, -22.0),
		]
		for i: int in range(offsets.size()):
			var sn := SPIRIT_NODE_SCENE.instantiate()
			sn.name = "SpiritEnergyNode_%d" % (i + 1)
			sn.position = player.position + offsets[i]
			sn.biome = biome
			sn.node_id = "%s_en_%d" % [path.get_file().get_basename(), i + 1]
			stage.call_deferred("add_child", sn)
	return pet
