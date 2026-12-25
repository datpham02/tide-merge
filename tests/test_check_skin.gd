extends TestCase
## The skin check tool (tools/check_skin.gd, task M6-09; m6-design.md 4.8, AC-22): the shipped skins pass, and
## every check it runs (S1 to S7, S9, S13, S15, S17 to S19) has a passing and a failing case. The failing cases
## are Classic's own art changed in one way each, so the change is the only reason the check fails. Scenes made
## by a test live in their own `user://` folder.

const CheckSkin: GDScript = preload("res://tools/check_skin.gd")
const NAVY: Color = Color("#2B2D42")
## The test creature: a plain body with room for marks away from the eyes and the outline.
const SP: String = "crab"

## SOU-260, Board decision 2026-12-24 ("Giữ ảnh nền"): the painted scenes that break a shared S13 limit have a row
## of skin_painted_water_exceptions with their own measured limits; every shipped check passes again.
const PAINTED_EXCEPTION_SCENES: Array[String] = ["standard", "t1_shallows", "t2_sandbar", "t3_tide_pools",
	"t4_open_water", "t5_kelp_reef", "t7_storm_shelf", "pt_twilight_reef", "pt_emerald_cove"]

var SCENE_DIR: String = "user://test_check_skin_%d/" % OS.get_process_id()
var _shared: Variant = null
## The shipped-skins report of `_shared`, made by its run_all() (SOU-253: one run for the file).
var _shipped_results: Array[Dictionary] = []

## SOU-253: the two long jobs of this file run on threads from the start of the suite (the runner calls
## start_background() before the first file), beside the other files' tests. The checker only reads files and
## images, never the scene tree. `_shipped_job` is CheckSkin.Checker.run_all() in this process; `_standalone_job`
## is the standalone tool as a child process. Tests wait for them where they need the result.
static var _shipped_job: Thread = null
static var _standalone_job: Thread = null


static func start_background() -> void:
	if _shipped_job == null:
		_shipped_job = Thread.new()
		_shipped_job.start(_run_shipped)
	if _standalone_job == null:
		_standalone_job = Thread.new()
		_standalone_job.start(_run_standalone_tool)


## Without the runner's call (a file run on its own) the jobs start with the file.
func _init() -> void:
	start_background()


## A new checker's run_all() on the shipped skins: [checker, results, seconds].
static func _run_shipped() -> Array:
	var started: int = Time.get_ticks_msec()
	var checker: Variant = CheckSkin.Checker.new()
	var results: Array[Dictionary] = checker.run_all()
	return [checker, results, (Time.get_ticks_msec() - started) / 1000.0]


## Runs `godot --headless --script res://tools/check_skin.gd` and returns [exit code, output].
static func _run_standalone_tool() -> Array:
	var output: Array = []
	var args: PackedStringArray = ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tools/check_skin.gd"]
	var code: int = OS.execute(OS.get_executable_path(), args, output, true)
	return [code, "\n".join(output)]


## One calibrated checker for the whole file (calibration renders the 9 redo scenes). It is the checker that
## ran run_all() on the shipped skins (run_all() calibrates first), so the shipped skins are checked once.
## Waits for the job if it is still running.
func _checker() -> Variant:
	if _shared == null:
		var waited: int = Time.get_ticks_msec()
		var done: Array = _shipped_job.wait_to_finish()
		_shipped_job = null
		_shared = done[0]
		_shipped_results.assign(done[1])
		print("check_skin took %.1f s on its thread (%.1f s waited for)" % [done[2], (Time.get_ticks_msec() - waited) / 1000.0])
	return _shared


func _classic_image(sp: String = SP) -> Image:
	return (_checker().classic["bases"][sp] as Image).duplicate() as Image


func _classic_base(sp: String = SP) -> Color:
	return _checker().classic["colours"][_checker().species.find(sp)]


func _status(one: Dictionary, check: String) -> bool:
	return (one[check] as Dictionary)["ok"]


## Points (x, y) on the plain body of `sp`: opaque, at least `margin` px from any outline and from the eyes.
func _body_points(sp: String, margin: float, step: int) -> Array[Vector2i]:
	var a: Dictionary = _checker().classic["analysis"][sp]
	var data: PackedByteArray = a["data"]
	var navy_dist: PackedFloat32Array = a["navy_dist"]
	var eye: Image = _checker().classic["eyes"][sp]
	var eye_box: Rect2i = eye.get_used_rect().grow(int(margin))
	var points: Array[Vector2i] = []
	for y: int in range(0, 512, step):
		for x: int in range(0, 512, step):
			var i: int = y * 512 + x
			if data[i * 4 + 3] == 255 and navy_dist[i] > margin and not eye_box.has_point(Vector2i(x, y)):
				points.append(Vector2i(x, y))
	return points


## Paints a disc of `colour` on the opaque, non-outline pixels of `img` (a pattern inside the body).
func _paint_disc(img: Image, centre: Vector2i, radius: float, colour: Color) -> void:
	var r: int = ceili(radius)
	for y: int in range(centre.y - r, centre.y + r + 1):
		for x: int in range(centre.x - r, centre.x + r + 1):
			if x < 0 or y < 0 or x >= 512 or y >= 512:
				continue
			if Vector2(x - centre.x, y - centre.y).length() > radius:
				continue
			var p: Color = img.get_pixel(x, y)
			if p.a8 == 255 and not CheckSkin.Checker.is_outline(p):
				img.set_pixel(x, y, Color(colour, 1.0))


## A set's creature as the exporter makes it: Classic's drawing recoloured to `base`, no overlay. Returns
## [image, base] for check_creature.
func _recoloured(sp: String, base: Color) -> Array:
	return [(_checker().expected_for(sp, base) as Image).duplicate() as Image, base]


func _check(sp: String, pair: Array) -> Dictionary:
	return _checker().check_creature(sp, pair[0], pair[1])


func _lighter(c: Color, amount: float) -> Color:
	return c.lerp(Color.WHITE, amount)


# ------------------------------------------------------------------------------------------- shipped skins

## SOU-275: the first test of the file (tests run in file order, and every later one reads
## the checker this one made). The checker's thread may need the main thread to finish (a
## texture read back from the renderer), so blocking the main thread in
## `Thread.wait_to_finish()` while the thread still works stopped the run for good when
## only a few files ran before this one. Process frames are awaited until the thread is
## done; `_checker()` then joins a finished thread.
func test_shipped_skins_pass() -> bool:
	while _shared == null and _shipped_job != null and _shipped_job.is_alive():
		await tree().process_frame
	var checker: Variant = _checker()
	var results: Array[Dictionary] = _shipped_results
	assert_true(not results.is_empty(), "run_all() reported on the shipped skins")
	print(CheckSkin.Checker.format_report(results, checker.calibration_lines()))
	var failed: Array[String] = []
	for r: Dictionary in results:
		if r["status"] == "FAIL":
			failed.append("%s/%s" % [r["subject"], r["check"]])
			push_error("  %s %s: %s" % [r["subject"], r["check"], r["detail"]])
	assert_eq(failed, [] as Array[String], "no check fails on the shipped skins")
	var seen: Dictionary = {}
	for r: Dictionary in results:
		seen["%s/%s" % [r["subject"], r["check"]]] = r["status"]
	for set_id: String in ["cs_classic", "cs_candy_shore", "cs_neon_reef"]:
		for check: String in ["S1", "S2", "S3", "S4", "S5", "S6", "S7", "S9"]:
			# SOU-258: S4 and S6 are not applied to an AI set (its own drawing, not a recolour of Classic).
			var expected: String = "SKIP" if set_id != "cs_classic" and (check == "S4" or check == "S6") else "PASS"
			assert_eq(seen.get("%s/%s" % [set_id, check], "missing"), expected, "%s %s" % [set_id, check])
	for scene: String in ["pt_classic (standard scene)", "pt_twilight_reef", "pt_emerald_cove"]:
		for check: String in ["S13", "S15"]:
			assert_eq(seen.get("%s/%s" % [scene, check], "missing"), "PASS", "%s %s" % [scene, check])
	for tier: int in range(1, 9):
		var row: Dictionary = PoolBackground.scene_data(tier)
		assert_eq(seen.get("tier %d (%s)/S13" % [tier, row["id"]], "missing"), "PASS", "tier %d S13" % tier)
	assert_eq(seen.get("fx_classic/S17", ""), "PASS", "Classic effect S17")
	# SOU-222: the four effects' art and motion profiles are in the build and pass the new S17 limits.
	for fx_id: String in ["fx_sparkle_burst", "fx_confetti_pop", "fx_pearl_shimmer", "fx_tide_ribbons"]:
		for check: String in ["S17", "S18", "S19"]:
			assert_eq(seen.get("%s/%s" % [fx_id, check], "missing"), "PASS", "%s %s" % [fx_id, check])
	return true


