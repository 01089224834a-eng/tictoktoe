extends RefCounted

enum Cell { EMPTY, X, O, BLOCKED }
enum Result { IN_PROGRESS, X_WON, O_WON, DRAW }

const BOARD_COLUMNS := 3
const BOARD_CELL_COUNT := BOARD_COLUMNS * BOARD_COLUMNS
const WINNING_LINES := [
	[0, 1, 2], [3, 4, 5], [6, 7, 8], # 가로
	[0, 3, 6], [1, 4, 7], [2, 5, 8], # 세로
	[0, 4, 8], [2, 4, 6], # 대각선
]


func create_board() -> Array[int]:
	var board: Array[int] = []
	board.resize(BOARD_CELL_COUNT)
	board.fill(Cell.EMPTY)
	return board


func can_play(board: Array[int], index: int) -> bool:
	return index >= 0 and index < board.size() and board[index] == Cell.EMPTY


func apply_move(board: Array[int], index: int, player: Cell) -> void:
	board[index] = player


func evaluate(board: Array[int]) -> Result:
	for line in WINNING_LINES:
		var mark: int = board[line[0]]
		if mark == board[line[1]] and mark == board[line[2]]:
			if mark == Cell.X:
				return Result.X_WON
			if mark == Cell.O:
				return Result.O_WON

	if board.has(Cell.EMPTY):
		return Result.IN_PROGRESS
	return Result.DRAW
