class_name IdleRulesPanelController
extends PanelContainer
## Painel de regras customizáveis da IA Idle (limiares de HP e fungo preferido).

@onready var potion_slider: HSlider = $Margin/VBox/PotionSlider
@onready var potion_label: Label = $Margin/VBox/PotionLabel
@onready var bucket_slider: HSlider = $Margin/VBox/BucketSlider
@onready var bucket_label: Label = $Margin/VBox/BucketLabel
@onready var auto_craft_check: CheckButton = $Margin/VBox/AutoCraftCheck
@onready var close_button: Button = $Margin/VBox/Header/CloseButton


func _ready() -> void:
	close_button.pressed.connect(func() -> void: visible = false)
	potion_slider.value = float(GameState.idle_rules.get("auto_potion_hp_threshold", 0.40)) * 100.0
	bucket_slider.value = float(GameState.idle_rules.get("auto_bucket_hp_threshold", 0.25)) * 100.0
	auto_craft_check.button_pressed = bool(GameState.idle_rules.get("auto_craft_enabled", true))

	potion_slider.value_changed.connect(_on_potion_changed)
	bucket_slider.value_changed.connect(_on_bucket_changed)
	auto_craft_check.toggled.connect(_on_auto_craft_toggled)
	_update_labels()


func _on_potion_changed(val: float) -> void:
	GameState.idle_rules["auto_potion_hp_threshold"] = val / 100.0
	_update_labels()


func _on_bucket_changed(val: float) -> void:
	GameState.idle_rules["auto_bucket_hp_threshold"] = val / 100.0
	_update_labels()


func _on_auto_craft_toggled(pressed: bool) -> void:
	GameState.idle_rules["auto_craft_enabled"] = pressed


func _update_labels() -> void:
	potion_label.text = "Usar Poção Automática se HP < %d%%" % int(potion_slider.value)
	bucket_label.text = "Chamar Balde Automático se HP < %d%%" % int(bucket_slider.value)
