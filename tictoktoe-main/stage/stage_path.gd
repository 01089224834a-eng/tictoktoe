@tool
extends Control
## 씬 트리 순서대로 버튼 중심을 연결한다. @tool 덕분에 에디터에서도 경로를 볼 수 있다.

const StageButton = preload("res://stage/stage_button.gd")

@export_group("이동 경로")
## 잠겨 있거나 준비 중인 칸으로 이어지는 선의 색이다.
@export var locked_color := Color("c7d2e3"):
	set(value):
		locked_color = value
		queue_redraw()
## 플레이할 수 있는 칸으로 이어지는 선의 색이다.
@export var unlocked_color := Color("899ec3"):
	set(value):
		unlocked_color = value
		queue_redraw()
@export_range(1.0, 16.0, 0.5) var line_width := 4.0:
	set(value):
		line_width = value
		queue_redraw()


func _ready() -> void:
	resized.connect(queue_redraw)
	child_order_changed.connect(_refresh_numbers, CONNECT_DEFERRED)
	child_entered_tree.connect(_watch_button)
	for child in get_children():
		_watch_button(child)
	_refresh_numbers()


func _watch_button(child: Node) -> void:
	if child is StageButton and not child.item_rect_changed.is_connected(queue_redraw):
		child.item_rect_changed.connect(queue_redraw)


func _refresh_numbers() -> void:
	var number := 1
	for child in get_children():
		if child is StageButton:
			child.show_stage_number(number)
			number += 1
	queue_redraw()


func _draw() -> void:
	var previous: StageButton
	for child in get_children():
		var button := child as StageButton
		if button == null:
			continue
		if previous != null:
			var line_color := locked_color if button.disabled else unlocked_color
			draw_line(previous.get_rect().get_center(), button.get_rect().get_center(), line_color, line_width, true)
		previous = button
