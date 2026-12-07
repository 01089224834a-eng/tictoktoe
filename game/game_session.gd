extends RefCounted
## 한 번 실행한 게임의 보드, 차례, 결과, 스테이지 해금 상태를 관리한다.

const Rules = preload("res://game/classic_rules.gd")
const BlockedCenterRules = preload("res://game/blocked_center_rules.gd")

# 배열은 0부터 시작하므로 화면에서는 current_stage에 1을 더한다.
var current_stage := 0
# 재시작할 때도 이미 열린 스테이지를 기억한다.
var highest_unlocked_stage := 0
var current_player := Rules.Cell.X
var result := Rules.Result.IN_PROGRESS

# 직접 수정 가능. 규칙을 플레이 순서대로 등록하고 첫 스테이지는 기본 규칙으로 둔다.
var _stages: Array[Rules] = [Rules.new(), BlockedCenterRules.new()]
# 현재 스테이지에서 사용하는 칸 상태를 담는다.
var _board: Array[int] = []


# GameSession.new()로 대국을 만들면 첫 보드를 준비한다.
func _init() -> void:
	restart_stage()


# 재시작 버튼이나 스테이지 이동에서 호출한다. 해당 규칙으로 보드를 새로 만든다.
func restart_stage() -> void:
	var rules := get_active_rules()
	_board = rules.create_board()
	current_player = Rules.Cell.X
	result = rules.evaluate(_board)


func get_active_rules() -> Rules:
	return _stages[current_stage]


# 봇이 가상으로 수를 둘 때 실제 대국의 보드를 직접 바꾸지 않도록 복사한다.
func get_board_snapshot() -> Array[int]:
	return _board.duplicate()


# 화면 갱신에 쓰는 읽기 함수다. 호출할 때 유효한 인덱스를 넘긴다.
func get_cell(index: int) -> int:
	return _board[index]


# 대국이 진행 중인지 확인하고, 현재 규칙에 칸의 착수 가능 여부를 묻는다.
func can_play(index: int) -> bool:
	return result == Rules.Result.IN_PROGRESS and get_active_rules().can_play(_board, index)


# 플레이어와 봇이 공통으로 호출한다. 결과에 따라 턴 또는 해금을 갱신한다.
func play_move(index: int) -> bool:
	if not can_play(index):
		return false

	var rules := get_active_rules()
	rules.apply_move(_board, index, current_player)
	result = rules.evaluate(_board)
	if result == Rules.Result.IN_PROGRESS:
		current_player = rules.get_opponent(current_player)
	elif has_next_stage() and (result == Rules.Result.X_WON or result == Rules.Result.DRAW):
		# maxi는 재도전에서 이전에 기록한 해금 범위가 줄지 않도록 큰 값을 고른다.
		highest_unlocked_stage = maxi(highest_unlocked_stage, current_stage + 1)
	return true


# 미리 표시한 칸과 실제로 등록된 규칙을 구분할 때 사용한다.
func get_stage_count() -> int:
	return _stages.size()


func is_stage_unlocked(index: int) -> bool:
	return index >= 0 and index < get_stage_count() and index <= highest_unlocked_stage


# 스테이지 맵과 다음 스테이지 버튼에서 공통으로 해금을 확인하고 새 보드를 준비한다.
func start_stage(index: int) -> bool:
	if not is_stage_unlocked(index):
		return false
	current_stage = index
	restart_stage()
	return true


# 다음 규칙이 목록에 있는지는 버튼 표시 여부에 사용한다.
func has_next_stage() -> bool:
	return current_stage + 1 < get_stage_count()


# 다음 단계가 있고 해금도 됐는지는 버튼 활성화와 이동 가능 여부에 사용한다.
func can_advance() -> bool:
	return is_stage_unlocked(current_stage + 1)


# 다음 스테이지 버튼을 누르면 잠금을 확인한 뒤 새 스테이지를 시작한다.
func advance() -> bool:
	return start_stage(current_stage + 1)
