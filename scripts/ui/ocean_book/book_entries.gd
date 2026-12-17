class_name BookEntries
extends RefCounted
## The words of the Ocean Book (m2-design.md 4.2 and 4.5): the 11 names, the one
## friendly fact of each (exact text), and the small formatting helpers of a page
## (size line, first-reached date, count, the hint of a locked page). Index 0 is
## size 1 (plankton). No scene, no state.

const LOCKED_NAME: String = "???"
const KEEP_MERGING: String = "Keep merging!"

const NAMES: PackedStringArray = [
	"Plankton", "Shrimp", "Crab", "Clownfish", "Puffer", "Turtle",
	"Octopus", "Dolphin", "Shark", "Whale", "Blue whale",
]

const FACTS: PackedStringArray = [
	"Plankton are tiny drifters, and the ocean's food starts with them.",
	"Shrimp flick their tails to zip backwards.",
	"Crabs walk sideways, and they are very good at it.",
	"Clownfish hide in anemones that would sting other fish.",
	"A startled puffer gulps water and puffs up like a ball.",
	"A resting sea turtle can hold its breath for hours.",
	"An octopus has three hearts and eight clever arms.",
	"Each dolphin has its own whistle, a bit like a name.",
	"Sharks are older than trees, and most are shy of people.",
	"A whale's song can travel for many miles underwater.",
	"The blue whale is the biggest animal that has ever lived.",
]

## Plural of each name for the hint "Merge two Turtles." (some are the same).
const PLURALS: PackedStringArray = [
	"Plankton", "Shrimp", "Crabs", "Clownfish", "Puffers", "Turtles",
	"Octopuses", "Dolphins", "Sharks", "Whales", "Blue whales",
]

const MONTHS: PackedStringArray = [
	"Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
]


static func count() -> int:
	return NAMES.size()


static func has(size: int) -> bool:
	return size >= 1 and size <= NAMES.size()


## The creature's name; "" for a size outside the book.
static func creature_name(size: int) -> String:
	return NAMES[size - 1] if has(size) else ""


## The name a card or page shows: the name, or "???" while locked.
static func shown_name(size: int, unlocked: bool) -> String:
	return creature_name(size) if unlocked else LOCKED_NAME


static func fact(size: int) -> String:
	return FACTS[size - 1] if has(size) else ""


## "Size 7 of 11": always shown, it tells where the creature is in the chain.
static func size_text(size: int) -> String:
	return "Size %d of %d" % [size, NAMES.size()]


## The line of a locked page: "Merge two Turtles." when the previous creature is
## unlocked, else "Keep merging!" (also for plankton, which has no previous one).
static func hint(size: int, previous_unlocked: bool) -> String:
	if size <= 1 or not has(size) or not previous_unlocked:
		return KEEP_MERGING
	return "Merge two %s." % PLURALS[size - 2]


## "5 Dec 2026" from the saved ISO local date "2026-12-05". The month and the
## order are fixed English text until localisation exists (m2-design.md 16, item 3);
## "" when the date cannot be read.
static func date_text(iso_date: String) -> String:
	var parts: PackedStringArray = iso_date.split("-")
	if parts.size() != 3 or not parts[0].is_valid_int() or not parts[1].is_valid_int() or not parts[2].is_valid_int():
		return ""
	var month: int = parts[1].to_int()
	if month < 1 or month > 12:
		return ""
	return "%d %s %d" % [parts[2].to_int(), MONTHS[month - 1], parts[0].to_int()]


static func first_reached_text(iso_date: String) -> String:
	var shown: String = date_text(iso_date)
	return "First reached: %s" % shown if not shown.is_empty() else "First reached"


## "Made 23 times" ("Made 1 time").
static func made_text(times: int) -> String:
	return "Made %s" % times_text(times)


## The value of the page's "Made" tile: "23 times" ("1 time").
static func times_text(times: int) -> String:
	return "%s %s" % [UiFormat.score(times), "time" if times == 1 else "times"]


## The size group of an entry (phase2-design.md 5.1), derived from its number and never
## saved: 0 Small (sizes 1 to 4), 1 Medium (5 to 7), 2 Big (8, 9), 3 Giant (10, 11);
## -1 outside the book.
static func group_of(size: int) -> int:
	if not has(size):
		return -1
	if size <= 4:
		return 0
	if size <= 7:
		return 1
	if size <= 9:
		return 2
	return 3


const GROUP_NAMES: PackedStringArray = ["Small", "Medium", "Big", "Giant"]


## "Small", "Medium", "Big" or "Giant"; "" outside the book.
static func group_name(size: int) -> String:
	var group: int = group_of(size)
	return GROUP_NAMES[group] if group >= 0 else ""
