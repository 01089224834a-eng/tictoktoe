extends Control

const Rules = preload("res://game/classic_rules.gd")
const GameSession = preload("res://game/game_session.gd")

var _game := GameSession.new()
var _cell_buttons: Array[Button] = []

@onready var _stage_label: Label = $Center/Content/StageLabel
@onready var _status_label: Label = $Center/Content/StatusLabel
@onready var _grid: GridContainer = $Center/Content/Board
@onready var _restart_button: Button = $Center/Content/RestartButton
@onready var _next_button: Button = $Center/Content/NextButton


func _ready() -> void:
	_grid.columns = Rules.BOARD_COLUMNS
	for index in range(Rules.BOARD_CELL_COUNT):
		var button := Button.new()
		button.custom_minimum_size = Vector2(64, 64)
		button.pressed.connect(_on_cell_pressed.bind(index))
		_grid.add_child(button)
		_cell_buttons.append(button)
	_restart_button.pressed.connect(_on_restart_pressed)
	_next_button.pressed.connect(_on_next_pressed)
	_refresh()


func _on_cell_pressed(index: int) -> void:
	if _game.play_move(index):
		_refresh()


func _on_restart_pressed() -> void:
	_game.restart_stage()
	_refresh()


func _on_next_pressed() -> void:
	if _game.advance():
		_refresh()


func _refresh() -> void:
	_stage_label.text = "스테이지 %d" % (_game.current_stage + 1)
	for index in range(_cell_buttons.size()):
		_cell_buttons[index].text = _cell_text(_game.get_cell(index))
		_cell_buttons[index].disabled = not _game.can_play(index)

	match _game.result:
		Rules.Result.X_WON:
			_status_label.text = "X 승리"
		Rules.Result.O_WON:
			_status_label.text = "O 승리"
		Rules.Result.DRAW:
			_status_label.text = "무승부"
		Rules.Result.IN_PROGRESS:
			_status_label.text = "%s 차례" % _cell_text(_game.current_player)

	_next_button.visible = _game.has_next_stage()
	_next_button.disabled = not _game.can_advance()


func _cell_text(cell: int) -> String:
	match cell:
		Rules.Cell.X:
			return "X"
		Rules.Cell.O:
			return "O"
		Rules.Cell.BLOCKED:
			return "#"
	return ""
