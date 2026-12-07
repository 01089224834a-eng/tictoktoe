extends Control
## 메인 메뉴에서 스테이지 맵 전환과 게임 종료를 처리한다.

@export_category("화면 연결")
## 게임하기 버튼을 눌렀을 때 열 스테이지 맵이다. PackedScene은 저장된 씬을 가리킨다.
@export var stage_map_scene: PackedScene


# 씬에 연결된 게임하기 버튼의 pressed 신호가 이 함수를 호출한다.
func _on_start_button_pressed() -> void:
	if stage_map_scene == null:
		push_error("MainMenu 노드의 인스펙터에서 스테이지 맵 씬을 연결해 주세요.")
		return

	var result := get_tree().change_scene_to_packed(stage_map_scene)
	if result != OK:
		push_error("스테이지 맵을 열 수 없습니다. (%s)" % error_string(result))


# 게임 종료를 눌렀을 때 재생 중인 효과음이 끝나면 SceneTree에 종료를 요청한다.
func _on_quit_button_pressed() -> void:
	var quit_game := get_tree().quit
	if not ButtonSfx.playing:
		quit_game.call()
	elif not ButtonSfx.finished.is_connected(quit_game):
		ButtonSfx.finished.connect(quit_game, CONNECT_ONE_SHOT)
