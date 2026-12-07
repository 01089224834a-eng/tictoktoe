extends "res://game/bots/bot_strategy.gd"
## 즉시 승리와 방어를 우선하는 점수 기반 Normal 봇이다.

@export_group("평가 가중치")
## 내 기호로 채울 수 있는 줄에 기호 수의 제곱만큼 가중치를 준다.
@export_range(0, 100, 1) var attack_weight := 4
## 같은 열린 줄에서 연결한 기호가 늘어날수록 더하는 점수다.
@export_range(0, 100, 1) var connection_weight := 3
## 상대가 기호를 둔 열린 줄을 막았을 때 기호 수에 따라 더하는 점수다.
@export_range(0, 100, 1) var defense_weight := 5
## 이번 칸이 속한 내 열린 승리 경로 하나당 더하는 점수다.
@export_range(0, 100, 1) var path_weight := 2
## 규칙이 알려 주는 중앙, 모서리 등의 위치 가치에 곱하는 점수다.
@export_range(0, 100, 1) var position_weight := 2


func choose_move(
	rules: Rules, board: Array[int], player: Rules.Cell, random: RandomNumberGenerator
) -> int:
	if rules.evaluate(board) != Rules.Result.IN_PROGRESS:
		return NO_MOVE
	var legal_moves := rules.get_legal_moves(board)
	if legal_moves.is_empty():
		return NO_MOVE

	var wins := _immediate_wins(rules, board, player)
	if not wins.is_empty():
		return wins[random.randi_range(0, wins.size() - 1)]

	var opponent := rules.get_opponent(player)
	var must_defend := not _immediate_wins(rules, board, opponent).is_empty()
	var best_moves: Array[int] = []
	var lowest_threats := board.size() + 2
	var best_score := 0
	for move in legal_moves:
		var after := _simulate(rules, board, move, player)
		var result := rules.evaluate(after)
		# 이미 위협받고 있을 때만 상대의 다음 착수를 확인한다. 전부 막을 수 없으면 가장 많이 막는다.
		var threats := 0
		if result == rules.get_win_result(opponent):
			threats = board.size() + 1
		elif must_defend and result == Rules.Result.IN_PROGRESS:
			threats = _immediate_wins(rules, after, opponent).size()
		if threats > lowest_threats:
			continue

		var score := _score_move(rules, board, after, move, player, opponent)
		if threats < lowest_threats or score > best_score:
			lowest_threats = threats
			best_score = score
			best_moves = [move]
		elif score == best_score:
			best_moves.append(move)

	return best_moves[random.randi_range(0, best_moves.size() - 1)]


# 합법적인 후보마다 한 수만 두고, 현재 스테이지 규칙으로 승리를 판정한다.
func _immediate_wins(rules: Rules, board: Array[int], player: Rules.Cell) -> Array[int]:
	var wins: Array[int] = []
	var win_result := rules.get_win_result(player)
	for move in rules.get_legal_moves(board):
		if rules.evaluate(_simulate(rules, board, move, player)) == win_result:
			wins.append(move)
	return wins


func _simulate(rules: Rules, board: Array[int], move: int, player: Rules.Cell) -> Array[int]:
	var after := board.duplicate()
	rules.apply_move(after, move, player)
	return after


func _score_move(
	rules: Rules, before: Array[int], after: Array[int], move: int,
	player: Rules.Cell, opponent: Rules.Cell
) -> int:
	var score := rules.get_position_value(move) * position_weight
	for line in rules.get_winning_lines():
		var own_marks := _count_open_line_marks(rules, after, line, player)
		if own_marks > 0:
			score += attack_weight * own_marks * own_marks
			score += connection_weight * (own_marks - 1)
			if move in line:
				score += path_weight
		var opponent_before := _count_open_line_marks(rules, before, line, opponent)
		if opponent_before > 0:
			var opponent_after := _count_open_line_marks(rules, after, line, opponent)
			score += defense_weight * (opponent_before - maxi(0, opponent_after))
	return score


# 상대 기호나 차단 칸 때문에 완성할 수 없는 줄은 -1이다. 0은 아직 비어 있는 열린 줄이다.
func _count_open_line_marks(rules: Rules, board: Array[int], line: Array, player: Rules.Cell) -> int:
	var marks := 0
	for index in line:
		if board[index] == player:
			marks += 1
		elif board[index] != Rules.Cell.EMPTY or not rules.can_play(board, index):
			return -1
	return marks
