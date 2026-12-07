extends "res://game/classic_rules.gd"
## 가운데 칸을 미리 막는 2스테이지 규칙이다.

# 3×3 보드에서 0부터 세면 가운데 칸은 4번이다.
const CENTER_INDEX := 4


# 스테이지 시작과 재시작 때 super로 기본 보드를 만든 뒤 가운데만 바꾼다.
func create_board() -> Array[int]:
	var board := super.create_board()
	board[CENTER_INDEX] = Cell.BLOCKED
	return board
