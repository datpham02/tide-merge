class_name Revive
extends RefCounted
## Revive and +5 drops (m4-design.md 6.4 to 6.6): the rules that need no scene,
## and the link between the end screens and the game.
##
## The rules: which pieces a revive removes (every piece whose top is over the
## limit line, plus the `revive_extra_pieces` smallest remaining creatures;
## specials only when over the line), and the coins the final end of a revived
## endless game pays (the 2.1 formula on the final score minus what this game
## already paid, never below 0).
##
## The link: the game registers itself as `host` when it is ready. The Game
## Over screen and the level fail overlay never reach into the game scene;
## they ask `context()` for their Watch button, report what the button did
## (`note_offer`, `note_tap`, `settle`) and hand a granted reward to the game
## (`grant`). Every call is a no-op without a host.

static var host: Node = null


# --- Rules ----------------------------------------------------------------------

## True when the top of `piece` is above `line_height` (pool units): its centre
## height plus its radius (6.4 step 3: "whose top is over the limit line").
static func is_over_line(piece: Piece, layout: PoolLayout, line_height: float) -> bool:
	return piece.centre_height(layout) + piece.radius_units > line_height


## The pieces a revive removes, in pop order: the ones over the line (highest
## first), then the `extra` smallest remaining creatures (smallest size first;
## equal sizes, the lowest in the pool first; all of them when fewer remain).
## A special is removed only when it is over the line.
static func pieces_to_remove(pieces: Array[Piece], layout: PoolLayout, line_height: float, extra: int) -> Array[Piece]:
	var over: Array[Piece] = []
	var rest: Array[Piece] = []
	for piece: Piece in pieces:
		if is_over_line(piece, layout, line_height):
			over.append(piece)
		elif not piece.is_special():
			rest.append(piece)
	over.sort_custom(func(a: Piece, b: Piece) -> bool: return a.position.y < b.position.y)
	rest.sort_custom(func(a: Piece, b: Piece) -> bool:
		if a.size != b.size:
			return a.size < b.size
		return a.position.y > b.position.y)
	var result: Array[Piece] = []
	result.append_array(over)
	for index: int in mini(maxi(extra, 0), rest.size()):
		result.append(rest[index])
	return result


## Coins the end of a game pays now: the formula's value for the game so far
## minus what the game already paid (a revived game pays its difference).
static func coin_delta(total_for_game: int, already_paid: int) -> int:
	return maxi(total_for_game - maxi(already_paid, 0), 0)


# --- Link between the end screens and the game ------------------------------------

static func has_host() -> bool:
	return host != null and is_instance_valid(host) and host.is_inside_tree()


## The `AdOffers` context of `placement` for the end screen now up ({} without
## a game: no row then, except the chest which needs none).
static func context(placement: String) -> Dictionary:
	if not has_host() or not host.has_method("ad_context"):
		return {}
	var value: Variant = host.call("ad_context", placement)
	return value if value is Dictionary else {}


## The end screen's Watch button was drawn (the log's `ad_offers`).
static func note_offer(placement: String) -> void:
	if has_host() and host.has_method("note_ad_offer"):
		host.call("note_ad_offer", placement)


## A Watch tap started an ad (the log's `ad_taps`).
static func note_tap(placement: String) -> void:
	if has_host() and host.has_method("note_ad_tap"):
		host.call("note_ad_tap", placement)


## The end screen knows whether its row was drawn; with none drawn, the game
## writes the log line it held (the log rule of 6.4).
static func settle(drawn: bool) -> void:
	if has_host() and host.has_method("end_offer_settled"):
		host.call("end_offer_settled", drawn)


## The reward of `placement` was granted: the game revives or adds the drops.
## False when no game took it.
static func grant(placement: String) -> bool:
	if not has_host() or not host.has_method("grant_ad_reward"):
		return false
	return bool(host.call("grant_ad_reward", placement))
