@tool
extends Button
## 스테이지 맵에 표시하는 두 줄의 문구를 관리한다.

const STAGE_TITLES = preload("res://stage/stage_titles.tres")

var _number := 1

@onready var _number_label: Label = $Captions/StageNumber
@onready var _title_label: Label = $Captions/StageTitle


func _ready() -> void:
	STAGE_TITLES.changed.connect(_refresh_title)
	_refresh_title()


# 경로 위의 버튼 순서가 바뀌면 번호도 자동으로 바뀐다.
func show_stage_number(number: int) -> void:
	_number = number
	_number_label.text = "STAGE %d" % number
	_refresh_title()


func get_stage_title() -> String:
	return STAGE_TITLES.get_title(_number - 1).to_upper()


func _refresh_title() -> void:
	_title_label.text = get_stage_title()
