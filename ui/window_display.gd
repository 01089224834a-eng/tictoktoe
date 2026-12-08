extends Node
## 게임 화면 어디서든 전체화면을 전환하고 이전 창 모드로 복원한다.

var _previous_mode := Window.MODE_WINDOWED


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_fullscreen"):
		get_viewport().set_input_as_handled()
		toggle_fullscreen()


func toggle_fullscreen() -> void:
	# 에디터에 내장된 게임 창은 Godot에서 전체화면 전환을 지원하지 않는다.
	if Engine.is_embedded_in_editor():
		return
	var window := get_tree().root
	if window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		window.mode = _previous_mode
	else:
		_previous_mode = window.mode
		# MODE_FULLSCREEN은 화면 전체를 덮는 테두리 없는 창 모드다.
		window.mode = Window.MODE_FULLSCREEN
