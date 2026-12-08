extends RefCounted
## 기본 3×3 보드의 초기 상태, 착수 방법, 대국 결과를 정의한다.

# enum은 칸과 결과를 이름 있는 정수로 표현한다.
enum Cell { EMPTY, X, O, BLOCKED }
enum Result { IN_PROGRESS, X_WON, O_WON, DRAW }

# 수정 주의. 보드 크기, 화면 열 수, WINNING_LINES의 칸 번호가 서로 맞아야 한다.
const BOARD_COLUMNS := 3
const BOARD_CELL_COUNT := BOARD_COLUMNS * BOARD_COLUMNS
# 번호는 위에서 아래로, 각 줄에서 왼쪽부터 0~8을 사용한다.
const WINNING_LINES := [
	[0, 1, 2], [3, 4, 5], [6, 7, 8], # 가로
	[0, 3, 6], [1, 4, 7], [2, 5, 8], # 세로
	[0, 4, 8], [2, 4, 6], # 대각선
]


# 스테이지를 시작하거나 재시작할 때 호출한다. 변형 규칙에서 초기 배치를 바꿀 수 있다.
func create_board() -> Array[int]:
	var board: Array[int] = []
	board.resize(BOARD_CELL_COUNT)
	board.fill(Cell.EMPTY)
	return board


# 배열 범위를 먼저 확인한 뒤, 해당 칸이 비었는지 검사한다.
func can_play(board: Array[int], index: int) -> bool:
	return index >= 0 and index < board.size() and board[index] == Cell.EMPTY


func get_legal_moves(board: Array[int]) -> Array[int]:
	var moves: Array[int] = []
	for index in board.size():
		if can_play(board, index):
			moves.append(index)
	return moves


# GameSession이 can_play()로 확인한 다음 호출한다. 전달받은 보드에 돌을 기록한다.
# 봇의 가상 착수도 이 함수를 쓰므로 전달받은 보드 안에서만 상태를 바꾼다.
func apply_move(board: Array[int], index: int, player: Cell) -> void:
	board[index] = player


func get_winning_lines() -> Array:
	return WINNING_LINES


# 결과 연출도 승패 판정과 같은 규칙으로 실제 완성된 줄을 찾는다.
func get_completed_lines(board: Array[int], player: Cell) -> Array:
	var completed: Array = []
	if player != Cell.X and player != Cell.O:
		return completed
	for line in get_winning_lines():
		if _get_line_mark(board, line) == player:
			completed.append(line)
	return completed


func _get_line_mark(board: Array[int], line: Array) -> int:
	if line.is_empty():
		return Cell.EMPTY
	var mark := board[line[0]]
	if mark != Cell.X and mark != Cell.O:
		return Cell.EMPTY
	for index in line:
		if board[index] != mark:
			return Cell.EMPTY
	return mark


func get_win_result(player: Cell) -> Result:
	return Result.X_WON if player == Cell.X else Result.O_WON


func get_opponent(player: Cell) -> Cell:
	return Cell.O if player == Cell.X else Cell.X


# 봇의 위치 점수에 쓰는 기본값이다. 보드 모양이 달라지는 규칙에서 재정의할 수 있다.
func get_position_value(index: int) -> int:
	if index == 4:
		return 2
	if index in [0, 2, 6, 8]:
		return 1
	return 0


# 착수 직후 호출한다. 마지막 빈칸에서 이길 수도 있으므로 승리를 먼저 검사한다.
func evaluate(board: Array[int]) -> Result:
	for line in get_winning_lines():
		match _get_line_mark(board, line):
			Cell.X:
				return Result.X_WON
			Cell.O:
				return Result.O_WON

	if not get_legal_moves(board).is_empty():
		return Result.IN_PROGRESS
	return Result.DRAW