## The skin check tool run on its own (`godot --headless --script
## res://tools/check_skin.gd`) has no autoloads; pool_background.gd and
## effects.gd, which it loads, must still compile there (no bare `GameEvents`).
## Runs it as a child process and reads its report. Moved here from
## test_skin_pool_fx.gd (SOU-253): the process starts with the suite
## (start_background) and runs beside the other tests instead of after them.
func test_the_standalone_skin_check_tool_still_compiles_and_passes() -> bool:
	if _standalone_job == null:
		start_background()
	while _standalone_job.is_alive():
		await tree().process_frame
	var finished: Array = _standalone_job.wait_to_finish()
	_standalone_job = null
	var code: int = finished[0]
	var text: String = finished[1]
	assert_true(not text.contains("Compile Error"), "no compile error in the standalone tool")
	assert_true(not text.contains("Identifier not found"), "no missing identifier (an autoload) in the standalone tool")
	var summary: RegExMatch = RegEx.create_from_string("check_skin: (\\d+) PASS, (\\d+) FAIL, (\\d+) SKIP").search(text)
	assert_not_null(summary, "the tool prints its report")
	if summary != null:
		assert_true(int(summary.get_string(1)) >= 50, "at least 50 checks pass (got %s)" % summary.get_string(1))
		assert_eq(int(summary.get_string(2)), 0, "no check fails")
	assert_eq(code, 0, "the tool exits 0")
	# Board decision 2026-12-24: the tool prints every painted-scene exception it uses.
	for scene: String in PAINTED_EXCEPTION_SCENES:
		assert_true(text.contains(scene + " ("), "the report lists the exception of %s" % scene)
	assert_true(text.contains("painted-scene exception"), "each S13 row that uses one says so")
	if summary == null:
		print(text.right(4000))
	return true


func test_the_report_names_every_check_and_the_calibration() -> bool:
	var results: Array[Dictionary] = [
		{"check": "S1", "subject": "cs_x", "status": "PASS", "detail": "a"},
		{"check": "S2", "subject": "cs_x", "status": "FAIL", "detail": "b"},
		{"check": "S17", "subject": "fx_y", "status": "SKIP", "detail": "c"},
	]
	var text: String = CheckSkin.Checker.format_report(results, PackedStringArray(["Calibration line"]))
	assert_true(text.contains("== cs_x") and text.contains("== fx_y"), "one block per skin")
	assert_true(text.contains("S2   FAIL  b"), "one line per check with its status and detail")
	assert_true(text.contains("Calibration line"), "the calibration is printed first")
	assert_true(text.contains("1 PASS, 1 FAIL, 1 SKIP"), "the totals line")
	assert_eq(CheckSkin.Checker.count_status(results, "FAIL"), 1, "FAIL count")
	return true


func test_classic_reads_its_declared_base_colours() -> bool:
	var classic: Dictionary = _checker().declared_bases("cs_classic")
	assert_eq(classic.size(), 11, "a base colour for each of the 11")
	# SOU-246: Classic's base is the body colour of the AI Classic PNG (was the SVG's crab_body_grad stop #F0533A).
	var crab: Color = classic["crab"]
	var crab_png: Image = _checker().classic["bases"]["crab"]
	assert_eq(CheckSkin.Checker.hex(crab), CheckSkin.Checker.hex(CheckSkin.Checker.CreatureArt.dominant_body_colour(crab_png)),
		"crab: the body colour measured on its base PNG")
	assert_true(minf(crab.h, 1.0 - crab.h) * 360.0 <= 25.0 and crab.s >= 0.4, "the crab's body is red (%s)" % CheckSkin.Checker.hex(crab))
	# SOU-258: an AI set's base colour is measured the same way on its own shipped PNG.
	var candy: Dictionary = _checker().declared_bases("cs_candy_shore")
	assert_eq(candy.size(), 11, "the set's base colour (measured on its own PNG) for each of the 11")
	var candy_crab: Image = Image.load_from_file(ProjectSettings.globalize_path("res://assets/skins/cs_candy_shore/crab_base.png"))
	assert_eq(CheckSkin.Checker.hex(candy["crab"]), CheckSkin.Checker.hex(CheckSkin.Checker.CreatureArt.dominant_body_colour(candy_crab)),
		"the Candy Shore crab: the body colour of its own PNG")
	return true


# ------------------------------------------------------------------------------------- AI sets (SOU-258)

func test_the_ai_sets_are_known_and_classic_is_not() -> bool:
	assert_true(_checker().is_ai_set("cs_candy_shore"), "Candy Shore is an AI set")
	assert_true(_checker().is_ai_set("cs_neon_reef"), "Neon Reef is an AI set")
	assert_true(not _checker().is_ai_set("cs_classic"), "Classic is not")
	assert_true(not _checker().is_ai_set("cs_some_recolour"), "an unknown set is held to the recolour rules")
	return true


func test_s4_s6_are_not_applied_to_an_ai_set() -> bool:
	# A hue jump S4 fails on a recolour set passes through an AI set as SKIP: it is its own drawing.
	var b: Color = _classic_base()
	var far: Array = _recoloured(SP, Color.from_hsv(fposmod(b.h + 90.0 / 360.0, 1.0), b.s, b.v))
	var one: Dictionary = _checker().check_creature(SP, far[0], far[1], "cs_candy_shore")
	assert_true(one["S4"].get("skip", false), "S4 is not applied (%s)" % one["S4"]["detail"])
	assert_true(one["S6"].get("skip", false), "S6 is not applied")
	assert_true(_status(one, "S1") and _status(one, "S9"), "the silhouette checks still run")
	var summary: Dictionary = _checker()._summary("S4", "cs_candy_shore", "hue", [one["S4"]], PackedStringArray())
	assert_eq(summary["status"], "SKIP", "reported SKIP, never PASS")
	return true


## Classic's `sp` with the ring 1 to 7 px inside its silhouette edge painted `colour` (the outline redrawn).
func _ring_painted(sp: String, colour: Color) -> Image:
	var ring: Image = _classic_image(sp)
	var depth: PackedFloat32Array = _checker().classic["analysis"][sp]["depth"]
	for i: int in depth.size():
		if depth[i] >= 1.0 and depth[i] <= 7.0:
			ring.set_pixel(i % 512, i / 512, colour)
	return ring


func test_s3_of_an_ai_set_holds_the_edge_ring_and_not_the_inner_navy() -> bool:
	# Navy marks inside the body: the recolour rule fails them (inner navy XOR), an AI set does not.
	var img: Image = _classic_image()
	for p: Vector2i in _body_points(SP, 16.0, 30):
		_paint_disc(img, p, 6.0, NAVY)
	var recolour: Dictionary = _checker().check_creature(SP, img, _classic_base())
	assert_true(not _status(recolour, "S3"), "a recolour set fails S3 on new inner navy (%s)" % recolour["S3"]["detail"])
	var ai: Dictionary = _checker().check_creature(SP, img, _classic_base(), "cs_candy_shore")
	assert_true(_status(ai, "S3"), "an AI set passes: its edge ring is dark (%s)" % ai["S3"]["detail"])
	return true


## Board decision 2026-12-24: an AI set's edge ring must be dark, not navy. A dark outline of another hue passes;
## a pale outline still fails, and a recolour set still needs navy.
func test_s3_of_an_ai_set_passes_a_dark_outline_of_any_hue_and_fails_a_pale_one() -> bool:
	var maroon: Image = _ring_painted(SP, Color("#3A0F1E"))
	var dark: Dictionary = _checker().check_creature(SP, maroon, _classic_base(), "cs_candy_shore")
	assert_true(_status(dark, "S3"), "a dark maroon outline passes on an AI set (%s)" % dark["S3"]["detail"])
	var as_recolour: Dictionary = _checker().check_creature(SP, maroon, _classic_base())
	assert_true(not _status(as_recolour, "S3"), "a recolour set still needs navy (%s)" % as_recolour["S3"]["detail"])
	for sp: String in [SP, "puffer", "blue_whale"]:
		var pale: Dictionary = _checker().check_creature(sp, _ring_painted(sp, Color("#F2C6DE")), _classic_base(sp), "cs_neon_reef")
		assert_true(not _status(pale, "S3"), "a pale outline fails on an AI set, %s (%s)" % [sp, pale["S3"]["detail"]])
	return true


func test_s5_of_an_ai_set_compares_the_images_and_names_the_closest_pairs() -> bool:
	var labs: Array[Vector3] = []
	labs.assign(_checker().classic["image_labs"])
	var ok: Dictionary = _checker().image_chain_check("cs_test", labs)
	assert_eq(ok["status"], "PASS", "Classic's own images pass (%s)" % ok["detail"])
	var detail: String = ok["detail"]
	assert_true(detail.contains("closest pairs") and detail.contains("watched dolphin-blue_whale"), "the closest pairs and the watched pair are listed")
	var same: Array[Vector3] = labs.duplicate()
	same[3] = same[4]
	var fail: Dictionary = _checker().image_chain_check("cs_test", same)
	assert_eq(fail["status"], "FAIL", "two neighbours with the same picture colour fail")
	assert_true((fail["detail"] as String).contains("clownfish-puffer dE 0.0"), "and the pair is named first (%s)" % fail["detail"])
	assert_eq(_checker().image_chain_check("cs_test", labs, PackedStringArray(["crab"]))["status"], "FAIL", "a missing creature fails (C9)")
	return true


