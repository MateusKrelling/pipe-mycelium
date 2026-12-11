class_name AquiferPool
extends Node3D
## Reservatório subterrâneo no Poço que fornece água conforme o tier da profundidade atual.

@export var water_per_pump: float = 3.0
@export var pump_cooldown: float = 1.2

var _cd_timer: float = 0.0


func _ready() -> void:
	add_to_group("aquifer_pools")


func _process(delta: float) -> void:
	_cd_timer = maxf(0.0, _cd_timer - delta)


func interact(_actor: Node, is_manual: bool) -> void:
	if _cd_timer > 0.0:
		return
	_cd_timer = pump_cooldown * (0.8 if is_manual else 1.0)
	var tier: int = GameState.get_aquifer_tier_for_depth(GameState.current_depth)
	GameState.add_expedition_water(tier, water_per_pump)
