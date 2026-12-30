class_name DestructibleRewardBlock
extends StaticBody2D

const BLOCK_TEX: Texture2D = preload("res://pastas/powerups/reward_block.png")
const SFX_BREAK: AudioStreamWAV = preload("res://pastas/audio/sfx_block_break.wav")

@export var block_id: String = ""
@export var reward_powerup_id: String = "ENERGY_CORE"
@export var reward_coins: int = 5
@export var requires_amplified: bool = false

var is_broken: bool = false
var _sprite: Sprite2D = null
var _hit_area: Area2D = null


func _ready() -> void:
	add_to_group("reward_block")
	collision_layer = 1
	collision_mask = 0

	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(24.0, 24.0)
	col.shape = sh
	add_child(col)

	_sprite = Sprite2D.new()
	_sprite.texture = BLOCK_TEX
	_sprite.scale = Vector2(0.75, 0.75)
	add_child(_sprite)

	_hit_area = Area2D.new()
	_hit_area.name = "BlockHitArea"
	_hit_area.add_to_group("reward_block_area")
	_hit_area.collision_layer = 4
	_hit_area.collision_mask = 10 # player (layer 2) + attack (layer 4)
	var acol := CollisionShape2D.new()
	var ash := RectangleShape2D.new()
	ash.size = Vector2(28.0, 30.0)
	acol.shape = ash
	_hit_area.add_child(acol)
	_hit_area.body_entered.connect(_on_hit_body_entered)
	_hit_area.area_entered.connect(_on_hit_area_entered)
	add_child(_hit_area)


func _on_hit_body_entered(body: Node2D) -> void:
	if is_broken or body == null or not body.is_in_group("player"):
		return
	var p := body as CharacterBody2D
	var pwm := PowerupManager.current
	var is_amp := pwm != null and pwm.hero_form_tier >= PowerupCatalog.HERO_FORM_AMPLIFIED
	var is_dashing := "_dash_timer" in p and float(p._dash_timer) > 0.0
	var is_headbutt := p != null and p.velocity.y < -40.0 and p.global_position.y > global_position.y + 4.0
	if is_dashing or (is_headbutt and (is_amp or not requires_amplified)):
		shatter(p)


func _on_hit_area_entered(area: Area2D) -> void:
	if is_broken or area == null:
		return
	if area.name == "AttackArea2D" or area.is_in_group("kyra_projectile"):
		var player := get_tree().get_first_node_in_group("player")
		shatter(player)


func shatter(actor: Node = null) -> bool:
	if is_broken:
		return false
	var pwm := PowerupManager.ensure(get_tree())
	if requires_amplified and (pwm == null or pwm.hero_form_tier < PowerupCatalog.HERO_FORM_AMPLIFIED):
		return false
	is_broken = true
	if pwm != null:
		pwm.total_blocks_broken += 1

	# Gerar power-up de recompensa na posicao do bloco
	if not reward_powerup_id.is_empty() and get_parent() != null:
		var pu := PowerupPickup.new()
		pu.name = "Drop_%s" % reward_powerup_id
		pu.powerup_id = reward_powerup_id
		pu.position = position + Vector2(0.0, -6.0)
		get_parent().call_deferred("add_child", pu)
	elif reward_coins > 0:
		var pm := GameProgress.current
		if pm != null:
			pm.collect_coin("blk_" + block_id, reward_coins, actor)

	_play_break_sfx()
	CombatVFX.spawn_defeat_burst(self, global_position, Color("#fbbf24"))
	queue_free()
	return true


func _play_break_sfx() -> void:
	if GameSettings.is_audio_muted() or SFX_BREAK == null or not is_inside_tree():
		return
	var host := get_tree().current_scene
	if host == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = SFX_BREAK
	p.bus = "SFX"
	p.volume_db = -5.5
	host.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
