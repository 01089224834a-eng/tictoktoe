extends Control
## 버튼 입력을 대국에 전달하고, 대국 상태를 화면에 표시한다.

const Rules = preload("res://game/classic_rules.gd")
const BoardMark = preload("res://game/board_mark.gd")
const BotStrategy = preload("res://game/bots/bot_strategy.gd")
const DEFAULT_BOT = preload("res://game/bots/normal_bot.tres")
const MatchCard = preload("res://game/match_card.gd")
const RoundIntro = preload("res://game/round_intro.gd")
const BoardFeedback = preload("res://game/board_feedback.gd")
const ResultPopup = preload("res://game/result_popup.gd")
const STAGE_TITLES = preload("res://stage/stage_titles.tres")
const PLAYER_MARK := Rules.Cell.X
const BOT_MARK := Rules.Cell.O

@export_category("화면 연결")
## 대국에서 스테이지 맵으로 돌아갈 때 사용하는 씬 경로다.
@export_file("*.tscn") var stage_map_path := "res://stage/stage_map.tscn"

@export_category("화면 배치")
## 큰 창과 좁은 창에서 대국 UI의 글자와 버튼 크기를 맞추는 기준 해상도다.
@export var layout_reference_size := Vector2i(440, 648)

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
var _window_reference_size: Vector2i

# @onready는 씬의 자식 노드가 준비된 뒤 참조를 가져온다. 노드 이름을 바꾸면 경로도 맞춘다.
@onready var _session := StageProgress.session
@onready var _bot_timer: Timer = $BotTurnTimer
@onready var _stage_label: Label = %StageLabel
@onready var _stage_title: Label = %StageTitle
@onready var _player_card: MatchCard = %PlayerCard
@onready var _bot_card: MatchCard = %BotCard
@onready var _board_grid: GridContainer = %Board
@onready var _restart_button: Button = %RestartButton
@onready var _next_button: Button = %NextButton
@onready var _back_button: Button = %BackButton
@onready var _round_intro: RoundIntro = %RoundIntro
@onready var _board_feedback: BoardFeedback = %BoardFeedback
@onready var _result_popup: ResultPopup = %ResultPopup
@onready var _leave_confirmation: ConfirmationDialog = %LeaveConfirmation
@onready var _leave_shade: ColorRect = %LeaveShade


# 대국 화면을 벗어나면 다른 화면에서 쓰던 창 배율 기준을 복원한다.
func _enter_tree() -> void:
	var window := get_window()
	_window_reference_size = window.content_scale_size
	window.content_scale_size = layout_reference_size


func _exit_tree() -> void:
	get_window().content_scale_size = _window_reference_size


# 메인 씬이 준비되면 셀을 한 번 만들고 버튼 신호를 연결한다.
func _ready() -> void:
	if cell_scene == null or not cell_scene.can_instantiate():
		push_error("Main 노드의 인스펙터에서 셀 씬을 연결해 주세요.")
		return

	# 표시 열 수는 보드의 인덱스 및 승리 조합과 짝을 이룬다.
	_board_grid.columns = Rules.BOARD_COLUMNS
	for index in range(_session.get_board_snapshot().size()):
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
	_board_feedback.set_cells(_cell_buttons)
	_restart_button.pressed.connect(_on_restart_pressed)
	_next_button.pressed.connect(_on_next_pressed)
	_player_card.set_mark(x_mark)
	_bot_card.set_mark(o_mark)
	var strategy := bot_strategy if bot_strategy != null else DEFAULT_BOT
	if not strategy.resource_name.is_empty():
		_bot_card.participant_name = strategy.resource_name.to_upper()
	_start_round_intro()


# 버튼을 직접 눌렀을 때는 X 차례에만 세션에 착수를 전달한다.
func _on_cell_pressed(index: int) -> void:
	if not _round_controls_locked() and _session.current_player == PLAYER_MARK and _session.play_move(index):
		_update_turn()


func _on_restart_pressed() -> void:
	if not _round_controls_locked():
		_restart_round()


func _restart_round() -> void:
	_session.restart_stage()
	_start_round_intro()


func _on_next_pressed() -> void:
	if not _round_controls_locked() and _session.advance():
		_start_round_intro()