## Board decision 2026-12-24: adjacent images at least skin_ai_adjacent_delta_e_min (6.0); exactly the three
## closest pairs are printed.
func test_s5_of_an_ai_set_uses_its_own_adjacent_minimum_and_prints_three_pairs() -> bool:
	var limit: float = float(_checker().thresholds["skin_ai_adjacent_delta_e_min"])
	assert_eq(limit, 6.0, "the AI-set adjacent minimum is the Board's 6.0")
	var labs: Array[Vector3] = []
	labs.assign(_checker().classic["image_labs"])
	# The puffer (size 5) placed 6.4 and then 5.9 from the clownfish (size 4) in b*: only that step changes.
	for gap: float in [6.4, 5.9]:
		var moved: Array[Vector3] = labs.duplicate()
		moved[4] = moved[3] + Vector3(0.0, 0.0, gap)
		assert_true(CheckSkin.Checker.min_pair_lab(moved) >= float(_checker().calibrated["image_pair_min"]),
			"the all-pairs rule holds, so only the adjacent step decides")
		var r: Dictionary = _checker().image_chain_check("cs_test", moved)
		var closest: String = (r["detail"] as String).get_slice("closest pairs ", 1).get_slice("; watched", 0)
		assert_eq(closest.split(", ").size(), 3, "three closest pairs printed (%s)" % closest)
		assert_eq(r["status"], "PASS" if gap >= limit else "FAIL", "adjacent dE %.1f (%s)" % [gap, r["detail"]])
	return true


# ------------------------------------------------------------------------------------------------ S1, S9

func test_s1_s9_classic_passes_and_a_grown_silhouette_fails() -> bool:
	var one: Dictionary = _checker().check_creature(SP, _classic_image(), _classic_base())
	assert_true(_status(one, "S1"), "S1 Classic passes")
	assert_true(_status(one, "S9"), "S9 Classic passes")
	# A wide skirt of body colour around the creature, inside r 190 (so S2's reach still holds).
	var img: Image = _classic_image()
	for y: int in 512:
		for x: int in 512:
			if img.get_pixel(x, y).a8 == 0 and Vector2(x - 256, y - 256).length() < 180.0:
				img.set_pixel(x, y, _classic_base())
	var grown: Dictionary = _checker().check_creature(SP, img, _classic_base())
	assert_true(not _status(grown, "S1"), "S1 fails: the silhouette differs by more than 0.12")
	assert_true(not _status(grown, "S9"), "S9 fails: the 64 px filled silhouette is not Classic's")
	return true


func test_s9_fails_on_a_small_bump_that_s1_allows() -> bool:
	# An arc outside the right side, r 170 to 185, of a few % of the area: within S1's 0.12, but the 64 px
	# silhouette is no longer Classic's.
	var img: Image = _classic_image()
	var a: Dictionary = _checker().classic["analysis"][SP]
	var added: int = 0
	for y: int in 512:
		for x: int in range(376, 512):
			var r: float = Vector2(x - 256, y - 256).length()
			if r >= 170.0 and r < 185.0 and img.get_pixel(x, y).a8 == 0:
				img.set_pixel(x, y, NAVY)
				added += 1
	var share: float = float(added) / float(a["area"])
	assert_true(share > 0.03 and share < 0.12, "the arc is %.3f of Classic's area" % share)
	var one: Dictionary = _checker().check_creature(SP, img, _classic_base())
	assert_true(_status(one, "S1"), "S1 still passes (%s)" % one["S1"]["detail"])
	assert_true(not _status(one, "S9"), "S9 fails (%s)" % one["S9"]["detail"])
	return true


# ---------------------------------------------------------------------------------------------------- S2

func test_s2_fails_beyond_the_reach_circle() -> bool:
	var img: Image = _classic_image()
	img.fill_rect(Rect2i(10, 10, 8, 8), _classic_base())
	var one: Dictionary = _checker().check_creature(SP, img, _classic_base())
	assert_true(not _status(one, "S2"), "S2 fails: pixels beyond r 190 (%s)" % one["S2"]["detail"])
	return true


func test_s2_fails_on_a_mark_under_an_eye() -> bool:
	var img: Image = _classic_image()
	var eye: Rect2i = (_checker().classic["eyes"][SP] as Image).get_used_rect()
	_paint_disc(img, eye.get_center(), float(maxi(eye.size.x, eye.size.y)) * 0.75, _lighter(_classic_base(), 0.35))
	var one: Dictionary = _checker().check_creature(SP, img, _classic_base())
	assert_true(not _status(one, "S2"), "S2 fails: a mark within 2 units of the eye (%s)" % one["S2"]["detail"])
	var plain: Dictionary = _checker().check_creature(SP, _classic_image(), _classic_base())
	assert_true(_status(plain, "S2"), "S2 Classic passes")
	return true


# ---------------------------------------------------------------------------------------------------- S3

func test_s3_fails_when_the_outline_is_recoloured() -> bool:
	var img: Image = _classic_image()
	for y: int in 512:
		for x: int in 512:
			var p: Color = img.get_pixel(x, y)
			if p.a8 >= 200 and CheckSkin.Checker.is_outline(p):
				img.set_pixel(x, y, Color("#5A2D82", p.a))
	var one: Dictionary = _checker().check_creature(SP, img, _classic_base())
	assert_true(not _status(one, "S3"), "S3 fails: the outline is not navy (%s)" % one["S3"]["detail"])
	assert_true(_status(_checker().check_creature(SP, _classic_image(), _classic_base()), "S3"), "S3 Classic passes")
	return true


# ---------------------------------------------------------------------------------------------------- S4

func test_s4_passes_a_small_shift_and_fails_a_hue_jump() -> bool:
	var b: Color = _classic_base()
	var near: Dictionary = _check(SP, _recoloured(SP, Color.from_hsv(fposmod(b.h + 10.0 / 360.0, 1.0), b.s, b.v)))
	assert_true(_status(near, "S4"), "S4 passes a 10 degree hue shift (%s)" % near["S4"]["detail"])
	assert_true(_status(near, "S6"), "a plain recolour has no pattern (%s)" % near["S6"]["detail"])
	var far: Dictionary = _check(SP, _recoloured(SP, Color.from_hsv(fposmod(b.h + 90.0 / 360.0, 1.0), b.s, b.v)))
	assert_true(not _status(far, "S4"), "S4 fails a 90 degree hue shift (%s)" % far["S4"]["detail"])
	assert_true(_status(far, "S1"), "the silhouette is unchanged")
	return true


func test_s4_fails_a_dark_body_and_a_base_the_png_does_not_carry() -> bool:
	var b: Color = _classic_base()
	var one: Dictionary = _check(SP, _recoloured(SP, Color.from_hsv(b.h, b.s, b.v * 0.35)))
	assert_true(not _status(one, "S4"), "S4 fails: luminance and outline contrast (%s)" % one["S4"]["detail"])
	# Classic's pixels with a declared base it does not have: the declared recolour explains little of the body.
	var lie: Dictionary = _checker().check_creature(SP, _classic_image(), Color("#3FA9F5"))
	assert_true(not _status(lie, "S4"), "S4 fails: the PNG is not its declared base (%s)" % lie["S4"]["detail"])
	return true


func test_s4_grey_creature_stays_grey() -> bool:
	var b: Color = _classic_base("shark")
	assert_true(b.s < CheckSkin.Checker.GREY_CLASSIC_SAT, "Classic's shark is grey (S %.2f)" % b.s)
	# SOU-246: the AI shark is greyer than the SVG one, so 3 x its saturation can stay under the grey limit; the
	# case colours it clearly (at least 0.6).
	var shark: Dictionary = _check("shark", _recoloured("shark", Color.from_hsv(b.h, maxf(0.6, minf(b.s * 3.0, 1.0)), b.v)))
	assert_true(not _status(shark, "S4"), "S4 fails: the shark is no longer grey (%s)" % shark["S4"]["detail"])
	return true


# ---------------------------------------------------------------------------------------------------- S5

func test_s5_classic_passes_and_neighbours_alike_fail() -> bool:
	var cols: Array[Color] = []
	cols.assign(_checker().classic["colours"])
	assert_eq(_checker().chain_check("cs_test", cols)["status"], "PASS", "S5 Classic passes")
	var same: Array[Color] = cols.duplicate()
	same[2] = same[1]
	assert_eq(_checker().chain_check("cs_test", same)["status"], "FAIL", "S5 fails: crab coloured as the shrimp")
	assert_eq(_checker().chain_check("cs_test", cols, PackedStringArray(["crab"]))["status"], "FAIL",
		"S5 fails on a set with a missing creature (C9)")
	return true


func test_s5_calibrates_to_classic_when_classic_is_below_the_file() -> bool:
	assert_eq(CheckSkin.Checker._calibrate(20.0, 16.3), 13.0, "0.8 x Classic's minimum")
	assert_eq(CheckSkin.Checker._calibrate(12.0, 16.3), 12.0, "the file's value when Classic meets it")
	return true


# ---------------------------------------------------------------------------------------------------- S6

