extends Control
## 대국의 해금 상태를 스테이지 버튼에 표시하고 선택한 규칙으로 대국을 연다.

const StageButton = preload("res://stage/stage_button.gd")

@export_category("화면 연결")
## 스테이지를 골랐을 때 열 대국 씬이다.
@export var game_scene: PackedScene
## 메인 메뉴가 이 씬을 참조하므로 돌아갈 때는 파일 경로를 사용한다.
@export_file("*.tscn") var menu_scene_path := "res://menu/main_menu.tscn"

@onready var _session := StageProgress.session
@onready var _progress_label: Label = %ProgressLabel
@onready var _stage_path: Control = %StagePath


func _ready() -> void:
	var stage_count := _session.get_stage_count()
	var stage_index := 0
	for child in _stage_path.get_children():
		var button := child as StageButton
		if button == null:
			continue
		var stage_name := "STAGE %d" % (stage_index + 1)
		var stage_title := button.get_stage_title()
		if not stage_title.strip_edges().is_empty():
			stage_name += " · " + stage_title
		button.disabled = not _session.is_stage_unlocked(stage_index)
		if not button.disabled:
			button.icon = null
			button.pressed.connect(_on_stage_pressed.bind(stage_index))
		elif stage_index < stage_count:
			stage_name += " · 이전 스테이지에서 X 승리 또는 무승부 시 해금"
		else:
			stage_name += " · 잠김"
		button.tooltip_text = stage_name
		button.accessibility_name = stage_name
		stage_index += 1
	_progress_label.text = "열린 스테이지  %d / %d" % [_session.highest_unlocked_stage + 1, stage_count]
	if stage_index > stage_count:
		_progress_label.text += "  ·  %d번부터 준비 중" % (stage_count + 1)
	_stage_path.queue_redraw()


func _on_stage_pressed(stage_index: int) -> void:
	if not _session.is_stage_unlocked(stage_index):
		return
	if game_scene == null:
		push_error("StageMap 노드의 인스펙터에서 대국 씬을 연결해 주세요.")
		return

	var change_result := get_tree().change_scene_to_packed(game_scene)
	if change_result == OK:
		# SceneTree가 새 씬을 추가하기 전에 선택한 규칙의 보드를 준비한다.
		_session.start_stage(stage_index)
	else:
		push_error("대국 화면을 열 수 없습니다. (%s)" % error_string(change_result))


func _on_back_pressed() -> void:
	var change_result := get_tree().change_scene_to_file(menu_scene_path)
	if change_result != OK:
		push_error("메인 메뉴를 열 수 없습니다. (%s)" % error_string(change_result))
