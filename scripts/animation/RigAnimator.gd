class_name RigAnimator
extends Node2D
## Animação procedural estilo Spine sobre Skeleton2D/Bone2D (idle, walk, work, attack, hurt, call_bucket, ride_bucket).

@onready var bone_torso: Bone2D = $Skeleton2D/Bone_Torso
@onready var bone_head: Bone2D = $Skeleton2D/Bone_Torso/Bone_Head
@onready var bone_hat: Bone2D = $Skeleton2D/Bone_Torso/Bone_Head/Bone_Hat
@onready var bone_beard: Bone2D = $Skeleton2D/Bone_Torso/Bone_Head/Bone_Beard
@onready var bone_arm_front: Bone2D = $Skeleton2D/Bone_Torso/Bone_Arm_Front
@onready var bone_arm_back: Bone2D = $Skeleton2D/Bone_Torso/Bone_Arm_Back
@onready var bone_leg_left: Bone2D = $Skeleton2D/Bone_Torso/Bone_Leg_Left
@onready var bone_leg_right: Bone2D = $Skeleton2D/Bone_Torso/Bone_Leg_Right

var current_anim: String = "idle"
var _time: float = 0.0
var _hurt_timer: float = 0.0
var _hat_sway: float = 0.0
var _beard_sway: float = 0.0


func play_animation(anim_name: String) -> void:
	if anim_name == "hurt":
		_hurt_timer = 0.18
		_set_flash(1.0)
	current_anim = anim_name


func _process(delta: float) -> void:
	_time += delta
	if _hurt_timer > 0.0:
		_hurt_timer -= delta
		if _hurt_timer <= 0.0:
			_set_flash(0.0)

	var target_hat: float = 0.0
	var target_beard: float = 0.0

	match current_anim:
		"idle":
			var breath: float = sin(_time * 2.8)
			bone_torso.scale = Vector2(1.0 - breath * 0.03, 1.0 + breath * 0.03)
			bone_torso.rotation = 0.0
			bone_arm_front.rotation = -0.25 + breath * 0.06
			bone_arm_back.rotation = 0.12
			bone_leg_left.rotation = 0.0
			bone_leg_right.rotation = 0.0
			target_hat = breath * 0.08
			target_beard = -breath * 0.05
		"walk":
			var stride: float = sin(_time * 11.0)
			bone_torso.scale = Vector2(1.0, 1.0 + absf(stride) * 0.05)
			bone_torso.rotation = stride * 0.06
			bone_leg_left.rotation = stride * 0.55
			bone_leg_right.rotation = -stride * 0.55
			bone_arm_front.rotation = -stride * 0.45
			bone_arm_back.rotation = stride * 0.45
			target_hat = -stride * 0.22
			target_beard = stride * 0.14
		"work":
			var swing: float = sin(_time * 9.0)
			bone_torso.rotation = 0.22 + swing * 0.08
			bone_arm_front.rotation = -0.8 + swing * 0.75
			bone_arm_back.rotation = 0.2
			target_hat = 0.18 + swing * 0.1
		"attack":
			var slash: float = sin(_time * 18.0)
			bone_torso.rotation = 0.15
			bone_arm_front.rotation = -1.4 + slash * 1.2
			target_hat = -0.25
		"call_bucket":
			var wave: float = sin(_time * 8.0)
			bone_torso.rotation = -0.05
			bone_arm_front.rotation = -2.4 + wave * 0.35
			bone_arm_back.rotation = -2.1 - wave * 0.2
			target_hat = -0.15
		"ride_bucket":
			bone_torso.rotation = 0.0
			bone_torso.scale = Vector2.ONE
			bone_arm_front.rotation = -0.4
			bone_arm_back.rotation = 0.4
			bone_leg_left.rotation = 0.0
			bone_leg_right.rotation = 0.0
		_:
			pass

	# Balanço secundário suave para chapéu e barba
	_hat_sway = lerpf(_hat_sway, target_hat, clampf(delta * 10.0, 0.0, 1.0))
	_beard_sway = lerpf(_beard_sway, target_beard, clampf(delta * 12.0, 0.0, 1.0))
	bone_hat.rotation = _hat_sway
	bone_beard.rotation = _beard_sway


func _set_flash(amount: float) -> void:
	if material is ShaderMaterial:
		(material as ShaderMaterial).set_shader_parameter("flash_amount", amount)