## Lightens the opaque, non-outline pixels of a disc toward white by `amount`: a pattern tint drawn under the
## body's shading, as a set's dots are.
func _lighten_disc(img: Image, centre: Vector2i, radius: float, amount: float) -> void:
	var r: int = ceili(radius)
	for y: int in range(centre.y - r, centre.y + r + 1):
		for x: int in range(centre.x - r, centre.x + r + 1):
			if x < 0 or y < 0 or x >= 512 or y >= 512 or Vector2(x - centre.x, y - centre.y).length() > radius:
				continue
			var p: Color = img.get_pixel(x, y)
			if p.a8 == 255 and CheckSkin.Checker.delta_e(p, NAVY) > 20.0:
				img.set_pixel(x, y, Color(_lighter(p, amount), 1.0))


func test_s6_passes_one_pattern_of_round_marks() -> bool:
	var img: Image = _classic_image()
	var points: Array[Vector2i] = _body_points(SP, 16.0, 36)
	assert_true(points.size() >= 4, "room for four marks")
	for i: int in mini(points.size(), 4):
		_lighten_disc(img, points[i], 7.0, 0.25)
	var one: Dictionary = _checker().check_creature(SP, img, _classic_base())
	assert_true(_status(one, "S6"), "S6 passes (%s)" % one["S6"]["detail"])
	assert_true(_status(one, "S2"), "the marks are clear of the eyes")
	return true


func test_s6_fails_marks_under_ten_units() -> bool:
	var img: Image = _classic_image()
	var tint: Color = _lighter(_classic_base(), 0.3)
	var points: Array[Vector2i] = _body_points(SP, 12.0, 24)
	for i: int in mini(points.size(), 6):
		_paint_disc(img, points[i], 2.6, tint)
	var one: Dictionary = _checker().check_creature(SP, img, _classic_base())
	assert_true(not _status(one, "S6"), "S6 fails: marks under 10 units (%s)" % one["S6"]["detail"])
	return true


func test_s6_fails_a_mark_far_from_the_body_colour() -> bool:
	var img: Image = _classic_image()
	var points: Array[Vector2i] = _body_points(SP, 16.0, 36)
	_paint_disc(img, points[0], 8.0, Color("#1B4FD8"))
	var one: Dictionary = _checker().check_creature(SP, img, _classic_base())
	assert_true(not _status(one, "S6"), "S6 fails: mark dE over 30 (%s)" % one["S6"]["detail"])
	return true


func test_s6_fails_two_pattern_tints() -> bool:
	var img: Image = _classic_image()
	var points: Array[Vector2i] = _body_points(SP, 16.0, 36)
	_paint_disc(img, points[0], 8.0, _lighter(_classic_base(), 0.3))
	_paint_disc(img, points[points.size() - 1], 8.0, Color.from_hsv(fposmod(_classic_base().h + 0.08, 1.0),
		_classic_base().s, _classic_base().v * 0.8))
	var one: Dictionary = _checker().check_creature(SP, img, _classic_base())
	assert_true(not _status(one, "S6"), "S6 fails: a second tint (%s)" % one["S6"]["detail"])
	return true


func test_s6_fails_a_straight_band_across_the_body() -> bool:
	var img: Image = _classic_image()
	var a: Dictionary = _checker().classic["analysis"][SP]
	var box: Rect2i = a["bbox"]
	var y0: int = box.position.y + box.size.y * 2 / 3
	var tint: Color = _lighter(_classic_base(), 0.3)
	for y: int in range(y0, y0 + 14):
		for x: int in range(box.position.x, box.end.x):
			var p: Color = img.get_pixel(x, y)
			if p.a8 == 255 and CheckSkin.Checker.delta_e(p, NAVY) > 20.0:
				img.set_pixel(x, y, tint)
	var one: Dictionary = _checker().check_creature(SP, img, _classic_base())
	assert_true(not _status(one, "S6"), "S6 fails: a straight band (%s)" % one["S6"]["detail"])
	assert_true((one["S6"]["detail"] as String).contains("straight band"), "named as a band")
	return true


# ---------------------------------------------------------------------------------------------------- S7

func test_s7_classic_passes_and_a_translucent_body_fails() -> bool:
	assert_true(_status(_checker().check_creature(SP, _classic_image(), _classic_base()), "S7"), "S7 Classic passes")
	var img: Image = _classic_image()
	for p: Vector2i in _body_points(SP, 10.0, 1):
		var c: Color = img.get_pixel(p.x, p.y)
		img.set_pixel(p.x, p.y, Color(c, 0.7))
	var one: Dictionary = _checker().check_creature(SP, img, _classic_base())
	assert_true(not _status(one, "S7"), "S7 fails: Jellyfish (%s)" % one["S7"]["detail"])
	return true


## Board decision 2026-12-24: on an AI set, translucent pixels within skin_ai_translucent_edge_px (3) of the
## silhouette edge are resize antialiasing; a see-through body still fails.
func test_s7_of_an_ai_set_ignores_the_edge_antialiasing_and_fails_a_see_through_body() -> bool:
	var edge_px: float = float(_checker().thresholds["skin_ai_translucent_edge_px"])
	var depth: PackedFloat32Array = _checker().classic["analysis"][SP]["depth"]
	var soft: Image = _classic_image()
	var softened: int = 0
	for i: int in depth.size():
		var c: Color = soft.get_pixel(i % 512, i / 512)
		if c.a8 > 127 and depth[i] > 0.0 and depth[i] <= edge_px:
			soft.set_pixel(i % 512, i / 512, Color(c, 230.0 / 255.0))
			softened += 1
	assert_true(softened > 100, "the edge band was softened (%d px)" % softened)
	var edge: Dictionary = _checker().check_creature(SP, soft, _classic_base(), "cs_candy_shore")
	assert_true(_status(edge, "S7"), "edge antialiasing passes on an AI set (%s)" % edge["S7"]["detail"])
	var body: Image = _classic_image()
	for p: Vector2i in _body_points(SP, 10.0, 1):
		var c: Color = body.get_pixel(p.x, p.y)
		body.set_pixel(p.x, p.y, Color(c, 0.7))
	var jelly: Dictionary = _checker().check_creature(SP, body, _classic_base(), "cs_candy_shore")
	assert_true(not _status(jelly, "S7"), "a see-through body fails on an AI set (%s)" % jelly["S7"]["detail"])
	# One pixel just past the band is enough.
	var deep: Image = _classic_image()
	for i: int in depth.size():
		if depth[i] > edge_px + 1.0 and depth[i] < edge_px + 3.0 and deep.get_pixel(i % 512, i / 512).a8 == 255:
			deep.set_pixel(i % 512, i / 512, Color(deep.get_pixel(i % 512, i / 512), 230.0 / 255.0))
			break
	var one_px: Dictionary = _checker().check_creature(SP, deep, _classic_base(), "cs_candy_shore")
	assert_true(not _status(one_px, "S7"), "one translucent px deeper than %d px fails (%s)" % [int(edge_px), one_px["S7"]["detail"]])
	return true


## Board decision 2026-12-24: an AI set's 64 px silhouette may differ by skin_ai_silhouette_64_max (0.05); Classic
## and recolour sets keep 0.02, and a wrong silhouette still fails.
func test_s9_of_an_ai_set_allows_its_own_value_and_fails_a_wrong_silhouette() -> bool:
	assert_eq(float(_checker().thresholds["skin_ai_silhouette_64_max"]), 0.05, "the Board's 0.05")
	# A thin arc outside the right side: grow it until the 64 px share is between 0.02 and 0.05.
	var a: Dictionary = _checker().classic["analysis"][SP]
	var ok_found: bool = false
	for outer: float in [173.0, 175.0, 177.0, 179.0, 181.0, 183.0, 185.0, 187.0, 189.0]:
		var img: Image = _classic_image()
		for y: int in 512:
			for x: int in range(400, 512):
				var r: float = Vector2(x - 256, y - 256).length()
				if r >= 170.0 and r < outer and img.get_pixel(x, y).a8 == 0:
					img.set_pixel(x, y, NAVY)
		var recolour: Dictionary = _checker().check_creature(SP, img, _classic_base())
		var share: float = recolour["S9"]["value"]
		if share > 0.02 and share <= 0.05:
			var ai: Dictionary = _checker().check_creature(SP, img, _classic_base(), "cs_candy_shore")
			assert_true(not _status(recolour, "S9"), "a recolour set fails at %.4f" % share)
			assert_true(_status(ai, "S9"), "an AI set passes at %.4f (%s)" % [share, ai["S9"]["detail"]])
			ok_found = true
			break
	assert_true(ok_found, "an arc between 0.02 and 0.05 of Classic's 64 px silhouette was made")
	# A wrong silhouette: a wide skirt around the creature.
	var wrong: Image = _classic_image()
	for y: int in 512:
		for x: int in 512:
			if wrong.get_pixel(x, y).a8 == 0 and Vector2(x - 256, y - 256).length() < 180.0:
				wrong.set_pixel(x, y, _classic_base())
	var grown: Dictionary = _checker().check_creature(SP, wrong, _classic_base(), "cs_neon_reef")
	assert_true(not _status(grown, "S9"), "a wrong silhouette fails on an AI set (%s)" % grown["S9"]["detail"])
	assert_true(a["area"] > 0, "Classic measured")
	return true


