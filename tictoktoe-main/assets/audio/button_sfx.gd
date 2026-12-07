extends AudioStreamPlayer
## 버튼 효과음을 한 곳에서 재생한다. 화면이 바뀌어도 재생 중인 소리가 이어진다.


func _ready() -> void:
	# node_added는 새 화면이나 실행 중 생성한 대국 칸이 씬 트리에 들어올 때 발생한다.
	get_tree().node_added.connect(_connect_button)
	_connect_startup_buttons.call_deferred()


func _connect_startup_buttons() -> void:
	# 실행 환경에 따라 첫 화면의 버튼이 신호를 구독하기 전에 만들어질 수 있다.
	for button in get_tree().root.find_children("*", "BaseButton", true, false):
		_connect_button(button)


func _connect_button(node: Node) -> void:
	var button := node as BaseButton
	if button != null and not button.button_down.is_connected(play):
		# button_down은 활성 버튼을 누르는 순간에 발생한다.
		button.button_down.connect(play)
