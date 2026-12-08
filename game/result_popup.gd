extends Control
## 승리·패배·무승부 카드를 고르고, 정해진 행동은 대국 화면에 맡긴다.

signal action_pressed
signal opened

const Rules = preload("res://game/classic_rules.gd")

@export_group("결과 카드 스타일")
@export var victory_style: StyleBox
@export var draw_style: StyleBox
@export var defeat_style: StyleBox
@export var victory_emoji := "🏆"
@export var draw_emoji := "🤝"
@export var defeat_emoji := "🏳️"
@export var victory_accent := Color("50699d")
@export var draw_accent := Color("826323")
@export var defeat_accent := Color("a15a68")

@export_group("등장 연출")
## 카드와 어두운 배경이 나타나는 시간이다.
@export_range(0.1, 2.0, 0.05, "suffix:s") var appear_duration := 0.40
## 등장 첫 순간에 적용할 카드 크기 비율이다.
@export_range(0.6, 1.0, 0.01) var start_scale := 0.88

var _reveal: Tween

@onready var _shade: ColorRect = $Shade
@onready var _panel: PanelContainer = $Center/Frame/Panel
@onready var _emoji: Label = %Emoji
@onready var _title: Label = %Title
@onready var _subtitle: Label = %Subtitle
@onready var _action: Button = %ActionButton


func _ready() -> void:
	_panel.resized.connect(_center_pivot)


func show_result(result: Rules.Result, has_unlocked_next: bool) -> void:
	dismiss()
	_action.text = "다음 스테이지" if has_unlocked_next else "스테이지 맵"
	match result:
		Rules.Result.X_WON:
			_set_card(victory_emoji, "VICTORY!", "승리", victory_style, victory_accent)
		Rules.Result.DRAW:
			_set_card(draw_emoji, "DRAW!", "무승부", draw_style, draw_accent)
		Rules.Result.O_WON:
			_set_card(defeat_emoji, "DEFEAT", "패배", defeat_style, defeat_accent)
			_action.text = "다시 도전"
		_:
			return
	_action.disabled = true
	_shade.modulate.a = 0.0
	_panel.modulate.a = 0.0
	_panel.scale = Vector2.ONE * start_scale
	_center_pivot()
	show()

	# 알파는 부드럽게 올리고 카드는 목표 크기를 살짝 넘어갔다가 안정시킨다.
	_reveal = create_tween().set_parallel()
	_reveal.tween_property(_shade, "modulate:a", 1.0, appear_duration * 0.8)
	_reveal.tween_property(_panel, "modulate:a", 1.0, appear_duration * 0.65)
	_reveal.tween_property(_panel, "scale", Vector2.ONE, appear_duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_reveal.chain().tween_callback(_on_reveal_finished)


func dismiss() -> void:
	if _reveal != null:
		_reveal.kill()
	_reveal = null
	hide()


func _set_card(emoji: String, title: String, subtitle: String, style: StyleBox, accent: Color) -> void:
	_emoji.text = emoji
	_title.text = title
	_subtitle.text = subtitle
	_title.add_theme_color_override(&"font_color", accent)
	_subtitle.add_theme_color_override(&"font_color", accent)
	if style != null:
		_panel.add_theme_stylebox_override(&"panel", style)


func _center_pivot() -> void:
	_panel.pivot_offset = _panel.size * 0.5


func _on_reveal_finished() -> void:
	_action.disabled = false
	_action.grab_focus()
	opened.emit()


func _on_action_button_pressed() -> void:
	if visible and not _action.disabled:
		action_pressed.emit()
