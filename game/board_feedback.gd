extends Control
## 칸 위에서 승리 선을 그리거나 무승부 칸을 점등한다. 실제 대국 상태와 셀 스타일은 건드리지 않는다.

signal finished

@export_group("보드 효과")
@export var highlight_style: StyleBoxFlat
@export var draw_color := Color("ffd86d")
@export_range(0.0, 1.0, 0.05) var tint_opacity := 0.43
@export_range(1.0, 18.0, 0.5) var line_width := 6.0

@export_group("재생 시간")
## 한쪽 끝에서 반대편까지 승리 선이 길어지는 시간이다.
@export_range(0.05, 2.0, 0.05, "suffix:s") var line_duration := 0.45
@export_range(0.05, 2.0, 0.05, "suffix:s") var tint_duration := 0.22
@export_range(0.05, 2.0, 0.05, "suffix:s") var win_hold := 0.30
## 무승부 깜빡임 한 번의 전체 길이다. 절반은 밝아지고 절반은 원래 색으로 돌아간다.
@export_range(0.15, 2.0, 0.05, "suffix:s") var flash_duration := 0.38
@export_range(1, 3) var flash_count := 2

var _cells: Array[Button] = []
var _lines: Array = []
var _highlighted: Array[int] = []
var _accent := Color.WHITE
var _effect: Tween
var _highlight: StyleBoxFlat

var _line_progress := 0.0:
	set(value):
		_line_progress = value
		queue_redraw()
var _tint := 0.0:
	set(value):
		_tint = value
		queue_redraw()


func _ready() -> void:
	# 원본 리소스의 모서리와 테두리 설정을 복사한다. 투명도는 복사본만 바꾼다.
	_highlight = highlight_style.duplicate() as StyleBoxFlat if highlight_style != null else StyleBoxFlat.new()
	resized.connect(queue_redraw)


func set_cells(cells: Array[Button]) -> void:
	_cells = cells
	for cell in _cells:
		cell.item_rect_changed.connect(queue_redraw)


func play_win(lines: Array, mark_color: StringName) -> void:
	clear()
	_lines = lines
	_accent = get_theme_color(mark_color, &"BoardMark")
	for line in _lines:
		for index in line:
			if index not in _highlighted:
				_highlighted.append(index)
	show()
	_effect = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_effect.tween_property(self, "_line_progress", 1.0, line_duration)
	_effect.tween_property(self, "_tint", 1.0, tint_duration)
	_effect.tween_interval(win_hold)
	_effect.tween_callback(finished.emit)


func play_draw() -> void:
	clear()
	_accent = draw_color
	for index in _cells.size():
		_highlighted.append(index)
	show()
	_effect = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for _flash in flash_count:
		_effect.tween_property(self, "_tint", 1.0, flash_duration * 0.5)
		_effect.tween_property(self, "_tint", 0.0, flash_duration * 0.5)
	_effect.tween_callback(finished.emit)


func clear() -> void:
	if _effect != null:
		_effect.kill()
	_effect = null
	_lines = []
	_highlighted.clear()
	_line_progress = 0.0
	_tint = 0.0
	hide()


func _draw() -> void:
	if _tint > 0.0:
		_highlight.bg_color = Color(_accent, _tint * tint_opacity)
		for index in _highlighted:
			draw_style_box(_highlight, _cell_rect(index))
	if _line_progress > 0.0:
		var line_color := _accent.darkened(0.17)
		for line in _lines:
			var from := _cell_rect(line.front()).get_center()
			var to := _cell_rect(line.back()).get_center()
			var revealed := from.lerp(to, _line_progress)
			draw_line(from, revealed, line_color, line_width, true)
			draw_circle(from, line_width * 0.5, line_color, true, -1.0, true)
			draw_circle(revealed, line_width * 0.5, line_color, true, -1.0, true)


func _cell_rect(index: int) -> Rect2:
	var cell := _cells[index]
	return Rect2(cell.global_position - global_position, cell.size)
