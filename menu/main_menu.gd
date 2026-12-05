extends Control
## 메인 메뉴에서 대국 화면 전환과 게임 종료를 처리한다.

@export_category("화면 연결")
## 게임 시작 버튼을 눌렀을 때 열 씬이다. PackedScene은 저장된 씬을 가리킨다.
@export var game_scene: PackedScene


# 씬에 연결된 게임 시작 버튼의 pressed 신호가 이 함수를 호출한다.
func _on_start_button_pressed() -> void:
	if game_scene == null:
		push_error("MainMenu 노드의 인스펙터에서 게임 씬을 연결해 주세요.")
		return

	# SceneTree가 메뉴 씬을 대국 씬으로 교체한다.
	var result := get_tree().change_scene_to_packed(game_scene)
	if result != OK:
		push_error("게임 화면을 열 수 없습니다. (%s)" % error_string(result))


# 게임 종료 버튼의 pressed 신호를 받으면 SceneTree에 종료를 요청한다.
func _on_quit_button_pressed() -> void:
	get_tree().quit()
