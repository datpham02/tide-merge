class_name AdServiceDebugStub
extends AdService
## The debug ad service (m4-design.md 6.8): debug builds only, never in a
## release build (`AdService.create`). It needs no SDK and no network. On
## desktop it is the debug service; on an Android debug build with the AdMob
## plugin it is "Simulated" in the developer switch of Settings (SOU-265). The
## developer section of Settings sets its mode:
## - *Available*: `show_rewarded` opens the full-screen "Test ad" panel with a
##   COUNTDOWN_S countdown and a Close button; the reward is granted at the end
##   of the countdown, and the panel closes. Close before the end: no reward.
## - *Unavailable* (the default, so a plain debug run draws no Watch button).
## - *Closed early*: the panel opens and closes by itself before the end.
## - *Error*: an ad is "loaded", but showing it fails at once.

enum Mode { AVAILABLE, UNAVAILABLE, CLOSED_EARLY, ERROR }

const MODE_IDS: Array[String] = ["available", "unavailable", "closed_early", "error"]
const MODE_LABELS: Array[String] = ["Available", "Unavailable", "Closed early", "Error"]
const PANEL_SCENE: String = "res://scenes/ui/ads/test_ad_panel.tscn"
## The test ad's countdown (6.8: 3 s).
const COUNTDOWN_S: float = 3.0
## *Closed early* closes the panel after this long, before the countdown ends.
const CLOSED_EARLY_AFTER_S: float = 1.0
const FAIL_ERROR: String = "error"

var mode: Mode = Mode.UNAVAILABLE
## Seconds of the countdown (tests shorten it).
var countdown_s: float = COUNTDOWN_S
var closed_early_after_s: float = CLOSED_EARLY_AFTER_S
## Stands for UMP saying a "Privacy options" entry is required (tests).
var privacy_required: bool = false
## Times `show_privacy_options` / `show_rewarded` / `start` were called (tests).
var privacy_shows: int = 0
var show_calls: int = 0
var starts: int = 0

var _panel: TestAdPanel = null
var _showing: String = ""


func kind() -> String:
	return AdService.KIND_DEBUG_STUB


func start() -> void:
	starts += 1


## Sets the mode; every placement's availability may change with it.
func set_mode(new_mode: Mode) -> void:
	if new_mode == mode:
		return
	mode = new_mode
	for placement: String in AdService.PLACEMENTS:
		availability_changed.emit(placement)


## The mode by its id (`MODE_IDS`); an unknown id changes nothing.
func set_mode_id(id: String) -> void:
	var index: int = MODE_IDS.find(id)
	if index >= 0:
		set_mode(index as Mode)


func mode_id() -> String:
	return MODE_IDS[mode]


func describe() -> String:
	return "Simulated: %s" % MODE_LABELS[mode]


func is_ad_available(_placement: String = "") -> bool:
	return mode != Mode.UNAVAILABLE and _showing.is_empty()


func is_showing() -> bool:
	return not _showing.is_empty()


func show_rewarded(placement: String) -> void:
	show_calls += 1
	if not _showing.is_empty():
		ad_failed.emit(placement, "busy")
		return
	if mode == Mode.UNAVAILABLE:
		ad_failed.emit.call_deferred(placement, AdService.FAIL_UNAVAILABLE)
		return
	if mode == Mode.ERROR:
		ad_failed.emit.call_deferred(placement, FAIL_ERROR)
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var scene: PackedScene = load(PANEL_SCENE) as PackedScene
	if tree == null or tree.root == null or scene == null:
		ad_failed.emit.call_deferred(placement, FAIL_ERROR)
		return
	_showing = placement
	_panel = scene.instantiate() as TestAdPanel
	var early: float = closed_early_after_s if mode == Mode.CLOSED_EARLY else -1.0
	_panel.setup(placement, countdown_s, early)
	_panel.finished.connect(_on_panel_finished)
	tree.root.add_child(_panel)
	ad_opened.emit(placement)


## The test ad on screen, or null (tests press its Close).
func panel() -> TestAdPanel:
	return _panel if _panel != null and is_instance_valid(_panel) else null


func privacy_options_required() -> bool:
	return privacy_required


func show_privacy_options() -> void:
	privacy_shows += 1


func _on_panel_finished(rewarded: bool) -> void:
	var placement: String = _showing
	_showing = ""
	if _panel != null and is_instance_valid(_panel):
		_panel.queue_free()
	_panel = null
	if rewarded:
		reward_earned.emit(placement)
	ad_closed.emit(placement, rewarded)
