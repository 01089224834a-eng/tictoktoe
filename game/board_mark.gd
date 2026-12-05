@tool
extends Control
## 대국 칸과 메뉴 제목에 쓰는 X와 O를 그린다. @tool은 에디터에서도 모양을 표시한다.

enum Shape { NONE, X, O }

const CAP_SEGMENTS := 12

var _x_outline: Polygon2D

@export_category("기호 모양")
## 메뉴에서는 선택한 기호를 표시한다. 대국 칸에서는 실행 중에 착수 상태에 맞춰 바뀐다.
@export var shape: Shape = Shape.NONE:
	set(value):
		shape = value
		queue_redraw()

## X의 가로·세로 반폭과 O의 반지름을 함께 조절한다.
@export_range(6.0, 24.0, 0.5) var radius: float = 15.0:
	set(value):
		radius = value
		queue_redraw()

## X와 O에 공통으로 적용하는 획의 두께다.
@export_range(2.0, 14.0, 0.5) var stroke_width: float = 9.0:
	set(value):
		stroke_width = value
		queue_redraw()

## 이 크기에서 Radius와 Stroke Width를 그대로 쓴다. 0이면 노드 크기에 비례하지 않는다.
@export_range(0.0, 128.0, 1.0, "or_greater") var reference_size: float = 0.0:
	set(value):
		reference_size = value
		queue_redraw()


# Polygon2D는 둥근 외곽선을 하나의 면으로 채우고 가장자리를 부드럽게 그린다.
func _ready() -> void:
	_x_outline = Polygon2D.new()
	_x_outline.antialiased = true
	add_child(_x_outline, false, Node.INTERNAL_MODE_BACK)
	queue_redraw()


# X와 O는 그림으로 표시한다. 다른 문자는 기존처럼 버튼의 Text에 표시할 수 있다.
func show_symbol(mark_text: String) -> bool:
	match mark_text:
		"X":
			shape = Shape.X
		"O":
			shape = Shape.O
		_:
			shape = Shape.NONE
	return shape != Shape.NONE


# 모양, 부모 크기, 테마가 바뀌면 다음 그리기에서 새 값이 반영된다.
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()


func _draw() -> void:
	var mark_scale := 1.0
	if reference_size > 0.0:
		# 짧은 변을 기준으로 확대하면 가로세로 비율이 유지된다.
		mark_scale = minf(size.x, size.y) / reference_size

	var center := size / 2.0
	var scaled_radius := radius * mark_scale
	var scaled_width := stroke_width * mark_scale
	_x_outline.visible = shape == Shape.X and mark_scale > 0.0
	if mark_scale <= 0.0:
		return

	match shape:
		Shape.X:
			_x_outline.position = center
			_x_outline.color = get_theme_color(&"x_color")
			_x_outline.polygon = _make_x_outline(scaled_radius, scaled_width)
		Shape.O:
			draw_arc(center, scaled_radius, 0.0, TAU, 64, get_theme_color(&"o_color"), scaled_width, true)


# 각 팔 끝의 반원과 안쪽 모서리를 순서대로 이어 X의 외곽선을 한 번만 그린다.
func _make_x_outline(mark_radius: float, width: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var half_width := width / 2.0
	var tip := Vector2(0.0, -mark_radius * sqrt(2.0))
	var inner_corner := Vector2(half_width, -half_width)
	for arm in range(4):
		var arm_angle := PI / 4.0 + arm * PI / 2.0
		for segment in range(CAP_SEGMENTS + 1):
			var cap_angle := PI + PI * float(segment) / CAP_SEGMENTS
			var cap_point := tip + Vector2.from_angle(cap_angle) * half_width
			points.append(cap_point.rotated(arm_angle))
		points.append(inner_corner.rotated(arm_angle))
	return points
