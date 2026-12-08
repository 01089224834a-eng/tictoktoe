extends Control
## 중앙의 시작 연출을 재생하고 두 단계가 끝났을 때 대국 화면에 알린다.

signal finished

@export_group("재생 시간")
## READY?가 나타나고 사라지기까지 걸리는 시간이다.
@export_range(0.1, 3.0, 0.05, "suffix:s") var ready_duration := 0.7
## START!가 나타나고 사라지기까지 걸리는 시간이다.
@export_range(0.1, 3.0, 0.05, "suffix:s") var start_duration := 0.65

@onready var _animation_player: AnimationPlayer = $AnimationPlayer


func play_intro() -> void:
	show()
	_play_phase(&"ready", ready_duration)


# 타임라인의 키를 유지하면서 인스펙터에서 두 단계의 재생 시간을 따로 바꾼다.
func _play_phase(animation: StringName, duration: float) -> void:
	var clip := _animation_player.get_animation(animation)
	_animation_player.play(animation, -1.0, clip.length / duration)
	_animation_player.advance(0.0)


func _on_animation_finished(animation: StringName) -> void:
	if animation == &"ready":
		_play_phase(&"start", start_duration)
	else:
		hide()
		finished.emit()
