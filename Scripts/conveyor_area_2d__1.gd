extends Area2D
class_name ConveyorArea2D_

@export var horizontal_speed: float = -20
@export var speed_multiplier: float = 2.0
@export var resistance_multiplier: float = 2.0

var objects_dict: Dictionary = {}

func _ready() -> void:
	set_physics_process(false)
	body_entered.connect(_object_entered)
	body_exited.connect(_object_exited)

func _physics_process(delta: float) -> void:
	for object in objects_dict:
		if not is_instance_valid(object):
			_clean_invalid_objects()
			return
			
		if "conveyor_velocity" in object:
			_apply_conveyor_effect(object)

func _apply_conveyor_effect(object: Node2D) -> void:
	var object_velocity_x = 0.0
	

	if "velocity" in object:
		object_velocity_x = object.velocity.x
	elif "linear_velocity" in object:
		object_velocity_x = object.linear_velocity.x
	
	var is_moving_with_conveyor = sign(object_velocity_x) == sign(horizontal_speed) or object_velocity_x == 0
	var is_moving_against_conveyor = sign(object_velocity_x) != sign(horizontal_speed) and object_velocity_x != 0
	
	var effective_speed = horizontal_speed
	
	if is_moving_with_conveyor:
		effective_speed *= speed_multiplier
	elif is_moving_against_conveyor:
		effective_speed *= resistance_multiplier
	
	if object is CharacterBody2D and object.is_on_floor():
		object.conveyor_velocity = effective_speed
	else:
		object.conveyor_velocity = lerp(object.conveyor_velocity, 0.0, 0.1)

func _object_entered(object: Node2D) -> void:
	if "conveyor_velocity" in object:
		objects_dict[object] = Vector2.ZERO
		set_physics_process(true)

func _object_exited(object: Node2D) -> void:
	if object in objects_dict:
		if "conveyor_velocity" in object:
			var tween = create_tween()
			tween.tween_property(object, "conveyor_velocity", 0.0, 0.2)
		
		objects_dict.erase(object)
		
	if objects_dict.is_empty():
		set_physics_process(false)

func _clean_invalid_objects() -> void:
	var invalid_objects = []
	
	for object in objects_dict:
		if not is_instance_valid(object):
			invalid_objects.append(object)
	
	for invalid_object in invalid_objects:
		objects_dict.erase(invalid_object)
	
	if objects_dict.is_empty():
		set_physics_process(false)
