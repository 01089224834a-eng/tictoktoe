@tool
extends Resource
## 선택 화면과 대국 화면에서 함께 쓰는 스테이지 본제목 목록이다.

## 첫 항목이 1스테이지다. 순서는 스테이지 맵의 버튼 및 규칙 순서와 맞춘다.
@export var titles: PackedStringArray:
	set(value):
		titles = value
		emit_changed()


func get_title(index: int) -> String:
	if index >= 0 and index < titles.size():
		return titles[index]
	return "준비 중"
