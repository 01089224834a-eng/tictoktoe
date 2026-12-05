# 뇌절 틱택토 개발 가이드

Godot에서 `project.godot`을 열고 `F5`를 누르면 메인 메뉴가 열린다. **게임 시작**을 누르면 1스테이지부터 시작한다. 1스테이지는 기본 3×3 틱택토다. X가 이기거나 비기면 2스테이지가 열리고, O가 이기면 잠금이 유지된다. 2스테이지에서는 가운데 칸이 막힌다. 해금 상태는 실행 중에 유지되며, 게임을 다시 실행하면 1스테이지부터 시작한다.

## 파일별 역할

| 파일 | 역할 |
| --- | --- |
| `project.godot` | 실행 시 열리는 메인 메뉴 씬을 지정한다. |
| `menu/main_menu.tscn`, `menu/main_menu.gd` | 메인 메뉴 씬에 제목, 버튼, 화면 배치를 저장한다. 스크립트는 버튼 신호를 받아 대국 화면을 열거나 게임을 종료한다. |
| `menu/menu_button.tscn` | 메인 메뉴 버튼 네 개가 공유하는 원본 씬이다. 최소 크기, 글꼴, 글자 크기를 여기서 함께 수정한다. |
| `menu/menu_background.tscn`, `menu/background_blob.tscn` | 파스텔 배경 도형의 배치와 재사용하는 `Polygon2D` 윤곽을 저장한다. |
| `assets/fonts/Cafe24Ssurround-v2.0.ttf` | 메인 메뉴의 제목과 버튼에 쓰는 글꼴이다. |
| `assets/audio/Cozy-Game-Loop.ogg`, `.ogg.import` | 메인 메뉴 배경음과 처음부터 반복하는 가져오기 설정이다. |
| `game/main.tscn`, `game/main.gd` | 대국 씬은 화면 노드와 셀 씬 연결을 저장한다. 스크립트는 버튼 입력을 대국에 전달하고 결과를 화면에 반영한다. |
| `game/cell.tscn`, `game/board_mark.gd` | 셀의 최소 크기와 기호 노드를 저장한다. 기호 스크립트는 공통 테마 색상으로 대국 칸과 메뉴 장식의 X와 O를 그린다. |
| `ui/game_theme.tres` | 메인 메뉴, 대국 화면, 대국 칸이 공유하는 배경, 버튼, 글자, 기호 색상과 간격을 저장한다. |
| `game/game_session.gd` | 현재 보드, 차례, 대국 결과, 스테이지 순서와 해금을 관리한다. |
| `game/classic_rules.gd` | 기본 보드를 만들고 착수 가능 여부, 착수 방식, 승리와 무승부를 정의한다. |
| `game/blocked_center_rules.gd` | 기본 규칙을 상속하고 시작 보드의 가운데 칸을 막는다. |
| `AGENTS.md` | 프로젝트의 작업 방식과 학습을 돕기 위한 주석·에디터 편집 원칙을 정한다. |
| `icon.svg`, `icon.svg.import`, `*.gd.uid` | 프로젝트 아이콘과 Godot이 관리하는 가져오기 설정·스크립트 식별자 파일이다. |
| `.editorconfig`, `.gitattributes`, `.gitignore` | 편집기 형식과 Git의 파일 처리·제외 설정을 관리한다. |

## 메인 메뉴의 노드 구조

```text
MainMenu (Control)
├─ MenuMusic (AudioStreamPlayer)
├─ Background (Panel)
│  └─ 각 도형의 Anchor (Control) → Blob (Polygon2D)
└─ Center (CenterContainer)
   └─ Content (VBoxContainer)
      ├─ Title (Label)
      │  └─ Decoration (Control)
      │     ├─ OMark (Control)
      │     └─ XMark (Control)
      └─ Buttons (VBoxContainer)
         ├─ StartButton (Button)
         ├─ StageSelectButton (Button)
         ├─ SettingsButton (Button)
         └─ QuitButton (Button)
```

`MainMenu`와 `Center`는 `Full Rect` 앵커로 부모 영역을 채운다. 앵커는 부모 영역에서 UI의 각 변이 따라갈 위치를 정한다. 창 크기가 바뀌면 `CenterContainer`가 `Content`를 다시 가운데에 배치한다. `Content`는 제목과 버튼 묶음을 세로로 쌓고, `Buttons`는 네 버튼의 간격을 관리한다.

`Decoration`은 제목의 왼쪽 위를 기준으로 놓이고 제목이 움직일 때 함께 이동한다. `Show Behind Parent`를 켜서 글자가 기호 앞에 보이게 한다. X와 O는 보드와 같은 기호 스크립트에서 그린다.

