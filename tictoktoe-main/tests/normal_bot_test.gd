extends SceneTree
## 실행: godot --headless --path . --script res://tests/normal_bot_test.gd

const Rules = preload("res://game/classic_rules.gd")
const BlockedCenterRules = preload("res://game/blocked_center_rules.gd")
const NormalBot = preload("res://game/bots/normal_bot.gd")
const EMPTY := Rules.Cell.EMPTY
const X := Rules.Cell.X
const O := Rules.Cell.O
const BLOCKED := Rules.Cell.BLOCKED

var _failures := 0
var _random := RandomNumberGenerator.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_random.seed = 83
	_test_decisions()
	await _test_game_flow()
	print("Normal 봇 검증 통과" if _failures == 0 else "실패한 검사: %d" % _failures)
	quit(0 if _failures == 0 else 1)


func _test_decisions() -> void:
	var bot := NormalBot.new()
	var rules := Rules.new()
	var board: Array[int] = [O, O, EMPTY, X, X, EMPTY, EMPTY, EMPTY, X]
	check(bot.choose_move(rules, board, O, _random) == 2, "상대 위협보다 즉시 승리를 우선한다")
	board = [X, X, EMPTY, EMPTY, O, EMPTY, EMPTY, EMPTY, EMPTY]
	check(bot.choose_move(rules, board, O, _random) == 2, "막을 수 있는 즉시 승리를 반드시 막는다")
	board = [X, X, EMPTY, X, O, EMPTY, EMPTY, EMPTY, O]
	check(bot.choose_move(rules, board, O, _random) in [2, 6], "모든 위협을 막을 수 없을 때 하나라도 막는다")

	board = rules.create_board()
	var before := board.duplicate()
	check(bot.choose_move(rules, board, O, _random) == 4, "기본 가중치는 빈 판의 중앙을 고른다")
	check(board == before, "가상 착수가 전달된 판을 바꾸지 않는다")
	var position_only := NormalBot.new()
	position_only.attack_weight = 0
	position_only.connection_weight = 0
	position_only.defense_weight = 0
	position_only.path_weight = 0
	var blocked_rules := BlockedCenterRules.new()
	board = blocked_rules.create_board()
	var corners := {}
	for attempt in 48:
		var move := position_only.choose_move(blocked_rules, board, O, _random)
		corners[move] = true
	check(corners.size() == 4 and not corners.has(4), "동점인 네 모서리를 무작위로 고르고 차단 칸을 피한다")
	board = [X, X, EMPTY, EMPTY, BLOCKED, EMPTY, EMPTY, O, EMPTY]
	check(bot.choose_move(blocked_rules, board, O, _random) == 2, "가운데가 막혀도 열린 줄의 위협을 막는다")
	board = [O, O, EMPTY, X, BLOCKED, EMPTY, X, EMPTY, X]
	check(bot.choose_move(blocked_rules, board, O, _random) == 2, "2스테이지에서도 즉시 승리를 고른다")

	board = [X, X, X, O, EMPTY, EMPTY, EMPTY, EMPTY, O]
	check(bot.choose_move(rules, board, O, _random) == NormalBot.NO_MOVE, "판이 끝났으면 빈칸이 있어도 행동하지 않는다")
	board.fill(BLOCKED)
	check(rules.evaluate(board) == Rules.Result.DRAW, "착수 가능한 칸이 없으면 무승부로 판정한다")
	check(bot.choose_move(rules, board, O, _random) == NormalBot.NO_MOVE, "착수 가능한 칸이 없으면 수를 반환하지 않는다")

	board = [X, EMPTY, EMPTY, EMPTY, O, EMPTY, EMPTY, EMPTY, X]
	var corner := bot.choose_move(rules, board, O, _random)
	check(corner in [2, 6], "즉시 위협이 없으면 먼 수를 탐색하지 않아 포크에 노출될 수 있다")


