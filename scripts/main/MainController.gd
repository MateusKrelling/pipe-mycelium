class_name MainController
extends Node
## Orquestra a transição sem telas de carregamento entre Bosque (ForestSurface) e O Poço (WellDungeon).

@export var forest_scene_path: String = "res://scenes/main/ForestSurface.tscn"
@export var well_scene_path: String = "res://scenes/main/WellDungeon.tscn"

@onready var world_container: Node3D = $WorldContainer

var _active_world: Node = null


func _ready() -> void:
	EventBus.area_changed.connect(_on_area_changed)
	EventBus.gnome_extracted.connect(_on_return_to_surface)
	EventBus.gnome_fainted.connect(_on_fainted_return)
	_load_world(forest_scene_path)


func enter_well(depth_meters: float = 5.0) -> void:
	GameState.current_depth = maxf(1.0, depth_meters)
	GameState.set_area("well")


func return_to_forest() -> void:
	GameState.set_area("forest")


func _on_area_changed(area_name: String) -> void:
	if area_name == "well":
		_load_world(well_scene_path)
	else:
		_load_world(forest_scene_path)


func _on_return_to_surface(_loot: Dictionary) -> void:
	return_to_forest()


func _on_fainted_return() -> void:
	return_to_forest()


func _load_world(scene_path: String) -> void:
	if _active_world != null and is_instance_valid(_active_world):
		_active_world.queue_free()
		_active_world = null
	if not ResourceLoader.exists(scene_path):
		push_warning("MainController: cena ainda não existe em %s" % scene_path)
		return
	var packed: PackedScene = load(scene_path) as PackedScene
	if packed != null:
		_active_world = packed.instantiate()
		world_container.add_child(_active_world)
