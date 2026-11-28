extends RefCounted

const Rules = preload("res://game/classic_rules.gd")
const BlockedCenterRules = preload("res://game/blocked_center_rules.gd")

var current_stage := 0
var highest_unlocked_stage := 0
var current_player := Rules.Cell.X
var result := Rules.Result.IN_PROGRESS

var _stages: Array[Rules] = [Rules.new(), BlockedCenterRules.new()]
var _board: Array[int] = []


func _init() -> void:
	restart_stage()


func restart_stage() -> void:
	_board = _stages[current_stage].create_board()
	current_player = Rules.Cell.X
	result = Rules.Result.IN_PROGRESS


func get_cell(index: int) -> int:
	return _board[index]


func can_play(index: int) -> bool:
	return result == Rules.Result.IN_PROGRESS and _stages[current_stage].can_play(_board, index)


func play_move(index: int) -> bool:
	if not can_play(index):
		return false

	var rules := _stages[current_stage]
	rules.apply_move(_board, index, current_player)
	result = rules.evaluate(_board)
	# 마지막 칸에서도 승리 판정을 마친 뒤에 턴을 넘긴다.
	if result == Rules.Result.IN_PROGRESS:
		current_player = Rules.Cell.O if current_player == Rules.Cell.X else Rules.Cell.X
	elif has_next_stage() and (result == Rules.Result.X_WON or result == Rules.Result.DRAW):
		highest_unlocked_stage = maxi(highest_unlocked_stage, current_stage + 1)
	return true


func has_next_stage() -> bool:
	return current_stage + 1 < _stages.size()


func can_advance() -> bool:
	return has_next_stage() and current_stage < highest_unlocked_stage



func advance() -> bool:
	if not can_advance():
		return false
	current_stage += 1
	restart_stage()
	return true
