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
