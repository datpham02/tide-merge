class_name Hud
extends CanvasLayer
## Placeholder HUD for SOU-110 (section 10 lists the real screens, built by
## `ui-designer` later against the `GameEvents` signals). Shows score, best,
## the Next preview, a pause button, and minimal Pause and Game Over
## overlays. Also the desktop keyboard stand-ins.
## This layer keeps processing while the tree is paused so its buttons and
## keys work in Pause.
##
## No tilt buttons (Board 2026-12-06): Tilt is phone motion only. The two
## buttons the scene still holds are removed when the layer is ready, and the
## A/D keys and the tilt-mode key are gone.

## Pause screen "Export log" (section 10, developer section).
signal export_log_requested

const ACTION_PAUSE: String = "pause"
const ACTION_RESTART: String = "restart"
const ACTION_RECALIBRATE: String = "recalibrate"
## The tilt buttons the scene file still holds; removed in `_ready`.
const TILT_BUTTON_NODES: Array[String] = ["%TiltLeftButton", "%TiltRightButton"]
const ACTION_DEBUG_PHYSICS: String = "debug_physics_toggle"
const ACTION_EXPORT_LOG: String = "export_log"
const VARIANT_ACTIONS: Dictionary = {
	"variant_none": SettingsStore.VARIANT_NONE,
	"variant_tilt": SettingsStore.VARIANT_TILT,
	"variant_tide": SettingsStore.VARIANT_TIDE,
	"variant_both": SettingsStore.VARIANT_BOTH,
}
## Keeps the preview inside the HUD band (`hud_band_height`, 120 px at the
## base scale) between the "Next" label and the pause button.
const PREVIEW_MAX_RADIUS: float = 44.0
const KEYS_HELP: String = "Mouse: click = drop at the cursor x · Keys: Esc/P pause · R restart · 1-4 variant · C recalibrate · F3 physics debug · L export log"

@onready var score_label: Label = %ScoreLabel
@onready var best_label: Label = %BestLabel
@onready var next_preview: Node2D = %NextPreview
@onready var info_label: Label = %InfoLabel
@onready var pause_button: Button = %PauseButton
@onready var pause_overlay: Control = %PauseOverlay
@onready var resume_button: Button = %ResumeButton
@onready var restart_button: Button = %RestartButton
@onready var recalibrate_button: Button = %RecalibrateButton
@onready var export_log_button: Button = %ExportLogButton
@onready var game_over_overlay: Control = %GameOverOverlay
@onready var final_score_label: Label = %FinalScoreLabel
@onready var best_score_label: Label = %BestScoreLabel
@onready var new_best_label: Label = %NewBestLabel
@onready var largest_label: Label = %LargestLabel
@onready var play_again_button: Button = %PlayAgainButton

var _balance: Balance
var _textures: CreatureTextures
var _layout: PoolLayout
var _settings: SettingsStore
var _paused: bool = false
var _preview: PieceVisual


func setup(balance: Balance, textures: CreatureTextures, layout: PoolLayout, settings: SettingsStore) -> void:
	_balance = balance
	_textures = textures
	_layout = layout
	_settings = settings


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameEvents.score_changed.connect(_on_score_changed)
	GameEvents.next_changed.connect(_on_next_changed)
	GameEvents.game_over.connect(_on_game_over)
	GameEvents.game_started.connect(_on_game_started)
	GameEvents.pause_state_changed.connect(_on_pause_state_changed)
	pause_button.pressed.connect(GameEvents.request_pause)
	resume_button.pressed.connect(GameEvents.request_resume)
	restart_button.pressed.connect(GameEvents.request_restart)
	play_again_button.pressed.connect(GameEvents.request_restart)
	recalibrate_button.pressed.connect(GameEvents.request_recalibrate)
	export_log_button.pressed.connect(func() -> void: export_log_requested.emit())
	pause_overlay.visible = false
	game_over_overlay.visible = false
	_remove_tilt_buttons()


## The scene's two tilt buttons go away for good (Board 2026-12-06).
func _remove_tilt_buttons() -> void:
	for path: String in TILT_BUTTON_NODES:
		var button: Node = get_node_or_null(path)
		if button != null:
			button.get_parent().remove_child(button)
			button.queue_free()


## True while a tilt button is in this layer (never, since the Board's
## decision of 2026-12-06; for tests).
func has_tilt_buttons() -> bool:
	for path: String in TILT_BUTTON_NODES:
		if get_node_or_null(path) != null:
			return true
	return false


func show_recalibrate(shown: bool) -> void:
	recalibrate_button.visible = shown


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(ACTION_PAUSE):
		if _paused:
			GameEvents.request_resume()
		else:
			GameEvents.request_pause()
	elif event.is_action_pressed(ACTION_RESTART):
		GameEvents.request_restart()
	elif event.is_action_pressed(ACTION_RECALIBRATE):
		GameEvents.request_recalibrate()
	elif event.is_action_pressed(ACTION_DEBUG_PHYSICS):
		_settings.set_debug_physics(not _settings.debug_physics)
		_settings.save()
	elif event.is_action_pressed(ACTION_EXPORT_LOG):
		export_log_requested.emit()
	else:
		for action: String in VARIANT_ACTIONS.keys():
			if event.is_action_pressed(action):
				_settings.set_variant(str(VARIANT_ACTIONS[action]))
				_settings.save()
				return


func _on_score_changed(score: int, best: int) -> void:
	score_label.text = "Score %d" % score
	best_label.text = "Best %d" % best


func _on_next_changed(size: int) -> void:
	if _preview != null:
		next_preview.remove_child(_preview)
		_preview.queue_free()
		_preview = null
	if size < 1 or _balance == null:
		return
	_preview = PieceVisual.new()
	var radius_px: float = minf(_layout.px(_balance.radius_units(size)), PREVIEW_MAX_RADIUS)
	_preview.setup(size, _balance, _textures, radius_px)
	next_preview.add_child(_preview)


## The size drawn in the Next preview (0 when empty); for tests.
func preview_size() -> int:
	return _preview.size if _preview != null else 0


func _on_game_started(variant: String, tilt_control: String) -> void:
	game_over_overlay.visible = false
	pause_overlay.visible = false
	_paused = false
	var tilt_text: String = tilt_control if variant == SettingsStore.VARIANT_TILT or variant == SettingsStore.VARIANT_BOTH else "off"
	info_label.text = "Variant: %s · Tilt: %s\n%s" % [variant, tilt_text, KEYS_HELP]


func _on_pause_state_changed(paused: bool) -> void:
	_paused = paused
	pause_overlay.visible = paused


func _on_game_over(score: int, best: int, largest_size: int, is_new_best: bool) -> void:
	final_score_label.text = "Score %d" % score
	best_score_label.text = "Best %d" % best
	new_best_label.visible = is_new_best
	var largest: String = _balance.creature_name(largest_size) if largest_size > 0 else "nothing"
	largest_label.text = "Largest: %s" % largest
	game_over_overlay.visible = true
