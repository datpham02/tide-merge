class_name SpecialPieces
extends RefCounted
## The special pieces of m2-design.md section 5: the Buoy, the Pearl and the
## Jellyfish. Pure definitions, no nodes: the code of each kind, its art, its
## radius and its chance (all read from `data/balance.json`, group `specials`),
## and the feel numbers of section 9.1 that the data file does not carry.
##
## A special travels through the drop queue and the `GameEvents.next_changed`
## signal as a **negative code** (a creature is its size, 1 to 11, and 0 is
## "nothing"), so the queue stays a list of ints. A special piece in the pool
## has `Piece.size` 0 and `Piece.special` set to its code, so no size rule (a
## merge, the Wave sweep, the drop timer, the largest creature) ever sees it.

const NONE: int = 0
const BUOY: int = -1
const PEARL: int = -2
const JELLYFISH: int = -3
## Every kind, in the order of the roll (5.1): Buoy, then Pearl, then Jellyfish.
const KINDS: Array[int] = [BUOY, PEARL, JELLYFISH]
const IDS: Dictionary = { BUOY: "buoy", PEARL: "pearl", JELLYFISH: "jellyfish" }
const NAMES: Dictionary = { BUOY: "Buoy", PEARL: "Pearl", JELLYFISH: "Jellyfish" }

## A Buoy clips onto a creature of size 1 to this (5.2 rule 1: the droppable
## sizes, so the piece it returns can wait in the queue); a larger one makes it
## let go (rule 4).
const BUOY_MAX_LIFT_SIZE: int = 5
## A Buoy touching the pool shape counts as on the floor (rule 4) when its
## lowest point is within this many pool units of the floor; higher up it is
## a wall contact, which does nothing (it slides down).
const FLOOR_CONTACT_UNITS: float = 0.5
## A Buoy that lets go, and one whose lifted piece hops away, fades over this
## (5.2 rule 4, 9.1).
const BUOY_FADE_S: float = 0.3
## The Jellyfish sticks with one wobble (9.1: scale 1.0 to 1.15 and back, 0.2 s).
const JELLYFISH_STICK_WOBBLE: float = 1.15
const JELLYFISH_STICK_WOBBLE_S: float = 0.2
## Its warning in the last `jellyfish_warn_s` (5.4 rule 2: scale 1.0 to 1.1,
## twice a second) and the dissolve (5.4 rule 3: 0.3 s with a bubble ring).
const JELLYFISH_PULSE_SCALE: float = 1.1
const JELLYFISH_PULSE_HZ: float = 2.0
const JELLYFISH_DISSOLVE_S: float = 0.3
## The engine's warning tint (m2-design 14.1 item 3): at the peak of each pulse
## the jelly is brightened by this modulate; at rest it keeps its own colours.
const JELLYFISH_WARN_GLOW: Color = Color(1.25, 1.25, 1.25, 1.0)
## A lifted piece arcs to the Next porthole over this (9.1) while it shrinks.
const HOP_ARC_S: float = 0.3


static func is_special(code: int) -> bool:
	return code < 0 and IDS.has(code)


## "buoy", "pearl" or "jellyfish" (the art file and the balance key prefix).
static func id(code: int) -> String:
	return str(IDS.get(code, ""))


static func display_name(code: int) -> String:
	return str(NAMES.get(code, ""))


## The collider radius in pool units (`<id>_radius`).
static func radius_units(code: int, balance: Balance) -> float:
	return balance.get_float(id(code) + "_radius")


## The chance of one roll landing on this kind (`<id>_chance`).
static func chance(code: int, balance: Balance) -> float:
	return balance.get_float(id(code) + "_chance")


## The roll of 5.1: one number in [0, 1) below `buoy_chance` is a Buoy, below
## the Buoy and Pearl chances together a Pearl, below all three a Jellyfish,
## else no special (NONE).
static func kind_for_roll(roll: float, balance: Balance) -> int:
	var limit: float = 0.0
	for code: int in KINDS:
		limit += chance(code, balance)
		if roll < limit:
			return code
	return NONE


## The scale of the Jellyfish warning pulse `seconds` into its warning (1.0 at
## the start of each half-second beat, `JELLYFISH_PULSE_SCALE` at its middle).
static func pulse_scale(seconds: float) -> float:
	return 1.0 + (JELLYFISH_PULSE_SCALE - 1.0) * pulse_phase(seconds)


## 0 at rest, 1 at the peak of the pulse.
static func pulse_phase(seconds: float) -> float:
	return 0.5 - 0.5 * cos(TAU * JELLYFISH_PULSE_HZ * maxf(seconds, 0.0))
