extends CharacterBody2D

@onready var frame_anim: AnimationPlayer = $Sprite2D/frame_anim
@onready var AttackParent: Node2D = $Attack
@onready var AttackSprite:Sprite2D = $Attack/Sprite2D
@onready var AttackArea2D: Area2D = $Attack/Sprite2D/AttackArea2D

const MAX_SPEED: float = 150.0
const ACCELERATION: float = 18.5
const FRICTION: float = 22.5
const JUMP_HEIGHT: float = -250.0
const GRAVITY: float = 870.0
const jump_pad_height: float = -500.0

var look_dir: Vector2 = Vector2.RIGHT

var TotalAttackDuration: float = 0.26 
var Attack_duration_timer: float = 0.0 
var attack_distance: float = 10.0
var conveyor_velocity: float = 0.0
var wind_velocity: Vector2 = Vector2.ZERO
var is_player_var: bool = true
var hit_enemies: Array = []

func _ready() -> void:
	add_to_group("player")
	AttackSprite.modulate.a = 0.0
	AttackArea2D.get_node("CollisionShape2D").disabled = true
	
	AttackArea2D.area_entered.connect(_on_attack_area_entered)
	AttackArea2D.body_entered.connect(_on_attack_body_entered)

func _physics_process(delta: float) -> void:
	var x_input: float = Input.get_axis("ui_left", "ui_right")
	var velocity_weight_x: float = 1.0 - exp( -(ACCELERATION if x_input else FRICTION) * delta)
	velocity.x = lerp(velocity.x, x_input * MAX_SPEED, velocity_weight_x)
	
	if x_input:
		look_dir.x = x_input
	var y_input: float = Input.get_axis("ui_up", "ui_down")
	look_dir.y = y_input
	
	if is_on_floor() and (Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_up")):
		velocity.y = JUMP_HEIGHT
		
	velocity.y += GRAVITY * delta if wind_velocity.y == 0.0 else 0.0
	velocity.x += conveyor_velocity
	velocity += wind_velocity * 60.0 * delta
	
	move_and_slide()
	_animation(x_input)
	_attack_logic(delta)
	
func _attack_logic(delta:float) -> void:
	if Attack_duration_timer == 0.0:
		if Input.is_action_just_pressed("attack"):
			if look_dir.y != 0 and (look_dir.y < 0 or !is_on_floor()):
				AttackParent.rotation_degrees = 90 if look_dir.y > 0 else -90
			else:
				AttackParent.rotation_degrees = 0 if look_dir.x > 0 else 180
				
			hit_enemies.clear()
			AttackArea2D.get_node("CollisionShape2D").disabled = false
			Attack_duration_timer = TotalAttackDuration
			AttackSprite.position.x = 0.0
			
			var attack_pos_tween: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			attack_pos_tween.tween_property(AttackSprite, "position:x", attack_distance, TotalAttackDuration)
			var attack_modulate_tween: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			attack_modulate_tween.tween_property(AttackSprite, "modulate:a", 1.0, TotalAttackDuration*0.1)
			attack_modulate_tween.chain().tween_property(AttackSprite, "modulate:a", 0.0, TotalAttackDuration*0.9)
		
	else:
		Attack_duration_timer = max(0.0, Attack_duration_timer - delta)
		if Attack_duration_timer == 0.0:
			AttackArea2D.get_node("CollisionShape2D").disabled = true
	
func _animation(x_input: float) -> void:
	$Sprite2D.flip_h = false if look_dir.x > 0 else true
	
	if is_on_floor():
		frame_anim.play("walk" if x_input else "idle")
	else:
		frame_anim.play("fall" if velocity.y > 0 else "jump")

func _on_attack_area_entered(area: Area2D) -> void:
	if area.is_in_group("enemy_hurtbox"):
		var enemy = area.get_parent()
		if enemy and enemy not in hit_enemies and enemy.has_method("take_damage"):
			hit_enemies.append(enemy)
			enemy.take_damage(1)

func _on_attack_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy"):
		if body not in hit_enemies and body.has_method("take_damage"):
			hit_enemies.append(body)
			body.take_damage(1)