## Board decision 2026-12-25 (SOU-270): S7 excepts exactly the one outline pixel of the Neon Reef crab (150, 281)
## and of the octopus (150, 352): no other pixel, creature, set, Classic or recolour.
func test_s7_pixel_exceptions_cover_only_their_own_pixel_creature_and_set() -> bool:
	var checker: Variant = _checker()
	var crab: Array = checker.translucent_px_exceptions("cs_neon_reef", "crab")
	assert_true(crab.size() == 1 and int(crab[0]) == 281 * 512 + 150, "Neon crab: only (150, 281) (%s)" % [crab])
	var octopus: Array = checker.translucent_px_exceptions("cs_neon_reef", "octopus")
	assert_true(octopus.size() == 1 and int(octopus[0]) == 352 * 512 + 150, "Neon octopus: only (150, 352) (%s)" % [octopus])
	for pair: Array in [["cs_neon_reef", "shrimp"], ["cs_candy_shore", "crab"], ["cs_candy_shore", "octopus"], ["cs_classic", "crab"], ["", "crab"]]:
		assert_eq((checker.translucent_px_exceptions(pair[0], pair[1]) as Array).size(), 0, "no S7 exception for %s %s" % pair)
	# Behaviour on a made-up image: one translucent pixel deep inside the Classic crab.
	var edge_px: float = float(checker.thresholds["skin_ai_translucent_edge_px"])
	var depth: PackedFloat32Array = checker.classic["analysis"][SP]["depth"]
	var img: Image = _classic_image()
	var at: Vector2i = Vector2i(-1, -1)
	var other: Vector2i = Vector2i(-1, -1)
	for i: int in depth.size():
		if depth[i] > edge_px + 1.0 and depth[i] < edge_px + 3.0 and img.get_pixel(i % 512, i / 512).a8 == 255:
			if at.x < 0:
				at = Vector2i(i % 512, i / 512)
			elif absi(i % 512 - at.x) + absi(i / 512 - at.y) > 20:
				other = Vector2i(i % 512, i / 512)
				break
	assert_true(at.x >= 0 and other.x >= 0, "two deep pixels found")
	img.set_pixel(at.x, at.y, Color(img.get_pixel(at.x, at.y), 245.0 / 255.0))
	var saved: Variant = checker.thresholds["skin_ai_translucent_px_exceptions"]
	checker.thresholds["skin_ai_translucent_px_exceptions"] = [{"set": "cs_candy_shore", "species": SP, "px": [at.x, at.y]}]
	var named: Dictionary = checker.check_creature(SP, img, _classic_base(), "cs_candy_shore")
	var other_set: Dictionary = checker.check_creature(SP, img, _classic_base(), "cs_neon_reef")
	var two: Image = img.duplicate() as Image
	two.set_pixel(other.x, other.y, Color(two.get_pixel(other.x, other.y), 245.0 / 255.0))
	var second: Dictionary = checker.check_creature(SP, two, _classic_base(), "cs_candy_shore")
	checker.thresholds["skin_ai_translucent_px_exceptions"] = saved
	assert_true(_status(named, "S7"), "the named pixel passes (%s)" % named["S7"]["detail"])
	assert_true(str(named["S7"]["detail"]).contains("Board exception 2026-12-25"), "and is reported")
	assert_true(not _status(other_set, "S7"), "the same pixel on another set fails (%s)" % other_set["S7"]["detail"])
	assert_true(not _status(second, "S7"), "a second, unnamed pixel still fails (%s)" % second["S7"]["detail"])
	return true


## Board decision 2026-12-25 (SOU-270): S9 gives the Neon Reef shrimp its measured 0.0571; every other creature and
## set keeps the shared 0.05.
func test_s9_exception_covers_only_the_neon_shrimp() -> bool:
	var checker: Variant = _checker()
	assert_eq(checker.silhouette_64_exception("cs_neon_reef", "shrimp"), 0.0571, "Neon shrimp 0.0571")
	for pair: Array in [["cs_neon_reef", "crab"], ["cs_candy_shore", "shrimp"], ["cs_classic", "shrimp"], ["", "shrimp"]]:
		assert_eq(checker.silhouette_64_exception(pair[0], pair[1]), -1.0, "no S9 exception for %s %s" % pair)
	assert_eq(float(checker.thresholds["skin_ai_silhouette_64_max"]), 0.05, "the shared limit is unchanged")
	# Behaviour: a Classic crab with an arc outside it, its 64 px share between 0.05 and 0.10.
	var img: Image = null
	var share: float = 0.0
	for step: int in range(176, 240):
		var outer: float = float(step)
		var test_img: Image = _classic_image()
		for y: int in 512:
			for x: int in range(400, 512):
				var r: float = Vector2(x - 256, y - 256).length()
				if r >= 170.0 and r < outer and test_img.get_pixel(x, y).a8 == 0:
					test_img.set_pixel(x, y, NAVY)
		var probe: Dictionary = checker.check_creature(SP, test_img, _classic_base(), "cs_candy_shore")
		share = probe["S9"]["value"]
		if share > 0.05 and share < 0.10:
			img = test_img
			break
	assert_true(img != null, "an arc between 0.05 and 0.10 was made (%.4f)" % share)
	if img == null:
		return true
	var saved: Variant = checker.thresholds["skin_ai_silhouette_64_exceptions"]
	checker.thresholds["skin_ai_silhouette_64_exceptions"] = [{"set": "cs_candy_shore", "species": SP, "max": share}]
	var named: Dictionary = checker.check_creature(SP, img, _classic_base(), "cs_candy_shore")
	var other_set: Dictionary = checker.check_creature(SP, img, _classic_base(), "cs_neon_reef")
	checker.thresholds["skin_ai_silhouette_64_exceptions"] = [{"set": "cs_candy_shore", "species": SP, "max": share - 0.001}]
	var under: Dictionary = checker.check_creature(SP, img, _classic_base(), "cs_candy_shore")
	checker.thresholds["skin_ai_silhouette_64_exceptions"] = saved
	assert_true(_status(named, "S9"), "the named creature passes at its own value (%s)" % named["S9"]["detail"])
	assert_true(not _status(other_set, "S9"), "the same image on another set fails (%s)" % other_set["S9"]["detail"])
	assert_true(not _status(under, "S9"), "past its own value it fails (%s)" % under["S9"]["detail"])
	return true


## Board decision 2026-12-25 (SOU-270): only the two theme rows were widened, to the measured hue of the new
## waters; the shared hue limits and every other row are unchanged.
func test_the_new_waters_hue_rows_are_widened_only_to_their_measured_values() -> bool:
	var checker: Variant = _checker()
	assert_eq(int(checker.painted_exception("pt_twilight_reef").get("hue_max", -1)), 337, "Twilight Reef hue up to 337 (measured 336.00x, rounded outward)")
	assert_true(not checker.painted_exception("pt_twilight_reef").has("hue_min"), "Twilight Reef: only hue_max")
	assert_eq(int(checker.painted_exception("pt_emerald_cove").get("hue_min", -1)), 53, "Emerald Cove hue from 53")
	assert_true(not checker.painted_exception("pt_emerald_cove").has("hue_max"), "Emerald Cove: only hue_min")
	assert_eq(int(checker.thresholds["skin_water_hue_min"]), 135, "shared hue min unchanged")
	assert_eq(int(checker.thresholds["skin_water_hue_max"]), 270, "shared hue max unchanged")
	for scene: String in ["standard", "t1_shallows", "t3_tide_pools", "t4_open_water", "t6_the_deep", "t7_storm_shelf", "t8_abyss_gate"]:
		var row: Dictionary = checker.painted_exception(scene)
		assert_true(not row.has("hue_max"), "%s has no hue_max" % scene)
	return true


func test_s7_fails_a_near_white_body() -> bool:
	var img: Image = _classic_image("puffer")
	for y: int in 512:
		for x: int in 512:
			var p: Color = img.get_pixel(x, y)
			if p.a8 == 255 and CheckSkin.Checker.delta_e(p, NAVY) > 20.0:
				img.set_pixel(x, y, Color("#F7F8FA"))
	var one: Dictionary = _checker().check_creature("puffer", img, Color("#F7F8FA"))
	assert_true(not _status(one, "S7"), "S7 fails: Pearl (%s)" % one["S7"]["detail"])
	return true


func test_s7_fails_red_and_white_banding() -> bool:
	var img: Image = _classic_image("puffer")
	for y: int in 512:
		var red: bool = (y / 24) % 2 == 0
		for x: int in 512:
			var p: Color = img.get_pixel(x, y)
			if p.a8 == 255 and CheckSkin.Checker.delta_e(p, NAVY) > 20.0:
				img.set_pixel(x, y, Color("#E8282B") if red else Color.WHITE)
	var one: Dictionary = _checker().check_creature("puffer", img, Color("#E8282B"))
	assert_true(not _status(one, "S7"), "S7 fails: Buoy (%s)" % one["S7"]["detail"])
	return true


# ------------------------------------------------------------------------------------------- S13 and S15

