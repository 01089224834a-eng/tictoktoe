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
	board = [X, O, X, O, X, O, X, O, X]
	check(rules.get_completed_lines(board, X) == [[0, 4, 8], [2, 4, 6]], "두 줄을 완성하면 실제 승리 줄 두 개를 반환한다")
	board.fill(BLOCKED)
	check(rules.evaluate(board) == Rules.Result.DRAW, "착수 가능한 칸이 없으면 무승부로 판정한다")
	check(bot.choose_move(rules, board, O, _random) == NormalBot.NO_MOVE, "착수 가능한 칸이 없으면 수를 반환하지 않는다")

	board = [X, EMPTY, EMPTY, EMPTY, O, EMPTY, EMPTY, EMPTY, X]
	var corner := bot.choose_move(rules, board, O, _random)
	check(corner in [2, 6], "즉시 위협이 없으면 먼 수를 탐색하지 않아 포크에 노출될 수 있다")


func _test_game_flow() -> void:
	var session = root.get_node("StageProgress").session
	var window_reference_size := root.content_scale_size
	check(change_scene_to_file("res://menu/main_menu.tscn") == OK, "메인 메뉴를 연다")
	await scene_changed
	current_scene.get_node("Center/Content/Buttons/StartButton").pressed.emit()
	await scene_changed
	var stage_two := current_scene.get_node("%StagePath").get_child(1) as Button
	check(stage_two.get_node("Captions/StageTitle").text == "가운데는 출입 금지" and stage_two.tooltip_text.contains("가운데는 출입 금지"),
		"스테이지 맵에도 같은 2스테이지 본제목이 표시된다")
	current_scene.get_node("%StagePath").get_child(0).pressed.emit()
	await scene_changed
	var screen = current_scene
	var cells := screen.get_node("%Board").get_children()
	var timer := screen.get_node("BotTurnTimer") as Timer
	var restart := screen.get_node("%RestartButton") as Button
	var next := screen.get_node("%NextButton") as Button
	var player_card = screen.get_node("%PlayerCard")
	var bot_card = screen.get_node("%BotCard")
	var player_status := player_card.get_node("Row/Labels/TurnStatus") as Label
	var bot_status := bot_card.get_node("Row/Labels/TurnStatus") as Label
	var leave := screen.get_node("%LeaveConfirmation") as ConfirmationDialog
	var feedback = screen.get_node("%BoardFeedback")
	var popup = screen.get_node("%ResultPopup")
	var result_action := popup.get_node("%ActionButton") as Button
	var intro = screen.get_node("%RoundIntro")
	var back := screen.get_node("%BackButton") as Button
	var animation := intro.get_node("AnimationPlayer") as AnimationPlayer
	check(intro.visible and animation.current_animation == &"ready" and is_equal_approx(intro.ready_duration, 0.7)
		and is_equal_approx(intro.start_duration, 0.65), "스테이지 진입 시 설정된 READY?와 START! 연출이 시작된다")
	check(_all_disabled(cells) and back.disabled and restart.disabled and next.disabled and timer.is_stopped(),
		"연출 중에는 보드, 뒤로 가기, 재시작, 다음 스테이지와 봇 대기를 잠근다")
	cells[0].pressed.emit()
	back.pressed.emit()
	restart.pressed.emit()
	check(not leave.visible and session.get_board_snapshot().count(X) == 0, "연출 중 신호가 들어와도 착수하거나 확인창을 열지 않는다")
	await animation.animation_finished
	check(intro.visible and animation.current_animation == &"start" and _all_disabled(cells), "START!가 재생되는 동안에도 입력을 차단한다")
	await intro.finished
	check(not intro.visible and not cells[0].disabled and not back.disabled and not restart.disabled and timer.is_stopped(),
		"연출이 끝나면 X가 먼저 둘 수 있고 봇은 기다린다")
	check(bot_card.get_node("Row/Labels/ParticipantName").text == "NORMAL", "봇 난이도 이름은 대문자로 나온다")
	# 이후 봇 회귀 검사는 인스펙터에서 조절할 수 있는 시간만 줄여 실행한다.
	intro.ready_duration = 0.1
	intro.start_duration = 0.1

	check(player_status.text == "내 차례" and player_card.get_theme_stylebox("panel") == player_card.active_style,
		"첫 차례는 플레이어 X이며 파란 카드가 강조된다")
	check(screen.get_node("%StageLabel").text == "STAGE 1" and screen.get_node("%StageTitle").text == "기본 틱택토",
		"대국 화면에 번호와 공용 본제목을 표시한다")
	check(not next.visible, "다음 스테이지가 잠겨 있으면 버튼을 숨긴다")
	cells[0].pressed.emit()
	check(timer.wait_time >= 0.4 and timer.wait_time <= 1.0, "Normal 기본 대기 시간은 0.4~1.0초다")
	check(bot_status.text.contains("봇 생각 중") and _all_disabled(cells), "생각 중 상태를 봇 카드에 표시하고 모든 칸을 잠근다")
	check(bot_card.get_theme_stylebox("panel") == bot_card.active_style, "O 차례에는 붉은 카드가 강조된다")
	var scheduled_time := timer.time_left
	screen._update_turn()
	check(is_equal_approx(timer.time_left, scheduled_time), "같은 O 차례의 타이머를 중복 예약하지 않는다")
	cells[1].pressed.emit()
	check(session.get_board_snapshot().count(X) == 1 and session.get_board_snapshot().count(O) == 0, "봇 차례에 들어온 추가 착수를 무시한다")
	screen.get_node("%BackButton").pressed.emit()
	check(leave.visible and timer.paused and leave.dialog_text == "나가시겠습니까?", "뒤로 가기는 확인창을 열고 진행 중인 봇 타이머를 멈춘다")
	await create_timer(0.45).timeout
	check(is_equal_approx(timer.time_left, scheduled_time) and session.get_board_snapshot().count(O) == 0,
		"확인창을 읽는 동안 보드와 생각 시간이 유지된다")
	leave.get_cancel_button().pressed.emit()
	await process_frame
	check(not leave.visible and not timer.paused and current_scene == screen, "계속하기를 누르면 같은 대국이 재개된다")
	await timer.timeout
	check(session.get_board_snapshot().count(O) == 1 and player_status.text == "내 차례", "봇은 한 번만 두고 차례를 X에 돌려준다")
	screen._on_bot_turn_timer_timeout()
	check(session.get_board_snapshot().count(O) == 1, "같은 대기 콜백이 다시 불려도 추가로 두지 않는다")
	var snapshot: Array[int] = session.get_board_snapshot()
	snapshot[0] = EMPTY
	check(session.get_cell(0) == X, "세션이 실제 보드의 복사본을 제공한다")
	cells[0].pressed.emit()
	check(timer.is_stopped() and session.get_cell(0) == X, "이미 찬 칸에서 추가 착수를 처리하지 않는다")

	restart.pressed.emit()
	await intro.finished
	screen.minimum_bot_delay = 0.4
	screen.maximum_bot_delay = 0.4
	cells[0].pressed.emit()
	await create_timer(0.16).timeout
	restart.pressed.emit()
	check(timer.is_stopped() and session.get_board_snapshot().count(X) == 0, "생각 중 재시작이 타이머와 보드를 초기화한다")
	check(intro.visible and _all_disabled(cells), "재시작하면 READY?부터 다시 재생한다")
	cells[8].pressed.emit()
	check(session.get_cell(8) == EMPTY, "재시작 연출 중에도 수를 둘 수 없다")
	await intro.finished
	screen.minimum_bot_delay = 0.8
	screen.maximum_bot_delay = 0.8
	cells[8].pressed.emit()
	await create_timer(0.42).timeout
	check(session.get_board_snapshot().count(O) == 0, "이전 판의 남은 대기가 새 판을 건드리지 않는다")
	await timer.timeout
	check(session.get_board_snapshot().count(O) == 1, "새로 예약한 대기만 실행된다")

	restart.pressed.emit()
	await intro.finished
	for move in [0, 3, 8, 4]:
		session.play_move(move)
	screen._update_turn()
	cells[1].pressed.emit()
	await timer.timeout
	check(session.result == Rules.Result.O_WON and session.get_cell(5) == O, "실제 봇 차례에서 즉시 승리하는 수를 둔다")
	check(bot_status.text == "O 승리" and timer.is_stopped() and _all_disabled(cells), "봇 승리 후 대국을 멈추고 결과를 표시한다")
	check(not next.visible and next.disabled, "봇이 이기면 잠긴 다음 스테이지 버튼을 숨긴다")
	check(feedback.visible and not popup.visible and feedback._lines == [[3, 4, 5]], "패배 창보다 O의 실제 승리 줄을 먼저 그린다")
	await create_timer(0.18).timeout
	check(feedback._line_progress > 0.0 and feedback._line_progress < 1.0 and is_zero_approx(feedback._tint), "완성된 줄을 점차 늘리고 칸 강조는 기다린다")
	await create_timer(0.40).timeout
	check(is_equal_approx(feedback._line_progress, 1.0) and feedback._tint > 0.0 and not popup.visible, "선이 끝난 뒤 완성된 칸만 칠한다")
	await feedback.finished
	check(popup.visible and result_action.disabled, "결과 창이 나타나는 동안 행동 버튼을 잠근다")
	await popup.opened
	check(popup.get_node("%Title").text == "DEFEAT" and popup.get_node("%Subtitle").text == "패배"
		and popup.get_node("%Emoji").text == popup.defeat_emoji and result_action.text == "다시 도전", "패배 카드에 이모지와 재도전 버튼을 표시한다")
	check(popup.get_node("Center/Frame/Panel").get_theme_stylebox("panel") == popup.defeat_style, "패배 카드는 붉은색 스타일을 사용한다")

	# 규칙 판정을 분리해 검사하기 위해 플레이어가 다음 수로 이길 수 있는 판을 준비한다.
	result_action.pressed.emit()
	check(intro.visible and not popup.visible and not feedback.visible and session.get_board_snapshot().count(O) == 0,
		"재도전하면 결과 연출을 지우고 같은 스테이지를 다시 시작한다")
	await intro.finished
	for move in [0, 3, 1, 4]:
		check(session.play_move(move), "승리 검사 판을 준비한다")
	screen._update_turn()
	cells[2].pressed.emit()
	check(session.result == Rules.Result.X_WON and timer.is_stopped() and _all_disabled(cells), "X 승리 후 추가 봇 착수를 예약하지 않는다")
	check(session.can_advance() and not next.visible and feedback._lines == [[0, 1, 2]], "X 승리는 2스테이지를 열고 보드에 실제 승리 줄을 표시한다")
	var end_board: Array[int] = session.get_board_snapshot()
	screen._on_bot_turn_timer_timeout()
	check(session.get_board_snapshot() == end_board, "대국 종료 후 기존 수가 그대로 남는다")

	restart.pressed.emit()
	back.pressed.emit()
	check(session.get_board_snapshot() == end_board and not leave.visible and back.disabled and restart.disabled,
		"종료 연출 중 보드와 하단 버튼, 뒤로 가기를 잠근다")
	await popup.opened
	check(popup.get_node("%Title").text == "VICTORY!" and popup.get_node("%Subtitle").text == "승리"
		and result_action.text == "다음 스테이지", "승리 카드는 다음 스테이지로 안내한다")
	check(popup.get_node("Center/Frame/Panel").get_theme_stylebox("panel") == popup.victory_style, "승리 카드는 파란색 스타일을 사용한다")
	result_action.pressed.emit()
	check(timer.is_stopped() and session.current_stage == 1 and session.get_cell(4) == BLOCKED, "승리 카드에서 다음 스테이지로 이동한다")
	check(intro.visible and not popup.visible, "다음 스테이지에 들어갈 때 결과 카드를 닫고 시작 연출을 재생한다")
	check(screen.get_node("%StageLabel").text == "STAGE 2" and screen.get_node("%StageTitle").text == "가운데는 출입 금지",
		"다음 스테이지 버튼으로 이동할 때도 공용 본제목을 바꾼다")
	await intro.finished
	await create_timer(0.85).timeout
	check(session.get_board_snapshot().count(O) == 0, "이전 스테이지의 봇이 다음 판에 두지 않는다")
	cells[4].pressed.emit()
	check(timer.is_stopped() and session.get_cell(4) == BLOCKED, "차단 칸에는 플레이어도 둘 수 없다")
	cells[0].pressed.emit()
	await timer.timeout
	check(session.get_board_snapshot().count(O) == 1 and session.get_cell(4) == BLOCKED, "2스테이지에서도 봇이 차단 칸을 피해서 착수한다")

	cells[session.get_active_rules().get_legal_moves(session.get_board_snapshot())[0]].pressed.emit()
	screen.get_node("%BackButton").pressed.emit()
	leave.get_ok_button().pressed.emit()
	await scene_changed
	check(root.content_scale_size == window_reference_size, "맵으로 돌아갈 때 원래 창 배율을 복원한다")
	current_scene.get_node("%StagePath").get_child(0).pressed.emit()
	await scene_changed
	var reentry_intro = current_scene.get_node("%RoundIntro")
	check(reentry_intro.visible and not current_scene.has_node("%StageMapButton"), "재진입 시 연출을 재생하고 하단에서는 맵 버튼을 표시하지 않는다")
	await reentry_intro.finished
	check(session.current_stage == 0 and session.get_board_snapshot().count(O) == 0, "맵을 거쳐 다시 들어와도 이전 씬의 동작이 남지 않는다")
	await _test_draw_cards(session)
	root.get_node("BackgroundMusic").stop()
	await create_timer(0.30).timeout