배경 도형은 `Polygon2D` 노드로, 점을 이어 만든 외곽선 안을 색으로 채운다. 각 도형의 부모 `Anchor`가 창에 비례하는 위치를 잡고, 배경의 `Clip Contents`가 창 밖으로 나간 부분을 가린다.

`StartButton`의 `pressed` 신호는 `_on_start_button_pressed()`를 호출한다. 이 함수는 `change_scene_to_packed()`로 인스펙터에 연결된 대국 씬을 연다. `QuitButton`을 누르면 `_on_quit_button_pressed()`가 `get_tree().quit()`를 호출해 게임을 종료한다. `SceneTree`는 현재 실행 중인 씬과 노드를 관리한다. 스테이지 선택과 설정 버튼은 씬에서 `Disabled`로 설정돼 있다.

`MenuMusic`은 메뉴에 들어오면 배경음을 자동으로 재생하는 `AudioStreamPlayer` 노드다. 대국 씬으로 전환할 때 메뉴와 함께 사라져 재생이 멈춘다. 반복 여부는 OGG를 선택하고 `Import → Loop`를 조정한 뒤 `Reimport`를 누르면 바꿀 수 있다.

### 메인 메뉴를 에디터에서 편집하기

파일시스템 패널에서 `menu/main_menu.tscn`을 열고 씬 트리의 노드를 선택한다.

| 바꾸고 싶은 것 | 인스펙터에서 찾는 위치 |
| --- | --- |
| 제목 문구와 크기 | `Title` → `Text`, `Theme Overrides → Font Sizes → Font Size` |
| 제목 장식 위치, 각도, 투명도 | `Title → Decoration`의 `Layout → Transform`과 `Visibility → Modulate` |
| 장식 기호 두 개 함께 확대 | `Title → Decoration → Layout → Transform → Scale`. X와 Y에 같은 값(예: `1.3`)을 입력한다. |
| 장식 기호 하나만 확대 | `OMark` 또는 `XMark` → `Layout → Transform → Size`. 가로와 세로를 함께 늘리면 획까지 비례해서 커진다. |
| 장식 기호 비율과 획 두께 | `OMark`, `XMark` → **기호 모양**의 `Radius`, `Stroke Width`. `Reference Size`는 이 두 값의 기준 크기다. |
| 제목과 첫 버튼 사이 간격 | `Content` → `Theme Overrides → Constants → Separation` |
| 버튼 사이 간격 | `Buttons` → `Theme Overrides → Constants → Separation` |
| 버튼 네 개의 크기와 글자 크기 | `menu/menu_button.tscn`의 루트 `MenuButton` → `Layout → Custom Minimum Size`, `Theme Overrides → Font Sizes → Font Size` |
| 버튼 문구 | `main_menu.tscn`에서 각 버튼의 `Text`를 편집한다. |
| 버튼 그림자 | 공통 테마의 `MainMenuButton → Styles`에서 상태별 `Shadow Color`, `Shadow Size`, `Shadow Offset`을 조정한다. |
| 배경 도형 색과 크기 | `menu/menu_background.tscn`에서 도형을 선택하고 `Color`와 `Transform → Scale`을 바꾼다. 창에 비례하는 위치는 부모 `Anchor`에서 조정한다. |
| 배경음 음량과 자동 재생 | `MenuMusic` → `Volume dB`, `Autoplay`. 음량의 시작값은 `-14 dB`다. |
| 게임 시작 버튼이 여는 씬 | `MainMenu` → **화면 연결 → 게임 씬** |

`Ctrl+S`로 저장하고 `F5`로 프로젝트를 실행한다. 창의 폭과 높이를 바꿔 제목과 버튼 묶음이 가운데에 유지되는지 확인할 수 있다.

## 공통 테마를 에디터에서 편집하기

파일시스템 패널에서 `ui/game_theme.tres`를 더블클릭하고 하단의 테마 편집기를 연다. 메뉴, 대국 화면, 대국 칸의 루트 노드가 같은 `Theme`을 사용한다. `StyleBoxFlat`은 단색 배경, 모서리 반경, 테두리를 편집할 수 있는 스타일 리소스다.

| 바꾸고 싶은 것 | 테마 편집기에서 찾는 위치 |
| --- | --- |
| 화면 배경 | `Panel → Styles → panel`의 `Bg Color` |
| 버튼 기본, Hover, Pressed | `Button → Styles`의 `normal`, `hover`, `pressed`에서 `Bg Color`를 수정한다. 비활성 버튼은 기본 배경을 공유한다. |
| 버튼 모서리 | `Button → Styles`에서 `normal`, `hover`, `pressed`, `focus`의 `Corner Radius`를 함께 수정한다. `focus`는 키보드 초점 테두리다. |
| 메인 메뉴 버튼 스타일 | `MainMenuButton → Styles`에서 상태별 모서리와 아래쪽 테두리, 그림자를 수정한다. |
| 제목과 버튼 글자색 | `Heading → Colors → font_color`와 `Button → Colors`의 상태별 `font_…_color` |
| 대국 칸 모서리와 경계선 | `BoardCell → Styles`의 `normal`, `hover`, `pressed`, `focus`에서 `Corner Radius`와 테두리를 수정한다. |
| 버튼과 칸의 간격 | `VBoxContainer → Constants → separation`과 `GridContainer → Constants`의 `h_separation`, `v_separation`. 보드의 두 간격은 0이다. |
| X와 O 색상 | `BoardMark → Colors`의 `x_color`, `o_color` |

