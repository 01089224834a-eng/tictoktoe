extends "res://game/classic_rules.gd"

const CENTER_INDEX := 4


func create_board() -> Array[int]:
	var board := super.create_board()
	board[CENTER_INDEX] = Cell.BLOCKED
	return board
