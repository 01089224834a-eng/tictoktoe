extends Control
## 버튼 입력을 대국에 전달하고, 대국 상태를 화면에 표시한다.

const Rules = preload("res://game/classic_rules.gd")
const BoardMark = preload("res://game/board_mark.gd")
const BotStrategy = preload("res://game/bots/bot_strategy.gd")
const DEFAULT_BOT = preload("res://game/bots/normal_bot.tres")
const PLAYER_MARK := Rules.Cell.X
const BOT_MARK := Rules.Cell.O

@export_category("화면 연결")
## 대국에서 스테이지 맵으로 돌아갈 때 사용하는 씬 경로다.
@export_file("*.tscn") var stage_map_path := "res://stage/stage_map.tscn"

@export_category("봇 설정")
## 대국에서 사용할 봇 리소스다. 지금은 Normal만 제공한다.
@export var bot_strategy: BotStrategy = DEFAULT_BOT

@export_group("생각 시간")
## 봇 차례가 시작된 뒤 가능한 가장 짧은 대기 시간이다. 단위는 초다.
@export_range(0.4, 1.0, 0.05, "suffix:s") var minimum_bot_delay := 0.4
## 봇 차례가 시작된 뒤 가능한 가장 긴 대기 시간이다. 단위는 초다.
@export_range(0.4, 1.0, 0.05, "suffix:s") var maximum_bot_delay := 1.0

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

# 버튼 배열의 순서는 규칙 스크립트의 보드 인덱스와 같다.
var _cell_buttons: Array[Button] = []
var _random := RandomNumberGenerator.new()

# @onready는 씬의 자식 노드가 준비된 뒤 참조를 가져온다. 노드 이름을 바꾸면 경로도 맞춘다.
@onready var _session := StageProgress.session
@onready var _bot_timer: Timer = $BotTurnTimer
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
	_update_turn()


# 버튼을 직접 눌렀을 때는 X 차례에만 세션에 착수를 전달한다.
func _on_cell_pressed(index: int) -> void:
	if _session.current_player == PLAYER_MARK and _session.play_move(index):
		_update_turn()


func _on_restart_pressed() -> void:
	_bot_timer.stop()
	_session.restart_stage()
	_update_turn()


func _on_next_pressed() -> void:
	if _session.advance():
		_bot_timer.stop()
		_update_turn()


func _on_stage_map_pressed() -> void:
	var change_result := get_tree().change_scene_to_file(stage_map_path)
	if change_result != OK:
		push_error("스테이지 맵으로 돌아갈 수 없습니다. (%s)" % error_string(change_result))


# Timer는 한 번만 울린다. 이 씬이 닫히면 Timer도 함께 제거된다.
func _update_turn() -> void:
	_refresh_ui()
	if _is_bot_turn() and _bot_timer.is_stopped():
		var lower := minf(minimum_bot_delay, maximum_bot_delay)
		var upper := maxf(minimum_bot_delay, maximum_bot_delay)
		_bot_timer.start(_random.randf_range(lower, upper))


func _is_bot_turn() -> bool:
	return _session.result == Rules.Result.IN_PROGRESS and _session.current_player == BOT_MARK


# 대기가 끝나면 차례를 다시 확인하고, 플레이어와 같은 함수로 선택한 칸에 둔다.
func _on_bot_turn_timer_timeout() -> void:
	if not _is_bot_turn():
		return
	var strategy := bot_strategy if bot_strategy != null else DEFAULT_BOT
	var move := strategy.choose_move(_session.get_active_rules(), _session.get_board_snapshot(), BOT_MARK, _random)
	if move != BotStrategy.NO_MOVE and _session.play_move(move):
		_update_turn()


# 시작, 착수, 재시작, 스테이지 이동 후 기존 버튼에 대국 상태를 반영한다.
func _refresh_ui() -> void:
	_stage_label.text = "스테이지 %d" % (_session.current_stage + 1)
	var players_turn := _session.current_player == PLAYER_MARK
	for index in range(_cell_buttons.size()):
		var button := _cell_buttons[index]
		var mark_text := _get_cell_text(_session.get_cell(index))
		var mark := button.get_node_or_null("Mark") as BoardMark
		# 그림을 지원하지 않는 셀이나 사용자 지정 문자는 버튼의 텍스트를 사용한다.
		var shows_symbol := mark != null and mark.show_symbol(mark_text)
		button.text = "" if shows_symbol else mark_text
		if mark != null:
			button.accessibility_name = mark_text if shows_symbol else ""
		button.disabled = not players_turn or not _session.can_play(index)

	match _session.result:
		Rules.Result.X_WON:
			_status_label.text = "%s 승리" % x_mark
		Rules.Result.O_WON:
			_status_label.text = "%s 승리" % o_mark
		Rules.Result.DRAW:
			_status_label.text = "무승부"
		Rules.Result.IN_PROGRESS:
			_status_label.text = "%s 차례" % x_mark if players_turn else "봇 생각 중… (%s)" % o_mark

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
