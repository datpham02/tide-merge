class_name SkinTextures
extends RefCounted
## The one route the screens use to draw a creature in the equipped creature
## set (m6-design.md 7.2, task M6-10): the menu creatures, the Ocean Book, the
## aquarium residents, the goal pills, the start and result cards and Game
## Over. A screen asks for the textures when it opens (AC-13: the equipped set
## is read at game start and when the menu, the Book and the aquarium open),
## never while it is shown. A missing set file falls back to Classic's inside
## `CreatureTextures` (C9), so a build without a set's art draws Classic.


## The textures of the equipped creature set of `store`; with no store, of the
## saved progress file (the test stand-in under the test runner).
static func equipped(store: ProgressStore = null) -> CreatureTextures:
	if store != null:
		return Skins.new(store).creature_textures()
	return Skins.from_saved_progress().creature_textures()
