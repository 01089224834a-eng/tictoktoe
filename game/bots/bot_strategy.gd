@abstract
extends Resource
## 난이도별 봇이 공유하는 착수 인터페이스다. 화면은 이 함수만 호출한다.

const Rules = preload("res://game/classic_rules.gd")
const NO_MOVE := -1

# @abstract 함수는 난이도별 스크립트가 구현한다. 판은 복사본이며 실제 착수는 세션이 맡는다.
@abstract func choose_move(
	rules: Rules, board: Array[int], player: Rules.Cell, random: RandomNumberGenerator
) -> int
