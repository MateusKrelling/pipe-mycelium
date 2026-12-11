class_name FarmPlot
extends Node3D
## Canteiro fúngico com crescimento baseado em tiers de água e estágios visuais 0..3.

enum PlotState {
	EMPTY,
	NEEDS_WATER,
	GROWING,
	READY,
}

@export var plot_id: String = "plot_01"
@export var default_fungus_id: String = "fungus_lantern"

@onready var fungus_sprite: Sprite3D = $FungusSprite
@onready var glow_light: OmniLight3D = $BioluminescentLight

var state: PlotState = PlotState.EMPTY
var planted_fungus_id: String = ""
var growth_elapsed: float = 0.0
var growth_duration: float = 45.0
var current_stage: int = 0


func _ready() -> void:
	add_to_group("farm_plots")
	_update_visuals()


func _process(delta: float) -> void:
	if state != PlotState.GROWING:
		return
	var speed_mult: float = GameState.get_tool_efficiency_multiplier()
	growth_elapsed += delta * speed_mult
	var progress: float = clampf(growth_elapsed / maxf(1.0, growth_duration), 0.0, 1.0)
	var new_stage: int = mini(3, int(floor(progress * 3.0)))
	if new_stage != current_stage:
		current_stage = new_stage
		_update_visuals()
	if growth_elapsed >= growth_duration:
		state = PlotState.READY
		current_stage = 3
		_update_visuals()


func needs_water() -> bool:
	return state == PlotState.EMPTY or state == PlotState.NEEDS_WATER


func is_ready_to_harvest() -> bool:
	return state == PlotState.READY


func interact(_actor: Node, is_manual: bool) -> void:
	match state:
		PlotState.EMPTY:
			var target_id: String = String(GameState.idle_rules.get("preferred_fungus", default_fungus_id))
			plant_fungus(target_id, is_manual)
		PlotState.NEEDS_WATER:
			water_plot(is_manual)
		PlotState.READY:
			harvest()
		_:
			pass


func plant_fungus(fungus_id: String, is_manual: bool = false) -> bool:
	var data: Dictionary = DataManager.get_fungus(fungus_id)
	if data.is_empty():
		return false
	planted_fungus_id = fungus_id
	growth_duration = float(data.get("growth_time_sec", 45.0))
	if is_manual:
		# Bônus de 20% na velocidade no modo manual (GDD 3.2)
		growth_duration *= 0.80
	growth_elapsed = 0.0
	current_stage = 0
	state = PlotState.NEEDS_WATER
	EventBus.crop_planted.emit(plot_id, fungus_id)
	_update_visuals()
	# Tenta regar imediatamente se houver água disponível
	water_plot(is_manual)
	return true


func water_plot(is_manual: bool = false) -> bool:
	if state != PlotState.NEEDS_WATER:
		return false
	var data: Dictionary = DataManager.get_fungus(planted_fungus_id)
	var req_tier: int = int(data.get("required_water_tier", 1))
	if not GameState.consume_water(req_tier, 1.0):
		return false
	if is_manual:
		growth_elapsed += growth_duration * 0.08
	state = PlotState.GROWING
	current_stage = 1
	EventBus.crop_watered.emit(plot_id, req_tier)
	_update_visuals()
	return true


func harvest() -> int:
	if state != PlotState.READY:
		return 0
	var data: Dictionary = DataManager.get_fungus(planted_fungus_id)
	var min_y: int = int(data.get("yield_min", 1))
	var max_y: int = int(data.get("yield_max", 2))
	var qty: int = randi_range(min_y, max_y)
	GameState.add_item(planted_fungus_id, qty)
	EventBus.crop_harvested.emit(planted_fungus_id, qty)

	planted_fungus_id = ""
	growth_elapsed = 0.0
	current_stage = 0
	state = PlotState.EMPTY
	_update_visuals()
	return qty


func _update_visuals() -> void:
	if glow_light != null:
		var data: Dictionary = DataManager.get_fungus(planted_fungus_id)
		var is_glow: bool = bool(data.get("bioluminescent", false)) and state in [PlotState.GROWING, PlotState.READY]
		glow_light.visible = is_glow
		glow_light.light_energy = 1.6 if state == PlotState.READY else 0.7

	if fungus_sprite == null:
		return
	if state == PlotState.EMPTY:
		fungus_sprite.visible = false
		return
	fungus_sprite.visible = true
	var tex_path: String = "res://assets/sprites/fungi/%s_stage_%d.png" % [planted_fungus_id, current_stage]
	if ResourceLoader.exists(tex_path):
		fungus_sprite.texture = load(tex_path) as Texture2D