## Writes `img` as the test scene's painted picture (lossless WebP) and clears the checker's picture cache.
func _write_picture(img: Image) -> String:
	DirAccess.make_dir_recursive_absolute(SCENE_DIR)
	img.save_webp(ProjectSettings.globalize_path(SCENE_DIR + CheckSkin.Checker.PICTURE), false)
	_checker()._svg_cache.clear()
	return SCENE_DIR


## A plain opaque 1024 x 1536 picture of `colour`.
func _plain_picture(colour: Color) -> Image:
	var img: Image = Image.create_empty(1024, 1536, false, Image.FORMAT_RGB8)
	img.fill(Color(colour, 1.0))
	return img


## The standard scene's shipped picture.
func _standard_picture() -> Image:
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path("res://assets/pool_bg/standard/scene.webp"))
	img.convert(Image.FORMAT_RGB8)
	return img


func _remove_scene() -> void:
	if DirAccess.dir_exists_absolute(SCENE_DIR):
		for name: String in DirAccess.get_files_at(SCENE_DIR):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SCENE_DIR + name))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SCENE_DIR))


func _standard_row() -> Dictionary:
	return CheckSkin.Checker.scene_row_from_redo(PoolBackground.scene_data(0))


func _classic_sets() -> Dictionary:
	return {"cs_classic": _checker().classic["colours"]}


func _by_check(results: Array[Dictionary]) -> Dictionary:
	var out: Dictionary = {}
	for r: Dictionary in results:
		out[r["check"]] = r
	return out


## SOU-260: the standard scene is its painted picture: S15 (P4, P5, P9) passes; S13 measures the picture and
## reports its values.
func test_s15_the_standard_scene_passes_and_s13_measures_its_picture() -> bool:
	var r: Dictionary = _by_check(_checker().check_scene("standard", "res://assets/pool_bg/standard/", _standard_row(),
		_classic_sets()))
	assert_eq(r["S15"]["status"], "PASS", "S15 standard: %s" % r["S15"]["detail"])
	assert_true((r["S13"]["detail"] as String).begins_with("P2 7076 samples"), "S13 samples the picture: %s" % r["S13"]["detail"])
	assert_true((r["S15"]["detail"] as String).contains("navy samples 0"), "the picture has no outline navy")
	return true


## P2 (SOU-260): the painted Deep and Abyss Gate are named floor exceptions: darker water is reported with every
## creature's body against it, not failed; any other scene with the same water fails.
func test_p2_floor_exceptions_are_the_deep_and_the_abyss_gate_by_name() -> bool:
	assert_eq(CheckSkin.Checker.P2_FLOOR_EXCEPTIONS, ["t6_the_deep", "t8_abyss_gate"] as Array[String], "the two by name")
	_write_picture(_plain_picture(Color("#0A2A40")))
	for subject: String in ["tier 6 (t6_the_deep)", "tier 8 (t8_abyss_gate)"]:
		var deep: Dictionary = _by_check(_checker().check_scene(subject, SCENE_DIR, _standard_row(), _classic_sets(), true))
		var detail: String = deep["S13"]["detail"]
		assert_eq(deep["S13"]["status"], "PASS", "%s: darker water is the Board's exception (%s)" % [subject, detail])
		assert_true(detail.contains("Board exception"), "%s: reported as the exception" % subject)
		assert_true(detail.contains("readability") and detail.contains("cs_classic: plankton"), "%s: every creature's dE" % subject)
	# Open Water's painted row (SOU-260 Board decision) names only luminance, so its P2 floor is the shared one.
	var other: Dictionary = _by_check(_checker().check_scene("tier 4 (t4_open_water)", SCENE_DIR, _standard_row(),
		_classic_sets(), true))
	assert_eq(other["S13"]["status"], "FAIL", "another scene with the same water fails: %s" % other["S13"]["detail"])
	assert_true((other["S13"]["detail"] as String).contains("darker than #164695"), "against the file's floor, not lowered")
	_remove_scene()
	return true


func test_s13_fails_dark_water_and_water_like_a_creature() -> bool:
	_write_picture(_plain_picture(Color("#0A1A30")))
	var dark: Dictionary = _by_check(_checker().check_scene("dark", SCENE_DIR, _standard_row(), _classic_sets()))
	assert_eq(dark["S13"]["status"], "FAIL", "S13 fails dark water: %s" % dark["S13"]["detail"])
	assert_true((dark["S13"]["detail"] as String).contains("darker than"), "named as too dark")
	# Water the colour of Classic's dolphin: P3.
	_write_picture(_plain_picture(_classic_base("dolphin")))
	var same: Dictionary = _by_check(_checker().check_scene("same", SCENE_DIR, _standard_row(), _classic_sets()))
	assert_eq(same["S13"]["status"], "FAIL", "S13 fails creature-coloured water: %s" % same["S13"]["detail"])
	assert_true((same["S13"]["detail"] as String).contains("creature dE"), "named as P3")
	_remove_scene()
	return true


## Board decision 2026-12-24: S13 keeps 8.4; a named AI-set creature on a named theme may have its measured value
## as the floor. Classic, other creatures and other themes are never excepted, and a creature under its floor still
## fails. SOU-260: on the painted themes both SOU-258 exceptions measure over 8.4 (Candy shark on Twilight Reef
## 14.7, Neon plankton on Emerald Cove 19.1) and were removed, so the shipped list is empty; the mechanism is tested
## with a checker on a balance that names one.
func test_s13_exceptions_are_named_and_still_catch_water_like_the_creature() -> bool:
	assert_eq(_checker().water_exception("pt_twilight_reef", "cs_candy_shore", "shark"), -1.0, "SOU-260: no shipped exception")
	assert_eq(_checker().water_exception("pt_emerald_cove", "cs_neon_reef", "plankton"), -1.0, "SOU-260: no shipped exception")
	var balance: Balance = Balance.load_default()
	balance.values["skin_ai_water_creature_exceptions"] = [
		{"set": "cs_candy_shore", "species": "shark", "theme": "pt_twilight_reef", "delta_e_min": 6.4}]
	var checker: Variant = CheckSkin.Checker.new(balance)
	assert_eq(checker.water_exception("pt_twilight_reef", "cs_candy_shore", "shark"), 6.4, "Candy shark on Twilight Reef")
	assert_eq(checker.water_exception("pt_emerald_cove", "cs_candy_shore", "shark"), -1.0, "not on another theme")
	assert_eq(checker.water_exception("pt_twilight_reef", "cs_candy_shore", "whale"), -1.0, "not another creature")
	assert_eq(checker.water_exception("pt_twilight_reef", "cs_classic", "shark"), -1.0, "never Classic")
	# A creature colour 7 to 8 from a plain water: under 8.4, over the 6.4 floor.
	var water: Color = Color("#3C50BE")
	var shark_col: Color = water
	for t: int in range(1, 200):
		var c: Color = Color.from_hsv(water.h, water.s, clampf(water.v + float(t) / 400.0, 0.0, 1.0))
		c = Color(c.to_html(false))
		var de: float = CheckSkin.Checker.delta_e(c, water)
		if de > 7.0 and de < 8.0:
			shark_col = c
			break
	var de_used: float = CheckSkin.Checker.delta_e(shark_col, water)
	assert_true(de_used > 7.0 and de_used < 8.0, "a test colour %.2f from the water" % de_used)
	var cols: Array[Color] = []
	for sp: String in checker.species:
		cols.append(shark_col if sp == "shark" else Color(0, 0, 0, 0))
	_write_picture(_plain_picture(water))
	# The checker caches pictures by path, and other tests wrote this folder before.
	checker._svg_cache.clear()
	# A P3 problem reads "creature dE <value>" (the detail's "creature dE min" is always there).
	var p3_problem: RegEx = RegEx.create_from_string("creature dE \\d")
	var sets: Dictionary = {"cs_candy_shore": cols}
	var named: String = _by_check(checker.check_scene("pt_twilight_reef", SCENE_DIR, _standard_row(), sets))["S13"]["detail"]
	assert_true(p3_problem.search(named) == null, "the named exception holds at %.2f (%s)" % [de_used, named])
	assert_true(named.contains("exception, floor 6.4"), "and is reported as an exception (%s)" % named)
	var other: String = _by_check(checker.check_scene("pt_emerald_cove", SCENE_DIR, _standard_row(), sets))["S13"]["detail"]
	assert_true(p3_problem.search(other) != null, "the same creature on another theme fails (%s)" % other)
	var as_classic: String = _by_check(checker.check_scene("pt_twilight_reef", SCENE_DIR, _standard_row(),
		{"cs_classic": cols}))["S13"]["detail"]
	assert_true(p3_problem.search(as_classic) != null, "Classic is never excepted (%s)" % as_classic)
	# Water the colour of the excepted creature: under its own floor, it fails.
	_write_picture(_plain_picture(shark_col))
	checker._svg_cache.clear()
	var same: Dictionary = _by_check(checker.check_scene("pt_twilight_reef", SCENE_DIR, _standard_row(), sets))
	assert_eq(same["S13"]["status"], "FAIL", "under its exception floor it fails (%s)" % same["S13"]["detail"])
	assert_true((same["S13"]["detail"] as String).contains("under its exception floor"), "named as the exception's floor")
	_remove_scene()
	return true


