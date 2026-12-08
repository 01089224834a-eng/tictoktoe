@tool
extends PanelContainer
## 대결 카드의 기호, 이름, 상태와 차례 강조를 표시한다.

const BoardMark = preload("res://game/board_mark.gd")

@export_group("대결 카드")
## 대국 화면에 표시할 참가자 이름이다. 봇 카드에는 실행 중에 난이도를 표시한다.
@export var participant_name := "플레이어":
	set(value):
		participant_name = value
		if is_node_ready():
			_name_label.text = value

## 에디터 미리보기용 기호다. 실행 중에는 게임판의 표시 문자 설정을 따른다.
@export var preview_mark := "X":
	set(value):
		preview_mark = value
		if is_node_ready():
			set_mark(value)

## 현재 차례에 쓸 강조 스타일이다. 대기 스타일은 Theme Overrides의 Panel에서 편집한다.
@export var active_style: StyleBox

@onready var _resting_style := get_theme_stylebox(&"panel")
@onready var _mark: BoardMark = $Row/Mark
@onready var _alternate_mark: Label = $Row/Mark/AlternateMark
@onready var _name_label: Label = $Row/Labels/ParticipantName
@onready var _status_label: Label = $Row/Labels/TurnStatus


func _ready() -> void:
	_name_label.text = participant_name
	set_mark(preview_mark)


func set_mark(symbol: String) -> void:
	_alternate_mark.visible = not _mark.show_symbol(symbol)
	_alternate_mark.text = symbol


func show_status(message: String, is_active: bool) -> void:
	_status_label.text = message
	var style := active_style if is_active and active_style != null else _resting_style
	add_theme_stylebox_override(&"panel", style)