# 확인창을 읽는 동안에는 대기 중인 봇의 남은 시간을 보존한다.
func _on_back_pressed() -> void:
	if _round_controls_locked():
		return
	_bot_timer.paused = true
	_leave_shade.show()
	_leave_confirmation.popup_centered()
	_leave_confirmation.get_cancel_button().grab_focus()


func _on_leave_canceled() -> void:
	_bot_timer.paused = false
	_leave_shade.hide()
	_back_button.grab_focus.call_deferred()


func _on_leave_confirmed() -> void:
	_bot_timer.paused = false
	_leave_shade.hide()
	_return_to_stage_map()


func _return_to_stage_map() -> void:
	var change_result := get_tree().change_scene_to_file(stage_map_path)
	if change_result != OK:
		push_error("스테이지 맵으로 돌아갈 수 없습니다. (%s)" % error_string(change_result))


# 새 판이 열리면 이전 봇 대기를 취소하고, START!가 끝날 때까지 보드와 버튼을 잠근다.
func _start_round_intro() -> void:
	_bot_timer.stop()
	_board_feedback.clear()
	_result_popup.dismiss()
	_round_intro.play_intro()
	_refresh_ui()


# Timer는 한 번만 울린다. 이 씬이 닫히면 Timer도 함께 제거된다.
func _update_turn() -> void:
	_refresh_ui()
	if _session.result != Rules.Result.IN_PROGRESS:
		if not _board_feedback.visible:
			_play_result_feedback()
		return
	if _is_bot_turn() and _bot_timer.is_stopped():
		var lower := minf(minimum_bot_delay, maximum_bot_delay)
		var upper := maxf(minimum_bot_delay, maximum_bot_delay)
		_bot_timer.start(_random.randf_range(lower, upper))


func _is_bot_turn() -> bool:
	return not _round_controls_locked() and _session.current_player == BOT_MARK


func _round_controls_locked() -> bool:
	return _round_intro.visible or _session.result != Rules.Result.IN_PROGRESS


# 실제 규칙에서 완성된 줄을 가져온다. 두 줄을 동시에 완성했다면 두 줄을 모두 보여 준다.
func _play_result_feedback() -> void:
	if _session.result == Rules.Result.DRAW:
		_board_feedback.play_draw()
		return
	var won := _session.result == Rules.Result.X_WON
	var winner := PLAYER_MARK if won else BOT_MARK
	var mark_color := &"x_color" if won else &"o_color"
	var lines := _session.get_active_rules().get_completed_lines(_session.get_board_snapshot(), winner)
	_board_feedback.play_win(lines, mark_color)


func _on_board_feedback_finished() -> void:
	_result_popup.show_result(_session.result, _session.can_advance())


func _on_result_action_pressed() -> void:
	if _session.result == Rules.Result.O_WON:
		_restart_round()
	elif _session.advance():
		_start_round_intro()
	else:
		_return_to_stage_map()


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
	_stage_label.text = "STAGE %d" % (_session.current_stage + 1)
	_stage_title.text = STAGE_TITLES.get_title(_session.current_stage).to_upper()
	var controls_locked := _round_controls_locked()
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
		button.disabled = controls_locked or not players_turn or not _session.can_play(index)

	_refresh_matchup(players_turn)
	_restart_button.disabled = controls_locked
	_back_button.disabled = controls_locked

	# 이미 해금된 다음 스테이지는 재도전 중에도 이동할 수 있다.
	_next_button.visible = _session.result == Rules.Result.IN_PROGRESS and _session.can_advance()
	_next_button.disabled = controls_locked or not _next_button.visible


func _refresh_matchup(players_turn: bool) -> void:
	match _session.result:
		Rules.Result.X_WON:
			_player_card.show_status("%s 승리" % x_mark, false)
			_bot_card.show_status("대국 종료", false)
		Rules.Result.O_WON:
			_player_card.show_status("대국 종료", false)
			_bot_card.show_status("%s 승리" % o_mark, false)
		Rules.Result.DRAW:
			_player_card.show_status("무승부", false)
			_bot_card.show_status("대국 종료", false)
		Rules.Result.IN_PROGRESS:
			_player_card.show_status("내 차례" if players_turn else "대기 중", players_turn)
			_bot_card.show_status("봇 · 대기 중" if players_turn else "봇 생각 중…", not players_turn)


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
