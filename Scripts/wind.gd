extends Sprite2D

@onready var animation_player = $AnimationPlayer

func _ready() -> void:
	animation_player.play("idle") 
	if animation_player.has_animation("idle"):
		var anim = animation_player.get_animation("idle")
		anim.loop_mode = Animation.LOOP_LINEAR