`Heading`, `MainMenuButton`, `BoardCell`, `BoardMark`는 `Theme Type Variation`에 지정한 이름이다. 메인 메뉴 버튼은 `Button`의 글자색을 물려받고 모서리와 그림자 스타일을 따로 지정한다. 대국 칸은 5px 모서리와 옅은 경계선을 사용한다.

## 대국 씬의 노드 구조

```text
Main (Control)
├─ Background (Panel)
└─ Center (CenterContainer)
   └─ Content (VBoxContainer)
      ├─ StageLabel (Label)
      ├─ StatusLabel (Label)
      ├─ Board (GridContainer)
      │  └─ Cell (Button) × 9 — 실행 중 생성
   │     └─ Mark (Control)
      ├─ RestartButton (Button)
      └─ NextButton (Button)
```

`Control`은 UI 노드의 바탕이다. `CenterContainer`는 내용을 가운데에 두고, `VBoxContainer`는 자식 노드를 위에서 아래로 쌓는다. `GridContainer`는 셀을 규칙에서 정한 3열로 배치한다. `Label`은 정보를 표시하고 `Button`은 눌렸을 때 `pressed` 신호를 보낸다.

## 대국에서 버튼을 누르면 일어나는 일

1. `main.gd`의 `_ready()`는 대국 씬이 준비되면 호출된다. 인스펙터에 연결된 `PackedScene`에서 `instantiate()`로 셀을 하나씩 만든다. `bind(index)`가 각 버튼의 `pressed` 신호에 칸 번호를 함께 전달하도록 연결한다.
2. `_on_cell_pressed()`는 `GameSession.play_move()`에 칸 번호를 전달한다. 대국은 `can_play()`로 진행 중인지 확인하고, 현재 규칙에 그 칸에 둘 수 있는지 묻는다.
3. 규칙의 `apply_move()`가 돌을 기록하면 `evaluate()`가 결과를 판정한다. 마지막 빈칸에서 승리할 수 있으므로 승리를 먼저 확인한다. 대국이 계속되면 턴을 넘기고, X 승리나 무승부라면 다음 스테이지를 해금한다.
4. `_refresh_ui()`는 같은 버튼에 칸의 기호와 입력 가능 여부를 반영한다. 기본 셀의 `Mark`는 `show_symbol()`로 X 또는 O를 선택한다. X는 `Polygon2D`로 둥근 외곽선 안을 한 번 채우고, O는 `draw_arc()`로 그린다. 사용자 지정 문자나 차단 표시는 버튼의 `Text`로 표시한다. 재시작과 다음 스테이지 이동도 `restart_stage()`로 보드를 준비한 뒤 `_refresh_ui()`를 호출한다.

`GameSession`과 규칙은 `RefCounted` 객체다. 씬에 붙이는 노드 없이 코드에서 만들어 쓰며, 더 이상 참조하는 곳이 없으면 Godot이 객체를 정리한다. `Cell`과 `Result`는 `enum`으로, 칸 상태와 결과를 이름 있는 정수로 표현한다. 화면에 보이는 문자를 바꿔도 이 값은 그대로이므로 판정에 영향이 없다.

## 대국 화면을 에디터에서 편집하기

| 바꾸고 싶은 것 | 에디터에서 찾는 위치 |
| --- | --- |
| 칸 최소 크기 | `game/cell.tscn` 열기 → `Cell` 선택 → 인스펙터의 `Layout` → `Custom Minimum Size` |
| X/O 크기, 두께, 미리보기 | `cell.tscn`의 `Mark` → **기호 모양**에서 `Radius`, `Stroke Width`, `Shape`를 바꾼다. 실행하면 현재 칸 상태가 `Shape`에 반영된다. |
| 사용할 셀 씬 | `game/main.tscn` 열기 → 루트 `Main` 선택 → **게임판 표시 → 셀 씬**. 다른 씬을 연결할 때 루트는 `Button`이어야 한다. |
| X, O, 차단 표시 문자 | `Main` → **게임판 표시 → 칸 표시 문자**. 기본값 X와 O는 보드에서 둥근 기호로 표시된다. 이 설정은 차례와 승리 문구에도 반영된다. |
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
