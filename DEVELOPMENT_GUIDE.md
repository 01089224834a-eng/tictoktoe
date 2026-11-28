# 뇌절 틱택토 개발 가이드

Godot에서 `project.godot`을 열고 `F5`를 누르면 게임을 실행할 수 있다. 1스테이지는 기본 3×3 틱택토다. X가 이기거나 비기면 2스테이지가 열리고, O가 이기면 잠금이 유지된다. 2스테이지에서는 가운데 칸이 막힌다. 해금 상태는 실행 중에 유지되며, 게임을 다시 실행하면 1스테이지부터 시작한다.

## 파일별 역할

| 파일 | 역할 |
| --- | --- |
| `project.godot` | 실행할 메인 씬을 지정한다. |
| `game/main.tscn`, `game/main.gd` | 메인 씬은 화면 노드와 셀 씬 연결을 저장한다. 스크립트는 버튼 입력을 대국에 전달하고 결과를 화면에 반영한다. |
| `game/cell.tscn` | 셀 하나의 원본 `Button` 씬이다. 기본 최소 크기는 64×64이며, 크기와 테마는 이 씬에서 편집한다. |
| `game/game_session.gd` | 현재 보드, 차례, 대국 결과, 스테이지 순서와 해금을 관리한다. |
| `game/classic_rules.gd` | 기본 보드를 만들고 착수 가능 여부, 착수 방식, 승리와 무승부를 정의한다. |
| `game/blocked_center_rules.gd` | 기본 규칙을 상속하고 시작 보드의 가운데 칸을 막는다. |
| `AGENTS.md` | 프로젝트의 작업 방식과 학습을 돕기 위한 주석·에디터 편집 원칙을 정한다. |
| `icon.svg`, `icon.svg.import`, `game/*.gd.uid` | 프로젝트 아이콘과 Godot이 관리하는 가져오기 설정·스크립트 식별자 파일이다. |
| `.editorconfig`, `.gitattributes`, `.gitignore` | 편집기 형식과 Git의 파일 처리·제외 설정을 관리한다. |

## 메인 씬의 노드 구조

```text
Main (Control)
└─ Center (CenterContainer)
   └─ Content (VBoxContainer)
      ├─ StageLabel (Label)
      ├─ StatusLabel (Label)
      ├─ Board (GridContainer)
      │  └─ Cell (Button) × 9 — 실행 중 생성
      ├─ RestartButton (Button)
      └─ NextButton (Button)
```

`Control`은 UI 노드의 바탕이다. `CenterContainer`는 내용을 가운데에 두고, `VBoxContainer`는 자식 노드를 위에서 아래로 쌓는다. `GridContainer`는 셀을 규칙에서 정한 3열로 배치한다. `Label`은 정보를 표시하고 `Button`은 눌렸을 때 `pressed` 신호를 보낸다.

## 버튼을 누르면 일어나는 일

1. `main.gd`의 `_ready()`는 메인 씬이 준비되면 호출된다. 인스펙터에 연결된 `PackedScene`에서 `instantiate()`로 셀을 하나씩 만든다. `bind(index)`가 각 버튼의 `pressed` 신호에 칸 번호를 함께 전달하도록 연결한다.
2. `_on_cell_pressed()`는 `GameSession.play_move()`에 칸 번호를 전달한다. 대국은 `can_play()`로 진행 중인지 확인하고, 현재 규칙에 그 칸에 둘 수 있는지 묻는다.
3. 규칙의 `apply_move()`가 돌을 기록하면 `evaluate()`가 결과를 판정한다. 마지막 빈칸에서 승리할 수 있으므로 승리를 먼저 확인한다. 대국이 계속되면 턴을 넘기고, X 승리나 무승부라면 다음 스테이지를 해금한다.
4. `_refresh_ui()`는 같은 버튼에 칸의 표시 문자와 입력 가능 여부를 반영한다. 재시작과 다음 스테이지 이동도 `restart_stage()`로 보드를 준비한 뒤 이 함수를 호출한다.

`GameSession`과 규칙은 `RefCounted` 객체다. 씬에 붙이는 노드 없이 코드에서 만들어 쓰며, 더 이상 참조하는 곳이 없으면 Godot이 객체를 정리한다. `Cell`과 `Result`는 `enum`으로, 칸 상태와 결과를 이름 있는 정수로 표현한다. 화면에 보이는 문자를 바꿔도 이 값은 그대로이므로 판정에 영향이 없다.

## 에디터에서 직접 바꿀 수 있는 것

| 바꾸고 싶은 것 | 에디터에서 찾는 위치 |
| --- | --- |
| 칸 최소 크기 | `game/cell.tscn` 열기 → `Cell` 선택 → 인스펙터의 `Layout` → `Custom Minimum Size` |
| 칸 배경, 글꼴, 테두리 | `cell.tscn`의 `Cell` → `Theme Overrides`. 평상시, 눌림, 비활성화 등 버튼 상태별로 스타일을 지정할 수 있다. |
| 사용할 셀 씬 | `game/main.tscn` 열기 → 루트 `Main` 선택 → **게임판 표시 → 셀 씬**. 다른 씬을 연결할 때 루트는 `Button`이어야 한다. |
| X, O, 차단 표시 문자 | `Main` → **게임판 표시 → 칸 표시 문자**. X와 O의 문자는 차례와 승리 문구에도 반영된다. |
| 보드 간격과 화면 배치 | `main.tscn`의 `Board`, `Content`, `Center` 선택. 컨테이너의 테마 설정과 배치 속성을 편집한다. |

`@export`는 변수를 인스펙터에 노출한다. `@export_category`는 큰 항목을 만들고 `@export_group`은 관련 변수들을 묶는다. 인스펙터에서 변수 이름에 마우스를 올리면 `##` 주석으로 작성한 용도를 확인할 수 있다. 설정을 저장하고 `F5`로 실행해 확인한다. 게임이 실행 중이면 `F8`로 멈춘 뒤 다시 실행한다.

셀 씬의 기본 `Text`와 `Disabled`는 대국 중 코드가 갱신한다. 보드의 `Columns`도 규칙에 맞춰 설정한다. 화면 속성을 편집할 때는 셀의 최소 크기, 스타일, 메인 씬의 간격 또는 위의 인스펙터 설정부터 바꿔 보면 된다.

## 변형 규칙 추가하기

1. `blocked_center_rules.gd`를 참고해 `classic_rules.gd`를 상속하는 스크립트를 만든다. 초기 배치를 바꾸려면 `create_board()` 안에서 `super.create_board()`로 기본 보드를 만들고 원하는 칸을 수정한다.
2. 착수 제한은 `can_play()`, 착수 시 보드 변화는 `apply_move()`, 승리 조건은 `evaluate()`에서 바꿀 수 있다. 학습용으로는 가운데 칸 대신 모서리 한 칸을 막는 변경부터 시도해 볼 수 있다.
3. `game_session.gd`에서 새 스크립트를 `preload()`하고, `.new()`로 만든 규칙을 `_stages` 배열에 추가한다. 배열의 순서가 플레이 순서다.

**수정 주의** — 현재 판의 인덱스는 다음과 같다. 보드 크기를 바꿀 때는 보드 생성, 화면 배치, `WINNING_LINES`, 변형 규칙의 고정 칸 번호를 함께 검토한다. 메인 씬의 노드 이름이나 경로를 바꿀 때는 `main.gd`의 `@onready` 경로도 맞춘다.

```text
0 1 2
3 4 5
6 7 8
```

새 기능을 추가할 때는 관련 파일과 함수, 노드 구조, 인스펙터에서 편집하는 방법을 이 문서에도 갱신한다.