## Board decision 2026-12-24 (SOU-260, "Giữ ảnh nền"): the shipped rows are the nine painted scenes that break a
## shared limit, The Deep and Abyss Gate keep their P2 floor exception instead, and the shared limits are unchanged.
func test_painted_water_exceptions_name_the_nine_scenes_and_keep_the_shared_limits() -> bool:
	var balance: Balance = Balance.load_default()
	var scenes: Array[String] = []
	for row: Variant in balance.values.get("skin_painted_water_exceptions", []):
		scenes.append(str((row as Dictionary).get("scene", "")))
	assert_eq(scenes, PAINTED_EXCEPTION_SCENES, "one row per named painted scene")
	assert_eq(balance.get_string("skin_water_floor_color"), "#164695", "shared P2 floor unchanged")
	assert_eq(balance.get_float("skin_water_lum_max"), 0.85, "shared luminance limit unchanged")
	assert_eq(balance.get_float("skin_water_hue_min"), 135.0, "shared hue range unchanged (min)")
	assert_eq(balance.get_float("skin_water_hue_max"), 270.0, "shared hue range unchanged (max)")
	assert_eq(balance.get_float("skin_water_creature_delta_e_min"), 8.4, "shared P3 unchanged")
	assert_eq(_checker().painted_exception("t6_the_deep"), {}, "The Deep keeps its P2 floor exception only")
	assert_eq(_checker().painted_exception("t8_abyss_gate"), {}, "Abyss Gate keeps its P2 floor exception only")
	assert_eq(CheckSkin.Checker.painted_key("pt_classic (standard scene)"), "standard", "the standard scene's row key")
	assert_eq(CheckSkin.Checker.painted_key("tier 5 (t5_kelp_reef)"), "t5_kelp_reef", "a tier's row key")
	return true


## A scene without a row still fails a shared limit; a scene with a row passes within its own values and fails past
## them (luminance, and a named P3 pair).
func test_painted_water_exceptions_hold_only_their_scene_and_their_values() -> bool:
	var balance: Balance = Balance.load_default()
	balance.values["skin_painted_water_exceptions"] = [{"scene": "t1_shallows", "lum_max": 0.9,
		"creatures": [{"set": "cs_classic", "species": "shark", "delta_e_min": 6.0}]}]
	var checker: Variant = CheckSkin.Checker.new(balance)
	# A pale water between the shared 0.85 and the row's 0.9.
	var pale: Color = Color("#DAF8FF")
	var l: float = CheckSkin.Checker.lum(pale)
	assert_true(l > 0.85 and l < 0.9, "test water luminance %.3f between the limits" % l)
	_write_picture(_plain_picture(pale))
	checker._svg_cache.clear()
	var with_row: Dictionary = _by_check(checker.check_scene("tier 1 (t1_shallows)", SCENE_DIR, _standard_row(),
		_classic_sets(), true))
	assert_eq(with_row["S13"]["status"], "PASS", "the row's own limit holds (%s)" % with_row["S13"]["detail"])
	assert_true((with_row["S13"]["detail"] as String).contains("painted-scene exception"), "and the exception is printed")
	var without: Dictionary = _by_check(checker.check_scene("tier 4 (t4_open_water)", SCENE_DIR, _standard_row(),
		_classic_sets(), true))
	assert_eq(without["S13"]["status"], "FAIL", "a scene without a row fails (%s)" % without["S13"]["detail"])
	assert_true((without["S13"]["detail"] as String).contains("above luminance 0.85"), "against the shared limit")
	# Brighter than the row's own value: it fails too.
	var brighter: Color = Color("#F2FEFF")
	assert_true(CheckSkin.Checker.lum(brighter) > 0.9, "brighter water past 0.9")
	_write_picture(_plain_picture(brighter))
	checker._svg_cache.clear()
	var past: Dictionary = _by_check(checker.check_scene("tier 1 (t1_shallows)", SCENE_DIR, _standard_row(),
		_classic_sets(), true))
	assert_eq(past["S13"]["status"], "FAIL", "past its own value it fails (%s)" % past["S13"]["detail"])
	assert_true((past["S13"]["detail"] as String).contains("above luminance 0.90"), "against the row's value")
	# P3: a named pair holds at its floor on its scene only, and fails under it.
	var water: Color = Color("#3C50BE")
	var near_col: Color = water
	for t: int in range(1, 200):
		var c: Color = Color(Color.from_hsv(water.h, water.s, clampf(water.v + float(t) / 400.0, 0.0, 1.0)).to_html(false))
		var de: float = CheckSkin.Checker.delta_e(c, water)
		if de > 7.0 and de < 8.0:
			near_col = c
			break
	var de_used: float = CheckSkin.Checker.delta_e(near_col, water)
	assert_true(de_used > 7.0 and de_used < 8.0, "a test colour %.2f from the water" % de_used)
	var cols: Array[Color] = []
	for sp: String in checker.species:
		cols.append(near_col if sp == "shark" else Color(0, 0, 0, 0))
	var sets: Dictionary = {"cs_classic": cols}
	_write_picture(_plain_picture(water))
	checker._svg_cache.clear()
	var p3_problem: RegEx = RegEx.create_from_string("creature dE \\d")
	var named: String = _by_check(checker.check_scene("tier 1 (t1_shallows)", SCENE_DIR, _standard_row(), sets, true))["S13"]["detail"]
	assert_true(p3_problem.search(named) == null, "the named pair holds at %.2f (%s)" % [de_used, named])
	var elsewhere: String = _by_check(checker.check_scene("tier 4 (t4_open_water)", SCENE_DIR, _standard_row(), sets, true))["S13"]["detail"]
	assert_true(p3_problem.search(elsewhere) != null, "the same creature on a scene without a row fails (%s)" % elsewhere)
	balance.values["skin_painted_water_exceptions"] = [{"scene": "t1_shallows",
		"creatures": [{"set": "cs_classic", "species": "shark", "delta_e_min": 8.0}]}]
	var strict: Variant = CheckSkin.Checker.new(balance)
	var under: Dictionary = _by_check(strict.check_scene("tier 1 (t1_shallows)", SCENE_DIR, _standard_row(), sets, true))
	assert_eq(under["S13"]["status"], "FAIL", "under the pair's own floor it fails (%s)" % under["S13"]["detail"])
	assert_true((under["S13"]["detail"] as String).contains("under its exception floor"), "named as the pair's floor")
	_remove_scene()
	return true


func test_s15_fails_warm_shapes_navy_swimmers_and_plants() -> bool:
	# The standard picture (1024 x 1536) with a warm square in the limit band and a navy square in the play area.
	var img: Image = _standard_picture()
	img.fill_rect(Rect2i(430, 307, 41, 41), Color("#FF6A3D"))
	img.fill_rect(Rect2i(500, 700, 41, 41), NAVY)
	_write_picture(img)
	var row: Dictionary = _standard_row()
	row["swimmer_kinds"] = 3
	row["swim_alpha"] = 0.5
	row["near"] = [["coral_fan", 500.0, 0.5, false]]
	var r: Dictionary = _by_check(_checker().check_scene("busy", SCENE_DIR, row, _classic_sets()))
	var detail: String = r["S15"]["detail"]
	assert_eq(r["S15"]["status"], "FAIL", "S15 fails: %s" % detail)
	for part: String in ["warm shape", "navy #2B2D42 samples", "swimmer kinds", "swimmer alpha", "clear band",
			"near coral_fan has no art in the build"]:
		assert_true(detail.contains(part), "S15 names: %s" % part)
	assert_true(not detail.contains("far"), "SOU-260: no far-layer rule")
	_remove_scene()
	return true


## P9 (SOU-260): each scene picture is opaque, 2:3 and at most skin_theme_svg_kb_max KB; the 11 together at most
## skin_theme_total_kb_max KB.
func test_p9_scene_pictures_sizes() -> bool:
	var total: Dictionary = _checker().check_picture_total(_checker().scene_folders())
	assert_eq(_checker().scene_folders().size(), 11, "standard, 8 tiers and 2 themes")
	assert_eq(total["status"], "PASS", "the shipped pictures: %s" % total["detail"])
	var bad: Image = Image.create_empty(1000, 1000, false, Image.FORMAT_RGBA8)
	bad.fill(Color(0.2, 0.5, 0.8, 0.5))
	_write_picture(bad)
	var errors: String = _checker().picture_errors(SCENE_DIR)
	assert_true(errors.contains("not opaque"), "a see-through picture fails: %s" % errors)
	assert_true(errors.contains("not 2:3"), "a square picture fails: %s" % errors)
	var over: Dictionary = _checker().check_picture_total({"a": SCENE_DIR, "b": "res://assets/pool_bg/standard/"})
	assert_eq(over["status"], "FAIL", "a bad picture fails the P9 row")
	_remove_scene()
	return true


func test_s15_theme_rows_from_the_data() -> bool:
	var root: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skins.json"))
	for entry: Variant in root["items"]:
		var item: Dictionary = entry
		if item["category"] == "pool_theme" and item.get("scene") != null:
			var row: Dictionary = CheckSkin.Checker.scene_row_from_theme(item["scene"])
			assert_true(row["valid"], "%s row reads" % item["id"])
			assert_eq(row["swimmer_kinds"], (item["scene"]["swimmers"] as Array).size(), "%s swimmer kinds" % item["id"])
	var bad: Dictionary = CheckSkin.Checker.scene_row_from_theme({"tint": {"near": "pink"}})
	assert_true(not bad["valid"], "a malformed tint row is not valid")
	return true


