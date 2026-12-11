class_name WellBucketSystem
extends Node3D
## Ciclo do Balde de Resgate (GDD 3.3): descida com alerta sonoro, embarque e içamento.

enum BucketState {
	IDLE_AT_SURFACE,
	DESCENDING,
	WAITING_BOARDING,
	ASCENDING,
}

@export var boarding_radius: float = 2.6
@export var noise_alert_radius: float = 18.0
@export var start_height: float = 12.0

@onready var bucket_mesh: MeshInstance3D = $BucketMesh

var state: BucketState = BucketState.IDLE_AT_SURFACE
var _timer: float = 0.0
var _descent_duration: float = 8.0
var _boarding_gnome: Node3D = null


func _ready() -> void:
	EventBus.bucket_called.connect(_on_bucket_called)
	if bucket_mesh != null:
		bucket_mesh.position.y = start_height


func _process(delta: float) -> void:
	match state:
		BucketState.DESCENDING:
			_timer += delta
			var t: float = clampf(_timer / maxf(0.5, _descent_duration), 0.0, 1.0)
			if bucket_mesh != null:
				bucket_mesh.position.y = lerpf(start_height, 0.5, t)
			if t >= 1.0:
				state = BucketState.WAITING_BOARDING
				EventBus.bucket_arrived.emit()
		BucketState.WAITING_BOARDING:
			_check_gnome_boarding()
		BucketState.ASCENDING:
			_timer += delta
			var t_up: float = clampf(_timer / 2.2, 0.0, 1.0)
			var y_pos: float = lerpf(0.5, start_height, t_up)
			if bucket_mesh != null:
				bucket_mesh.position.y = y_pos
			if is_instance_valid(_boarding_gnome):
				_boarding_gnome.global_position = Vector3(global_position.x, y_pos, global_position.z)
			if t_up >= 1.0:
				state = BucketState.IDLE_AT_SURFACE
				GameState.commit_expedition_loot()
		_:
			pass


func call_bucket() -> void:
	if state != BucketState.IDLE_AT_SURFACE:
		return
	_descent_duration = GameState.get_bucket_descent_time()
	_timer = 0.0
	state = BucketState.DESCENDING
	EventBus.bucket_noise_alert.emit(global_position, noise_alert_radius)


func _on_bucket_called(_depth: float) -> void:
	call_bucket()


func _check_gnome_boarding() -> void:
	var gnomes: Array[Node] = get_tree().get_nodes_in_group("gnome")
	if gnomes.is_empty():
		return
	var gnome: Node3D = gnomes[0] as Node3D
	if gnome == null:
		return
	var flat_dist: float = Vector2(gnome.global_position.x - global_position.x, gnome.global_position.z - global_position.z).length()
	if flat_dist <= boarding_radius:
		_boarding_gnome = gnome
		if gnome.has_method("set"):
			gnome.set("is_riding_bucket", true)
		_timer = 0.0
		state = BucketState.ASCENDING
