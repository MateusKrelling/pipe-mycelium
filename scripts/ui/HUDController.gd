class_name HUDController
extends CanvasLayer
## HUD principal: recursos, HP, alternância Idle/Manual, transição Bosque/Poço, balde e progresso offline.

@onready var gold_label: Label = $TopBar/HBox/GoldLabel
@onready var water_label: Label = $TopBar/HBox/WaterLabel
@onready var hp_bar: ProgressBar = $TopBar/HBox/HPBar
@onready var mode_button: Button = $TopBar/HBox/ModeButton
@onready var area_button: Button = $BottomBar/HBox/AreaButton
@onready var bucket_button: Button = $BottomBar/HBox/BucketButton
@onready var craft_button: Button = $BottomBar/HBox/CraftButton
@onready var rules_button: Button = $BottomBar/HBox/RulesButton
@onready var save_button: Button = $BottomBar/HBox/SaveButton
@onready var status_banner: Label = $StatusBanner
@onready var crafting_menu: Control = $CraftingMenu
@onready var idle_rules_panel: Control = $IdleRulesPanel


func _ready() -> void:
	mode_button.pressed.connect(func() -> void: GameState.toggle_manual_mode())
	area_button.pressed.connect(_on_area_button_pressed)
	bucket_button.pressed.connect(_on_bucket_button_pressed)
	craft_button.pressed.connect(func() -> void: crafting_menu.visible = not crafting_menu.visible)
	rules_button.pressed.connect(func() -> void: idle_rules_panel.visible = not idle_rules_panel.visible)
	save_button.pressed.connect(_on_save_pressed)

	EventBus.gold_changed.connect(func(_g: int) -> void: _refresh())
	EventBus.inventory_changed.connect(_refresh)
	EventBus.gnome_hp_changed.connect(func(_c: float, _m: float) -> void: _refresh())
	EventBus.mode_changed.connect(func(_m: bool) -> void: _refresh())
	EventBus.area_changed.connect(func(_a: String) -> void: _refresh())
	EventBus.bucket_called.connect(_on_bucket_called)
	EventBus.bucket_arrived.connect(_on_bucket_arrived)
	EventBus.offline_progress_applied.connect(_on_offline_progress)

	crafting_menu.visible = false
	idle_rules_panel.visible = false
	status_banner.visible = false
	_refresh()


func _refresh() -> void:
	gold_label.text = "Ouro: %d" % GameState.gold
	water_label.text = "Água T1: %.0f | T2: %.0f | T3: %.0f" % [
		float(GameState.water_stocks.get(1, 0.0)),
		float(GameState.water_stocks.get(2, 0.0)),
		float(GameState.water_stocks.get(3, 0.0)),
	]
	hp_bar.max_value = GameState.gnome_max_hp
	hp_bar.value = GameState.gnome_hp
	mode_button.text = "Modo: MANUAL (Tab)" if GameState.is_manual_mode else "Modo: IDLE (Tab)"
	area_button.text = "Descer ao Poço (%.0fm)" % GameState.current_depth if GameState.current_area == "forest" else "Voltar ao Bosque"
	bucket_button.visible = GameState.current_area == "well"


func _on_area_button_pressed() -> void:
	if GameState.current_area == "forest":
		GameState.set_area("well")
	else:
		GameState.set_area("forest")


func _on_bucket_button_pressed() -> void:
	if GameState.current_area == "well":
		EventBus.bucket_called.emit(GameState.current_depth)


func _on_save_pressed() -> void:
	if SaveManager.save_game():
		_show_banner("Progresso salvo em user://savegame.json")


func _on_bucket_called(_depth: float) -> void:
	_show_banner("Balde acionado! Tempo de descida: %.1fs — Cuidado com o ruído!" % GameState.get_bucket_descent_time())


func _on_bucket_arrived() -> void:
	_show_banner("O Balde chegou! Entre na área iluminada para extração.")


func _on_offline_progress(summary: Dictionary) -> void:
	var cycles: int = int(summary.get("cycles", 0))
	var harvested: int = int(summary.get("harvested", 0))
	if cycles > 0:
		_show_banner("Progresso Offline: %d ciclos concluídos (+%d fungos)" % [cycles, harvested])


func _show_banner(text: String) -> void:
	status_banner.text = text
	status_banner.visible = true
	var timer: SceneTreeTimer = get_tree().create_timer(4.5)
	timer.timeout.connect(func() -> void: status_banner.visible = false)