func _test_draw_cards(session) -> void:
	var screen = current_scene
	var intro = screen.get_node("%RoundIntro")
	var feedback = screen.get_node("%BoardFeedback")
	var popup = screen.get_node("%ResultPopup")
	var action := popup.get_node("%ActionButton") as Button
	var cells := screen.get_node("%Board").get_children()
	var next := screen.get_node("%NextButton") as Button
	var restart := screen.get_node("%RestartButton") as Button
	var timer := screen.get_node("BotTurnTimer") as Timer
	intro.ready_duration = 0.1
	intro.start_duration = 0.1
	restart.pressed.emit()
	check(next.visible and next.disabled, "해금된 다음 버튼은 재시작 연출이 끝날 때까지 잠긴다")
	next.pressed.emit()
	check(session.current_stage == 0, "연출 중에는 이미 열린 스테이지도 열 수 없다")
	await intro.finished
	for move in [0, 1, 2, 4, 3, 5, 7, 6]:
		session.play_move(move)
	screen._update_turn()
	cells[8].pressed.emit()
	check(session.result == Rules.Result.DRAW and feedback._lines.is_empty() and feedback._highlighted.size() == cells.size(),
		"무승부는 줄을 그리지 않고 모든 칸을 깜빡인다")
	await create_timer(0.13).timeout
	check(feedback._tint > 0.0 and feedback._accent == feedback.draw_color and not popup.visible, "모든 칸이 노란색으로 깜빡인 뒤 결과를 열 준비를 한다")
	await popup.opened
	check(popup.get_node("%Title").text == "DRAW!" and popup.get_node("%Subtitle").text == "무승부"
		and action.text == "다음 스테이지", "무승부 카드에 다음 스테이지 버튼을 표시한다")
	check(popup.get_node("Center/Frame/Panel").get_theme_stylebox("panel") == popup.draw_style and is_zero_approx(feedback._tint),
		"깜빡이기가 끝나면 노란색 무승부 카드를 표시한다")
	action.pressed.emit()
	await intro.finished
	for move in [0, 1, 2, 5, 3, 6]:
		session.play_move(move)
	screen._update_turn()
	cells[7].pressed.emit()
	await timer.timeout
	check(session.result == Rules.Result.DRAW and session.get_cell(4) == BLOCKED, "봇의 마지막 수로도 2스테이지 무승부를 판정한다")
	await popup.opened
	check(action.text == "스테이지 맵", "마지막 스테이지의 무승부는 스테이지 맵 버튼을 표시한다")
	action.pressed.emit()
	await scene_changed
	check(current_scene.has_node("%StagePath"), "마지막 결과 카드에서 스테이지 맵으로 돌아간다")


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
