@tool
extends Button
## 스테이지 맵에 표시하는 두 줄의 문구를 관리한다.

@export_group("스테이지 이름")
## 버튼 아래쪽에 표시할 한 줄 본제목이다. 맵에서 각 버튼을 선택해 수정한다.
@export var stage_title := "준비 중":
	set(value):
		stage_title = value
		if is_node_ready():
			_title_label.text = stage_title

@onready var _number_label: Label = $Captions/StageNumber
@onready var _title_label: Label = $Captions/StageTitle


func _ready() -> void:
	_title_label.text = stage_title


# 경로 위의 버튼 순서가 바뀌면 번호도 자동으로 바뀐다.
func show_stage_number(number: int) -> void:
	_number_label.text = "stage %d" % number
