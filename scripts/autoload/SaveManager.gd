extends Node
## Serializa o estado em user://savegame.json e calcula a progressão offline via timestamp UNIX.

const SAVE_PATH: String = "user://savegame.json"
const MAX_OFFLINE_SECONDS: float = 86400.0 # Cap de 24h
const AUTOSAVE_INTERVAL_SEC: float = 30.0

var _autosave_timer: float = 0.0
var last_offline_summary: Dictionary = {}


func _ready() -> void:
	load_game()


func _process(delta: float) -> void:
	_autosave_timer += delta
	if _autosave_timer >= AUTOSAVE_INTERVAL_SEC:
		_autosave_timer = 0.0
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func save_game() -> bool:
	var payload: Dictionary = {
		"version": 1,
		"saved_at_unix": Time.get_unix_time_from_system(),
		"game_state": GameState.serialize(),
	}
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: falha ao abrir %s para escrita." % SAVE_PATH)
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var raw_text: String = FileAccess.get_file_as_string(SAVE_PATH)
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		push_warning("SaveManager: arquivo de save corrompido.")
		return false
	var data: Dictionary = parsed as Dictionary
	var state_data: Dictionary = data.get("game_state", {})
	GameState.deserialize(state_data)

	var saved_unix: float = float(data.get("saved_at_unix", Time.get_unix_time_from_system()))
	var now_unix: float = Time.get_unix_time_from_system()
	var elapsed_sec: float = clampf(now_unix - saved_unix, 0.0, MAX_OFFLINE_SECONDS)
	if elapsed_sec >= 15.0:
		last_offline_summary = _apply_offline_progress(elapsed_sec)
		EventBus.offline_progress_applied.emit(last_offline_summary)
	return true


func _apply_offline_progress(elapsed_sec: float) -> Dictionary:
	## Simulação Offline (GDD 3.2): calcula ciclos concluídos respeitando estoques de água pré-existentes.
	var preferred_id: String = String(GameState.idle_rules.get("preferred_fungus", "fungus_lantern"))
	var fungus_data: Dictionary = DataManager.get_fungus(preferred_id)
	if fungus_data.is_empty():
		preferred_id = "fungus_lantern"
		fungus_data = DataManager.get_fungus(preferred_id)

	var water_tier: int = int(fungus_data.get("required_water_tier", 1))
	var growth_time: float = maxf(5.0, float(fungus_data.get("growth_time_sec", 45.0)) / GameState.get_tool_efficiency_multiplier())
	var possible_cycles: int = int(floor(elapsed_sec / growth_time))
	var available_water: int = int(floor(float(GameState.water_stocks.get(water_tier, 0.0))))
	var completed_cycles: int = mini(possible_cycles, available_water)

	var harvested_total: int = 0
	if completed_cycles > 0:
		GameState.consume_water(water_tier, float(completed_cycles))
		var avg_yield: int = int(round((float(fungus_data.get("yield_min", 1)) + float(fungus_data.get("yield_max", 2))) * 0.5))
		harvested_total = completed_cycles * maxi(1, avg_yield)
		GameState.add_item(preferred_id, harvested_total)

	return {
		"elapsed_sec": elapsed_sec,
		"fungus_id": preferred_id,
		"cycles": completed_cycles,
		"harvested": harvested_total,
		"water_tier_used": water_tier,
	}
