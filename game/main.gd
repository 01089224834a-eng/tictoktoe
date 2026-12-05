extends Control
## 버튼 입력을 대국에 전달하고, 대국 상태를 화면에 표시한다.

const Rules = preload("res://game/classic_rules.gd")
const GameSession = preload("res://game/game_session.gd")
const BoardMark = preload("res://game/board_mark.gd")

@export_category("게임판 표시")
@export_group("셀 씬")
## 버튼 하나의 원본 씬. 다른 씬을 연결할 때도 루트 노드는 Button이어야 한다.
@export var cell_scene: PackedScene

@export_group("칸 표시 문자")
## X가 놓인 칸, 차례, 승리 결과에 표시할 문자. 기본값은 칸에서 둥근 기호로 그린다.
@export var x_mark: String = "X"
## O가 놓인 칸, 차례, 승리 결과에 표시할 문자. 기본값은 칸에서 둥근 기호로 그린다.
@export var o_mark: String = "O"
## 규칙상 돌을 놓을 수 없는 칸에 표시할 문자.
@export var blocked_mark: String = "#"

var _session := GameSession.new()
# 버튼 배열의 순서는 규칙 스크립트의 보드 인덱스와 같다.
var _cell_buttons: Array[Button] = []

# @onready는 씬의 자식 노드가 준비된 뒤 참조를 가져온다. 노드 이름을 바꾸면 경로도 맞춘다.
@onready var _stage_label: Label = $Center/Content/StageLabel
@onready var _status_label: Label = $Center/Content/StatusLabel
@onready var _board_grid: GridContainer = $Center/Content/Board
@onready var _restart_button: Button = $Center/Content/RestartButton
@onready var _next_button: Button = $Center/Content/NextButton


# 메인 씬이 준비되면 셀을 한 번 만들고 버튼 신호를 연결한다.
func _ready() -> void:
	if cell_scene == null or not cell_scene.can_instantiate():
		push_error("Main 노드의 인스펙터에서 셀 씬을 연결해 주세요.")
		return

	# 표시 열 수는 보드의 인덱스 및 승리 조합과 짝을 이룬다.
	_board_grid.columns = Rules.BOARD_COLUMNS
	for index in range(Rules.BOARD_CELL_COUNT):
		var cell := cell_scene.instantiate()
		if not cell is Button:
			cell.free()
			push_error("셀 씬의 루트 노드는 Button이어야 합니다.")
			return
		var button := cell as Button
		# pressed는 인수를 보내지 않는다. bind로 이 버튼의 칸 번호를 연결한다.
		button.pressed.connect(_on_cell_pressed.bind(index))
		_board_grid.add_child(button)
		_cell_buttons.append(button)
	_restart_button.pressed.connect(_on_restart_pressed)
	_next_button.pressed.connect(_on_next_pressed)
	_refresh_ui()


# 클릭한 칸에 착수할 수 있었을 때만 화면을 갱신한다.
func _on_cell_pressed(index: int) -> void:
	if _session.play_move(index):
		_refresh_ui()


func _on_restart_pressed() -> void:
	_session.restart_stage()
	_refresh_ui()


func _on_next_pressed() -> void:
	if _session.advance():
		_refresh_ui()


# 시작, 착수, 재시작, 스테이지 이동 후 기존 버튼에 대국 상태를 반영한다.
func _refresh_ui() -> void:
	_stage_label.text = "스테이지 %d" % (_session.current_stage + 1)
	for index in range(_cell_buttons.size()):
		var button := _cell_buttons[index]
		var mark_text := _get_cell_text(_session.get_cell(index))
		var mark := button.get_node_or_null("Mark") as BoardMark
		# 그림을 지원하지 않는 셀이나 사용자 지정 문자는 버튼의 텍스트를 사용한다.
		var shows_symbol := mark != null and mark.show_symbol(mark_text)
		button.text = "" if shows_symbol else mark_text
		if mark != null:
			button.accessibility_name = mark_text if shows_symbol else ""
		button.disabled = not _session.can_play(index)

	match _session.result:
		Rules.Result.X_WON:
			_status_label.text = "%s 승리" % x_mark
		Rules.Result.O_WON:
			_status_label.text = "%s 승리" % o_mark
		Rules.Result.DRAW:
			_status_label.text = "무승부"
		Rules.Result.IN_PROGRESS:
			_status_label.text = "%s 차례" % _get_cell_text(_session.current_player)

	_next_button.visible = _session.has_next_stage()
	_next_button.disabled = not _session.can_advance()


# 칸 상태를 표시 문자로 바꾼다. 판정에는 Cell 값이 사용된다.
func _get_cell_text(cell: int) -> String:
	match cell:
		Rules.Cell.X:
			return x_mark
		Rules.Cell.O:
			return o_mark
		Rules.Cell.BLOCKED:
			return blocked_mark
	return ""
