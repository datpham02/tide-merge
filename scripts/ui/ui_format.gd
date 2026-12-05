class_name UiFormat
extends RefCounted
## Text helpers shared by the screens.


## 12480 -> "12 480" (a space groups the thousands, as in the style-sheet mock).
static func score(value: int) -> String:
	var digits: String = str(absi(value))
	var out: String = ""
	var count: int = 0
	for i: int in range(digits.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = " " + out
		out = digits[i] + out
		count += 1
	return ("-" if value < 0 else "") + out


## The HUD's short form (Board decision 2026-12-05), never more than 6 characters,
## truncated and never rounded up, with a comma as the decimal mark:
## below 100 000 the full number (`score`); then 123,4K; 1,23M, 12,3M, 123M; and
## the same with B. Game Over and the menu keep `score`.
@warning_ignore("integer_division")
static func score_compact(value: int) -> String:
	if value < 100000:
		return score(value)
	var capped: int = mini(value, 999999999999)
	if capped < 1000000:
		return "%d,%dK" % [capped / 1000, (capped % 1000) / 100]
	var unit: int = 1000000 if capped < 1000000000 else 1000000000
	var suffix: String = "M" if unit == 1000000 else "B"
	var whole: int = capped / unit
	var rest: int = capped % unit
	if whole >= 100:
		return "%d%s" % [whole, suffix]
	if whole >= 10:
		return "%d,%d%s" % [whole, rest * 10 / unit, suffix]
	return "%d,%02d%s" % [whole, rest * 100 / unit, suffix]
