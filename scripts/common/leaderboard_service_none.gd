class_name LeaderboardServiceNone
extends LeaderboardService
## The leaderboard of every build that has none (m4-design.md 5.6): any
## non-debug build without the Play Games plugin (a desktop release build, an
## Android release build whose plugin is missing). Never available, so the menu
## draws no leaderboard button and the Ranking screen cannot be opened; every
## call does nothing and no signal is ever emitted (`load_scores` gives an id
## but never answers, AC-75).


func kind() -> String:
	return LeaderboardService.KIND_NONE


func is_available() -> bool:
	return false


func start() -> void:
	pass


func sign_in() -> void:
	pass


func is_signed_in() -> bool:
	return false


func submit(_board: String, _value: int) -> void:
	pass


func load_scores(_board: String, _window: String, _max_rows: int) -> int:
	return next_request_id()


func show_leaderboards() -> void:
	pass
