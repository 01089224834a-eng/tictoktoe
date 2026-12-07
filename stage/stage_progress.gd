extends Node
## 자동 로드 노드에는 메뉴, 스테이지 맵, 대국 씬이 바뀌어도 같은 대국이 남는다.

const GameSession = preload("res://game/game_session.gd")

var session := GameSession.new()