# -------------------------------------------------------------------------------------- S17, S18, S19

func _texture(side: int, alpha: float, radius: float) -> Image:
	var img: Image = Image.create(side, side, false, Image.FORMAT_RGBA8)
	var c: Vector2 = Vector2(side, side) * 0.5
	for y: int in side:
		for x: int in side:
			if Vector2(x + 0.5, y + 0.5).distance_to(c) <= radius:
				img.set_pixel(x, y, Color(1, 1, 1, alpha))
	return img


func _effect(extra: Dictionary = {}) -> Dictionary:
	var item: Dictionary = {
		"id": "fx_test", "category": "merge_effect", "name": "Test", "sold_for": "coins", "price": 100, "wave": 1,
		"art": "assets/skins/fx/fx_test/", "tints": ["#4FC3F7", "#B388FF"],
		"fx": {"motion": "burst_twinkle", "count": 14, "lifetime_s": 0.9, "size_px": [36, 48], "speed": 20},
	}
	item.merge(extra, true)
	return item


## The fx block of `_effect` with `changes`.
func _fx(changes: Dictionary) -> Dictionary:
	var fx: Dictionary = (_effect()["fx"] as Dictionary).duplicate()
	fx.merge(changes, true)
	return {"fx": fx}


func test_s17_s18_s19_a_small_soft_texture_passes() -> bool:
	var r: Dictionary = _by_check(_checker().check_effect(_effect(), [_texture(32, 0.8, 6.0)]))
	for check: String in ["S17", "S18", "S19"]:
		assert_eq(r[check]["status"], "PASS", "%s: %s" % [check, r[check]["detail"]])
	assert_true(r["S17"]["detail"].contains("burst_twinkle") and r["S17"]["detail"].contains("reach"), "S17 reports the profile: %s" % r["S17"]["detail"])
	return true


func test_s17_fails_a_big_texture_and_a_peak_area_over_six_classics() -> bool:
	# Twice the file limit in balance.json, whatever that limit is (64, or 128 after SOU-221).
	var over: int = Balance.load_default().get_int("skin_particle_texture_max_px") * 2
	var big: Dictionary = _by_check(_checker().check_effect(_effect(), [_texture(over, 0.8, 20.0)]))
	assert_eq(big["S17"]["status"], "FAIL", "S17 fails a %d px texture: %s" % [over, big["S17"]["detail"]])
	# 20 nearly full discs of 60 to 64 px, pulsing to 1.2 times: far over 6 x Classic's 12 bubbles.
	var crowd: Dictionary = _by_check(_checker().check_effect(_effect(_fx({"count": 20, "size_px": [60, 64]})),
		[_texture(64, 0.85, 32.0)]))
	assert_eq(crowd["S17"]["status"], "FAIL", "S17 fails the peak area: %s" % crowd["S17"]["detail"])
	assert_true(crowd["S17"]["detail"].contains("peak drawn area"), "S17 names the peak area")
	# The same textures, few and small: within the limit (the area is the profile's, not one texture's).
	var few: Dictionary = _by_check(_checker().check_effect(_effect(_fx({"count": 6, "size_px": [24, 30]})),
		[_texture(64, 0.85, 32.0)]))
	assert_eq(few["S17"]["status"], "PASS", "S17 passes a small profile: %s" % few["S17"]["detail"])
	return true


func test_s17_fails_each_fx_limit() -> bool:
	var cases: Dictionary = {
		"count": {"count": 21}, "lifetime_s": {"lifetime_s": 1.5}, "size_px": {"size_px": [16, 40]},
		"motion": {"motion": "zigzag"}, "reach": {"speed": 30, "lifetime_s": 1.2},
	}
	for label: String in cases:
		var r: Dictionary = _by_check(_checker().check_effect(_effect(_fx(cases[label])), [_texture(32, 0.8, 6.0)]))
		assert_eq(r["S17"]["status"], "FAIL", "S17 fails %s: %s" % [label, r["S17"]["detail"]])
		assert_true(r["S17"]["detail"].contains(label), "S17 names %s: %s" % [label, r["S17"]["detail"]])
	var none: Dictionary = _effect()
	none.erase("fx")
	var r: Dictionary = _by_check(_checker().check_effect(none, [_texture(32, 0.8, 6.0)]))
	assert_eq(r["S17"]["status"], "FAIL", "S17 fails an effect with no fx block: %s" % r["S17"]["detail"])
	var classic: Dictionary = {"id": "fx_classic", "category": "merge_effect", "name": "Classic", "sold_for": "default",
		"price": 0, "wave": 1, "art": "", "fx": _effect()["fx"]}
	var c: Dictionary = _by_check(_checker().check_effect(classic))
	assert_eq(c["S17"]["status"], "FAIL", "S17 fails Classic with an fx block (E1): %s" % c["S17"]["detail"])
	return true


func test_s17_fails_an_effect_not_distinct_from_another_or_classic_e7() -> bool:
	var other: Dictionary = _effect({"id": "fx_other"})
	var same_motion: Dictionary = _by_check(_checker().check_effect(_effect(_fx({"count": 9})), [_texture(32, 0.8, 6.0)],
		[other]))
	assert_eq(same_motion["S17"]["status"], "FAIL", "S17 fails a shared motion: %s" % same_motion["S17"]["detail"])
	assert_true(same_motion["S17"]["detail"].contains("also fx_other's"), "names the other effect")
	other["fx"] = {"motion": "rise_float", "count": 14, "lifetime_s": 0.9, "size_px": [36, 48], "speed": 10}
	var same_numbers: Dictionary = _by_check(_checker().check_effect(_effect(), [_texture(32, 0.8, 6.0)], [other]))
	assert_eq(same_numbers["S17"]["status"], "FAIL", "S17 fails the same count and lifetime: %s" % same_numbers["S17"]["detail"])
	var like_classic: Dictionary = _by_check(_checker().check_effect(_effect(_fx({"count": 12, "lifetime_s": 0.6})),
		[_texture(32, 0.8, 6.0)]))
	assert_eq(like_classic["S17"]["status"], "FAIL", "S17 fails Classic's count and lifetime: %s" % like_classic["S17"]["detail"])
	other["fx"] = {"motion": "rise_float", "count": 10, "lifetime_s": 1.2, "size_px": [30, 44], "speed": 10}
	var distinct: Dictionary = _by_check(_checker().check_effect(_effect(), [_texture(32, 0.8, 6.0)], [other, _effect()]))
	assert_eq(distinct["S17"]["status"], "PASS", "a distinct effect passes (itself in the list is skipped): %s" % distinct["S17"]["detail"])
	return true


func test_s17_first_frame_on_classics_ring_e5() -> bool:
	for motion: String in Effects.MOTIONS:
		var profile: Effects.FxProfile = Effects.FxProfile.from_data(_fx({"motion": motion, "speed": 10})["fx"],
			Balance.load_default().values["skin_fx_motion_params"])
		assert_eq(CheckSkin.Checker.first_frame_errors(profile), "", "%s: every particle on the ring at full alpha" % motion)
	return true


func test_s17_s19_fail_a_field_that_could_change_a_number() -> bool:
	var r: Dictionary = _by_check(_checker().check_effect(_effect({"merge_particles": 30, "reduce_motion": "sparkle"}),
		[_texture(32, 0.8, 6.0)]))
	assert_eq(r["S17"]["status"], "FAIL", "S17 fails: %s" % r["S17"]["detail"])
	assert_eq(r["S19"]["status"], "FAIL", "S19 fails: %s" % r["S19"]["detail"])
	return true


func test_s18_fails_a_signal_tint_and_a_flash() -> bool:
	var red: Dictionary = _by_check(_checker().check_effect(_effect({"tints": ["#FF5C5C"]}), [_texture(32, 0.8, 6.0)]))
	assert_eq(red["S18"]["status"], "FAIL", "S18 fails the limit-line red: %s" % red["S18"]["detail"])
	var wash: Dictionary = _by_check(_checker().check_effect(_effect({"tints": ["#D8F06A"]}), [_texture(32, 0.8, 6.0)]))
	assert_eq(wash["S18"]["status"], "FAIL", "S18 fails the bloom wash: %s" % wash["S18"]["detail"])
	var flash: Dictionary = _by_check(_checker().check_effect(_effect(), [_texture(32, 1.0, 6.0)]))
	assert_eq(flash["S18"]["status"], "FAIL", "S18 fails alpha 1.0: %s" % flash["S18"]["detail"])
	return true


func test_an_effect_whose_art_is_not_in_the_build_is_skipped_not_passed() -> bool:
	var r: Dictionary = _by_check(_checker().check_effect(_effect({"art": "assets/skins/fx/does_not_exist/"})))
	assert_eq(r["S17"]["status"], "SKIP", "S17 SKIP")
	assert_eq(r["S18"]["status"], "SKIP", "S18 SKIP")
	return true