func _test_game_flow() -> void:
	var session = root.get_node("StageProgress").session
	check(change_scene_to_file("res://menu/main_menu.tscn") == OK, "메인 메뉴를 연다")
	await scene_changed
	current_scene.get_node("Center/Content/Buttons/StartButton").pressed.emit()
	await scene_changed
	current_scene.get_node("%StagePath").get_child(0).pressed.emit()
	await scene_changed
	var screen = current_scene
	var content := current_scene.get_node("Center/Content")
	var cells := content.get_node("Board").get_children()
	var timer := screen.get_node("BotTurnTimer") as Timer
	var restart := content.get_node("RestartButton") as Button
	var next := content.get_node("NextButton") as Button
	var status := content.get_node("StatusLabel") as Label

	check(status.text == "X 차례", "첫 차례는 플레이어 X다")
	cells[0].pressed.emit()
	check(timer.wait_time >= 0.4 and timer.wait_time <= 1.0, "Normal 기본 대기 시간은 0.4~1.0초다")
	check(status.text.contains("봇 생각 중") and _all_disabled(cells), "생각 중 상태를 표시하고 모든 칸을 잠근다")
	var scheduled_time := timer.time_left
	screen._update_turn()
	check(is_equal_approx(timer.time_left, scheduled_time), "같은 O 차례의 타이머를 중복 예약하지 않는다")
	cells[1].pressed.emit()
	check(session.get_board_snapshot().count(X) == 1 and session.get_board_snapshot().count(O) == 0, "봇 차례에 들어온 추가 착수를 무시한다")
	await timer.timeout
	check(session.get_board_snapshot().count(O) == 1 and status.text == "X 차례", "봇은 한 번만 두고 차례를 X에 돌려준다")
	screen._on_bot_turn_timer_timeout()
	check(session.get_board_snapshot().count(O) == 1, "같은 대기 콜백이 다시 불려도 추가로 두지 않는다")
	var snapshot: Array[int] = session.get_board_snapshot()
	snapshot[0] = EMPTY
	check(session.get_cell(0) == X, "세션이 실제 보드의 복사본을 제공한다")
	cells[0].pressed.emit()
	check(timer.is_stopped() and session.get_cell(0) == X, "이미 찬 칸에서 추가 착수를 처리하지 않는다")

	restart.pressed.emit()
	screen.minimum_bot_delay = 0.4
	screen.maximum_bot_delay = 0.4
	cells[0].pressed.emit()
	await create_timer(0.16).timeout
	restart.pressed.emit()
	check(timer.is_stopped() and session.get_board_snapshot().count(X) == 0, "생각 중 재시작이 타이머와 보드를 초기화한다")
	screen.minimum_bot_delay = 0.8
	screen.maximum_bot_delay = 0.8
	cells[8].pressed.emit()
	await create_timer(0.42).timeout
	check(session.get_board_snapshot().count(O) == 0, "이전 판의 남은 대기가 새 판을 건드리지 않는다")
	await timer.timeout
	check(session.get_board_snapshot().count(O) == 1, "새로 예약한 대기만 실행된다")

	restart.pressed.emit()
	for move in [0, 3, 8, 4]:
		session.play_move(move)
	screen._update_turn()
	cells[1].pressed.emit()
	await timer.timeout
	check(session.result == Rules.Result.O_WON and session.get_cell(5) == O, "실제 봇 차례에서 즉시 승리하는 수를 둔다")
	check(status.text == "O 승리" and timer.is_stopped() and _all_disabled(cells), "봇 승리 후 대국을 멈추고 결과를 표시한다")
	check(next.disabled, "봇이 이기면 다음 스테이지가 잠긴 상태로 남는다")

	# 규칙 판정을 분리해 검사하기 위해 플레이어가 다음 수로 이길 수 있는 판을 준비한다.
	restart.pressed.emit()
	for move in [0, 3, 1, 4]:
		check(session.play_move(move), "승리 검사 판을 준비한다")
	screen._update_turn()
	cells[2].pressed.emit()
	check(session.result == Rules.Result.X_WON and timer.is_stopped() and _all_disabled(cells), "X 승리 후 추가 봇 착수를 예약하지 않는다")
	check(not next.disabled, "X 승리는 기존 조건대로 2스테이지를 해금한다")
	var end_board: Array[int] = session.get_board_snapshot()
	screen._on_bot_turn_timer_timeout()
	check(session.get_board_snapshot() == end_board, "대국 종료 후 기존 수가 그대로 남는다")

	restart.pressed.emit()
	cells[0].pressed.emit()
	next.pressed.emit()
	check(timer.is_stopped() and session.current_stage == 1 and session.get_cell(4) == BLOCKED, "생각 중 다음 스테이지로 가면 옛 대기를 중단한다")
	await create_timer(0.85).timeout
	check(session.get_board_snapshot().count(O) == 0, "이전 스테이지의 봇이 다음 판에 두지 않는다")
	cells[4].pressed.emit()
	check(timer.is_stopped() and session.get_cell(4) == BLOCKED, "차단 칸에는 플레이어도 둘 수 없다")
	cells[0].pressed.emit()
	await timer.timeout
	check(session.get_board_snapshot().count(O) == 1 and session.get_cell(4) == BLOCKED, "2스테이지에서도 봇이 차단 칸을 피해서 착수한다")

	cells[session.get_active_rules().get_legal_moves(session.get_board_snapshot())[0]].pressed.emit()
	content.get_node("StageMapButton").pressed.emit()
	await scene_changed
	current_scene.get_node("%StagePath").get_child(0).pressed.emit()
	await scene_changed
	await create_timer(0.85).timeout
	check(session.current_stage == 0 and session.get_board_snapshot().count(O) == 0, "맵을 거쳐 다시 들어와도 이전 씬의 동작이 남지 않는다")
	root.get_node("BackgroundMusic").stop()
	await create_timer(0.30).timeout


func _all_disabled(buttons: Array) -> bool:
	for button in buttons:
		if not button.disabled:
			return false
	return true


func check(condition: bool, message: String) -> void:
	if condition:
		print("통과: " + message)
	else:
		_failures += 1
		push_error("실패: " + message)
