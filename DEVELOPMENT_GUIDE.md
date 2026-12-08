# 뇌절 틱택토 개발 가이드

Godot에서 `project.godot`을 열고 `F5`를 누른다. **게임하기**를 누르면 지그재그 스테이지 맵이 열리고, 처음에는 1번만 선택할 수 있다. 플레이어는 X, Normal 봇은 O로 둔다. 1스테이지에서 플레이어가 이기거나 비기면 가운데 칸이 막힌 2스테이지가 열린다. 3~9번은 새 규칙을 추가할 준비 중인 칸이다. 해금은 메뉴로 돌아가도 유지되고, 게임을 다시 실행하면 1번만 열린 상태로 돌아온다.

## 파일별 역할

| 파일 | 역할 |
| --- | --- |
| `project.godot` | 실행 시 열리는 메인 메뉴 씬을 지정한다. |
| `menu/main_menu.tscn`, `menu/main_menu.gd` | 메인 메뉴의 제목과 세 버튼을 배치하고, 게임하기를 누르면 스테이지 맵을 연다. |
| `menu/menu_button.tscn` | 메인 메뉴 버튼 세 개가 공유하는 원본 씬이다. 최소 크기, 글꼴, 글자 크기를 여기서 함께 수정한다. |
| `menu/menu_background.tscn`, `menu/background_blob.tscn` | 파스텔 배경 도형의 배치와 재사용하는 `Polygon2D` 윤곽을 저장한다. |
| `assets/fonts/Cafe24Ssurround-v2.0.ttf` | 메인 메뉴의 제목과 버튼에 쓰는 글꼴이다. |
| `assets/audio/background_music.tscn` | 메인 메뉴, 맵, 대국에서 함께 쓰는 자동 재생 배경음 씬이다. |
| `assets/audio/Cozy-Game-Loop.ogg`, `.ogg.import` | 배경음과 처음부터 반복하는 가져오기 설정이다. |
| `assets/audio/button_sfx.tscn`, `assets/audio/button_sfx.gd` | 메뉴, 맵, 대국 버튼에서 공통으로 클릭 효과음을 재생한다. |
| `assets/audio/button_click.wav`, `assets/audio/button_click.mp3` | 버튼에 쓰는 PCM WAV와 사용자가 제공한 원본 MP3다. |
| `stage/stage_map.tscn`, `stage/stage_map.gd` | 맵의 제목과 카드, 버튼 9개를 배치한다. 실제 해금 상태에 맞춰 잠금을 표시하고 선택한 대국을 연다. |
| `stage/stage_button.tscn`, `stage/stage_button.gd`, `assets/ui/stage_lock.png` | 스테이지 버튼의 소제목과 본제목을 표시한다. 자물쇠의 `AtlasTexture`는 이미지에서 아이콘 주변만 가져온다. |
| `stage/stage_titles.tres`, `stage/stage_titles.gd` | 스테이지 맵과 대국 화면이 함께 읽는 본제목 목록이다. |
| `stage/stage_path.gd` | 스테이지 버튼의 번호를 매기고 인접한 버튼 중심을 잇는 선을 그린다. |
| `stage/stage_progress.gd` | 메뉴, 맵, 대국이 같은 `GameSession`을 사용하도록 자동 로드에서 대국 객체를 보관한다. |
| `game/main.tscn`, `game/main.gd` | 대국 씬은 화면 노드와 셀 씬 연결을 저장한다. 스크립트는 버튼 입력을 대국에 전달하고 결과를 화면에 반영한다. |
| `game/match_card.tscn`, `game/match_card.gd` | 플레이어와 봇 카드가 공유하는 씬이다. 기호, 이름, 상태와 차례 강조를 표시한다. |
| `game/round_intro.tscn`, `game/round_intro.gd` | `READY?`와 `START!`의 모양, 애니메이션 키, 재생 시간을 관리한다. |
| `game/board_feedback.gd` | 완성된 줄을 그리고 해당 칸에 색을 입히거나, 무승부에 모든 칸을 깜빡이게 한다. |
| `game/result_popup.tscn`, `game/result_popup.gd` | 결과별 색·이모지·문구·행동을 골라 중앙 카드를 띄운다. |
| `ui/window_display.gd` | F11을 받아 테두리 없는 전체화면으로 전환하고 이전 창 모드를 복원한다. |
| `game/bots/bot_strategy.gd` | 난이도별 봇이 구현할 `choose_move()`를 정의한다. |
| `game/bots/normal_bot.gd`, `game/bots/normal_bot.tres` | Normal 봇의 전술과 점수 계산을 구현하고 인스펙터에서 수정할 가중치를 저장한다. |
| `tests/normal_bot_test.gd` | 두 규칙의 봇 판단, 대국 타이머, 시작과 결과 연출, 다음 스테이지 이동을 검증한다. |
| `game/cell.tscn`, `game/board_mark.gd` | 셀의 최소 크기와 기호 노드를 저장한다. 기호 스크립트는 공통 테마 색상으로 대국 칸과 메뉴 장식의 X와 O를 그린다. |
| `ui/game_theme.tres` | 메인 메뉴, 스테이지 맵, 대국 화면이 공유하는 배경, 버튼, 글자, 기호 색상과 간격을 저장한다. |
| `game/game_session.gd` | 현재 보드, 차례, 대국 결과, 스테이지 순서와 해금을 관리한다. |
| `game/classic_rules.gd` | 기본 보드를 만들고 착수 가능 여부, 착수 방식, 승리와 무승부를 정의한다. |
| `game/blocked_center_rules.gd` | 기본 규칙을 상속하고 시작 보드의 가운데 칸을 막는다. |
| `AGENTS.md` | 프로젝트의 작업 방식과 학습을 돕기 위한 주석·에디터 편집 원칙을 정한다. |
| `icon.svg`, `icon.svg.import`, `*.gd.uid` | 프로젝트 아이콘과 Godot이 관리하는 가져오기 설정·스크립트 식별자 파일이다. |
| `.editorconfig`, `.gitattributes`, `.gitignore` | 편집기 형식과 Git의 파일 처리·제외 설정을 관리한다. |

## 메인 메뉴의 노드 구조

```text
MainMenu (Control)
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
         ├─ SettingsButton (Button)
         └─ QuitButton (Button)
```

`MainMenu`와 `Center`는 `Full Rect` 앵커로 부모 영역을 채운다. 앵커는 부모 영역에서 UI의 각 변이 따라갈 위치를 정한다. 창 크기가 바뀌면 `CenterContainer`가 `Content`를 다시 가운데에 배치한다. `Content`는 제목과 버튼 묶음을 세로로 쌓고, `Buttons`는 세 버튼의 간격을 관리한다.

`Decoration`은 제목의 왼쪽 위를 기준으로 놓이고 제목이 움직일 때 함께 이동한다. `Show Behind Parent`를 켜서 글자가 기호 앞에 보이게 한다. X와 O는 보드와 같은 기호 스크립트에서 그린다.

배경 도형은 `Polygon2D` 노드로, 점을 이어 만든 외곽선 안을 색으로 채운다. 각 도형의 부모 `Anchor`가 창에 비례하는 위치를 잡고, 배경의 `Clip Contents`가 창 밖으로 나간 부분을 가린다.

`StartButton`의 `pressed` 신호는 `_on_start_button_pressed()`를 호출하고, `change_scene_to_packed()`로 스테이지 맵을 연다. `QuitButton`을 누르면 `_on_quit_button_pressed()`가 효과음이 끝날 때 `SceneTree.quit()`을 호출하도록 연결한다. `SceneTree`는 현재 실행 중인 씬과 노드를 관리한다. 설정 버튼은 씬에서 `Disabled`로 설정돼 있다.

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
| 메뉴 버튼 세 개의 크기와 글자 크기 | `menu/menu_button.tscn`의 루트 `MenuButton` → `Layout → Custom Minimum Size`, `Theme Overrides → Font Sizes → Font Size` |
| 버튼 문구 | `main_menu.tscn`에서 각 버튼의 `Text`를 편집한다. |
| 버튼 그림자 | 공통 테마의 `MainMenuButton → Styles`에서 상태별 `Shadow Color`, `Shadow Size`, `Shadow Offset`을 조정한다. |
| 배경 도형 색과 크기 | `menu/menu_background.tscn`에서 도형을 선택하고 `Color`와 `Transform → Scale`을 바꾼다. 창에 비례하는 위치는 부모 `Anchor`에서 조정한다. |
| 게임하기 버튼이 여는 씬 | `MainMenu` → **화면 연결 → Stage Map Scene** |

`Ctrl+S`로 저장하고 `F5`로 프로젝트를 실행한다. 창의 폭과 높이를 바꿔 제목과 버튼 묶음이 가운데에 유지되는지 확인할 수 있다.

## 배경음 편집하기

`BackgroundMusic`은 `Project Settings → Globals → Autoload`에 등록된 `AudioStreamPlayer`다. 프로젝트가 시작되면 배경음을 재생하고, 메뉴와 맵, 대국 씬이 교체돼도 같은 재생 노드가 남아 재생 위치가 이어진다.

`assets/audio/background_music.tscn`을 열고 루트 `BackgroundMusic`을 선택한다. 인스펙터의 `Stream`에서 곡을 교체하고 `Volume dB`에서 음량을 조절할 수 있다. 자동 재생은 `Autoplay`에서 바꾼다. 반복 여부를 바꾸려면 OGG를 선택한 뒤 `Import → Loop`를 조정하고 `Reimport`를 누른다.

## 버튼 효과음 편집하기

`ButtonSfx`는 `Project Settings → Globals → Autoload`에 등록된 `AudioStreamPlayer`다. 시작할 때 `_connect_startup_buttons()`가 이미 씬 트리에 올라온 버튼을 찾아 연결한다. 이후에는 `node_added` 신호로 새 화면의 버튼이나 실행 중에 생성되는 대국 칸을 연결한다. 활성 버튼을 누르면 `button_down` 신호가 효과음을 재생한다.

`assets/audio/button_sfx.tscn`을 열고 루트 `ButtonSfx`를 선택한다. 인스펙터의 `Stream`에서 효과음을 교체하고 `Volume dB`에서 음량을 조절한다. `Max Polyphony`는 빠르게 여러 버튼을 눌렀을 때 겹쳐서 재생할 수 있는 소리 수다. 버튼에는 PCM WAV를 연결한다. WAV의 가져오기 설정에서 `Compress → Mode`는 `Disabled`, 반복은 끈 상태로 둔다.

## 스테이지 맵의 노드 구조

```text
StageMap (Control)
├─ Background (Panel)
└─ Scroll (ScrollContainer) → Center → PagePadding → Content
   ├─ Header (VBoxContainer)
   │  ├─ Title (Label)
   │  └─ ProgressLabel (Label)
   ├─ MapPanel (PanelContainer)
   │  └─ StagePath (Control)
   │     └─ Stage01 ~ Stage09 (Button)
   │        └─ Captions (VBoxContainer)
   │           ├─ StageNumber (Label)
   │           └─ StageTitle (Label)
   └─ BackButton (Button)
```

`ScrollContainer`는 창이 작아지면 넘친 영역을 스크롤할 수 있게 한다. `PanelContainer`는 카드 스타일의 여백 안에 `StagePath`를 배치한다. `StagePath`의 `_draw()`는 씬 트리 순서대로 버튼 중심을 잇고, 각 선은 도착 칸의 해금 상태에 따라 색이 달라진다. `@tool`은 에디터에서도 해당 스크립트가 동작하게 해 주므로 버튼을 옮길 때 경로를 함께 볼 수 있다.

`StagePath`의 `_refresh_numbers()`는 같은 씬 트리 순서에 따라 위쪽에 `STAGE 1`, `STAGE 2`와 같은 소제목을 붙인다. 아래쪽 본제목과 대국 화면의 본제목은 `stage_titles.tres`에서 읽고 영어를 대문자로 표시한다. 제목은 첫 항목부터 1스테이지 순서로 나열한다. 글이 버튼 너비보다 길면 말줄임표가 표시되고, 실행 중에는 마우스를 올려 전체 제목을 볼 수 있다.

`StageProgress`는 `Project Settings → Globals → Autoload`에서 등록한 자동 로드 노드다. `stage_map.gd`의 `_ready()`는 이 노드가 보관한 `GameSession`에 해금 상태를 물어보고, 열린 칸의 자물쇠를 숨기고 버튼 신호를 연결한다. `_on_stage_pressed()`는 대국 씬으로 이동하면서 `start_stage()`로 선택한 보드를 준비한다. 대국의 **스테이지 맵** 버튼을 누르면 갱신된 해금 상태를 볼 수 있다.

### 스테이지 맵을 에디터에서 편집하기

| 바꾸고 싶은 것 | 인스펙터에서 찾는 위치 |
| --- | --- |
| 제목과 화면 간격 | `stage/stage_map.tscn`의 `Title` 글꼴과 `Content`의 `Separation` |
| 스테이지별 한 줄 본제목 | 파일시스템에서 `stage/stage_titles.tres` 선택 → 인스펙터의 **Titles**. `0`번째 항목이 1스테이지다. |
| 카드 배경과 안쪽 여백 | `MapPanel` → `Theme Overrides → Styles → Panel` |
| 버튼 위치와 순서 | `StagePath` 아래 각 버튼의 `Layout`. 왼쪽과 오른쪽 앵커를 함께 옮기면 중심이 좌우로 이동한다. 씬 트리 순서가 실제 스테이지 순서다. |
| 경로 색과 두께 | `StagePath` → **이동 경로**의 `Locked Color`, `Unlocked Color`, `Line Width` |
| 자물쇠와 제목 크기 | `stage/stage_button.tscn` 루트의 `Icon`, `Icon Max Width`와 `StageNumber`, `StageTitle`의 `Font Size`. 버튼 크기를 바꾸면 맵에 배치된 버튼의 오프셋도 맞춘다. |
| 열린 칸과 잠긴 칸 색상 | 공통 테마의 `MainMenuButton → Styles → normal`과 `StageButton → Styles → disabled` |

## 공통 테마를 에디터에서 편집하기

파일시스템 패널에서 `ui/game_theme.tres`를 더블클릭하고 하단의 테마 편집기를 연다. 메뉴, 스테이지 맵, 대국 화면과 대국 칸은 같은 `Theme`을 사용한다. `StyleBoxFlat`은 단색 배경, 모서리 반경, 테두리를 편집할 수 있는 스타일 리소스다.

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

`Heading`, `MainMenuButton`, `StageButton`, `BoardCell`, `BoardMark`는 `Theme Type Variation`에 지정한 이름이다. 메인 메뉴 버튼은 `Button`의 글자색을 물려받고 모서리와 그림자 스타일을 따로 지정한다. 열린 스테이지는 `MainMenuButton`의 스타일을 물려받고 잠긴 상태에만 별도 스타일을 쓴다. 대국 칸은 9px 모서리와 옅은 경계선을 사용한다.

## 대국 씬의 노드 구조

```text
Main (Control)
├─ BotTurnTimer (Timer)
├─ Background (Panel)
│  ├─ BlueCorner (Panel)
│  └─ RoseCorner (Panel)
├─ Scroll (ScrollContainer) → Center → PagePadding → Content
│  ├─ StageHeading (VBoxContainer) → StageLabel, StageTitle
│  ├─ Matchup (HBoxContainer) → PlayerCard, Versus, BotCard
│  ├─ BoardArea (MarginContainer)
│  │  ├─ Board (GridContainer) → Cell × 보드 칸 수 → Mark
│  │  └─ BoardFeedback (Control)
│  └─ Actions (VBoxContainer)
│     ├─ RestartButton (Button)
│     └─ NextButton (Button)
├─ BackButton (Button)
├─ RoundIntro (Control) → Veil, Center, AnimationPlayer
├─ ResultPopup (Control) → Shade, Center, ActionButton
├─ LeaveShade (ColorRect)
└─ LeaveConfirmation (ConfirmationDialog)
```

`Control`은 UI 노드의 바탕이다. `CenterContainer`는 내용을 가운데에 두고, `VBoxContainer`는 위아래로, `HBoxContainer`는 좌우로 배치한다. 셀은 실행할 때 현재 보드 데이터의 칸 수만큼 생성되고, `GridContainer`는 규칙에서 정한 열 수에 맞춰 배치한다. 작은 창에서 내용이 넘치면 `ScrollContainer`가 스크롤을 제공한다. 뒤로 가기 버튼은 스크롤 영역 바깥에 있어 항상 상단에 남는다.

## 대국에서 버튼을 누르면 일어나는 일

1. `main.gd`의 `_ready()`는 대국 씬이 준비되면 호출된다. 자동 로드의 대국 객체를 사용하고, 인스펙터에 연결된 `PackedScene`에서 `instantiate()`로 셀을 하나씩 만든다. `bind(index)`가 각 버튼의 `pressed` 신호에 칸 번호를 함께 전달하도록 연결한다.
2. `_on_cell_pressed()`는 X 차례에 `GameSession.play_move()`로 눌린 칸을 전달한다. 대국은 `can_play()`로 진행 여부와 그 칸에 둘 수 있는지를 확인한다.
3. 규칙의 `apply_move()`가 돌을 기록하면 `evaluate()`가 결과를 판정한다. 마지막 빈칸에서 이길 수 있으므로 승리를 먼저 확인한다. 대국이 계속되면 턴을 넘기고, X 승리나 무승부라면 다음 스테이지를 해금한다. 봇도 같은 `GameSession.play_move()`를 사용한다.
4. `_update_turn()`은 `_refresh_ui()`를 호출하고 O 차례라면 `BotTurnTimer`를 시작한다. 0.4~1.0초 사이에 `timeout` 신호가 한 번 발생한다. 이때 `_on_bot_turn_timer_timeout()`은 대국과 차례를 다시 확인하고 봇에게 판의 복사본을 전달한다. 재시작과 다음 스테이지 버튼은 타이머를 정지하고, 맵으로 돌아가면 대국 씬과 함께 타이머가 제거된다.

`_refresh_ui()`는 제목과 보드 상태를 갱신하고, `_refresh_matchup()`은 `show_status()`로 현재 차례의 카드에 강조 스타일을 적용한다. O 차례에는 카드에 **봇 생각 중…**을 표시하고 보드 칸을 잠근다. 카드와 판의 `Mark`는 같은 파스텔 X/O 표시를 사용한다. 대국 중 이미 해금된 다음 스테이지는 하단 버튼으로 이동할 수 있다. 대국이 끝나면 결과 카드에서 다음 행동을 고른다.

뒤로 가기를 누르면 `ConfirmationDialog`가 다른 화면 입력을 막고 나갈지 묻는다. 확인창이 열려 있는 동안 대기 중인 봇 타이머는 일시 정지한다. **계속하기**를 선택하면 남은 시간부터 재개하고, **나가기**를 선택하면 스테이지 맵으로 이동한다.

## 시작 연출을 에디터에서 편집하기

`game/round_intro.tscn`을 연다. `RoundIntro` 루트의 **재생 시간**에서 `Ready Duration`과 `Start Duration`을 조절한다. 기본값은 각각 0.7초와 0.65초다. `ReadyText`, `StartText`에서 문구와 글자 크기, 색을 수정하고 `Veil`의 `Color`에서 배경 덮개의 색과 투명도를 조절한다.

씬 트리의 `AnimationPlayer`를 선택하면 하단 애니메이션 패널에서 `ready`와 `start`를 고를 수 있다. `ReadyMotion`의 `position` 키는 위로 오르는 거리, `StartMotion`의 `scale` 키는 튀어 오르는 크기를 정한다. `modulate:a`는 알파값으로, 0이면 투명하고 1이면 불투명하다. 루트의 재생 시간은 키의 비율을 유지하면서 애니메이션 전체를 빠르게 또는 느리게 재생한다.

`main.gd`의 `_start_round_intro()`는 새로운 스테이지를 열거나 다시 시작할 때 봇 타이머를 정지하고 연출을 재생한다. 덮개가 클릭을 받는 동안 보드, 뒤로 가기, 다시 시작, 다음 스테이지 입력이 잠긴다. `START!`가 끝나면 `finished` 신호가 대국의 `_update_turn()`을 호출한다. 이때 플레이어 X가 먼저 둔다.

## 종료 연출과 결과 카드 편집하기

대국이 끝나면 `_play_result_feedback()`이 현재 규칙의 `get_completed_lines()`를 읽는다. `BoardFeedback`은 완성한 기호를 선으로 연결하고, 그 줄에 속한 칸만 칠한다. 무승부에는 전체 칸을 노란색으로 두 번 깜빡인다. `finished` 신호가 나가면 `ResultPopup`이 중앙에서 커지며 나타난다. `Tween`은 정해진 시간 동안 길이, 크기, 투명도를 조금씩 바꾸는 Godot 기능이다.

승리와 무승부 카드의 버튼은 다음 스테이지를 연다. 마지막으로 구현된 스테이지에서는 **스테이지 맵**으로 돌아간다. 패배 카드의 **다시 도전**은 현재 스테이지를 초기화하고 시작 연출을 다시 재생한다. 종료 연출 중에는 대국 버튼을 잠그고, 카드가 완전히 나타나면 카드의 버튼에 키보드 초점이 간다.

| 바꾸고 싶은 것 | 에디터에서 찾는 위치 |
| --- | --- |
| 선 두께, 칸 강조, 무승부 깜빡임 | `game/main.tscn`의 `BoardArea → BoardFeedback`에서 **보드 효과**, **재생 시간**을 편집한다. 승패 선 색은 `ui/game_theme.tres`의 `BoardMark` 색을 따른다. |
| 카드 색, 이모지, 등장 시간 | `game/result_popup.tscn`의 루트 `ResultPopup`에서 **결과 카드 스타일**, **등장 연출**을 편집한다. |
| 결과 카드 크기와 간격 | `Center/Frame`의 `Custom Minimum Size`, `Center/Frame/Panel/Content`의 `Separation`을 편집한다. |

## 전체화면과 최대화

별도 게임 창에서 `F11`을 누르면 테두리 없는 전체화면으로 바뀐다. 다시 누르면 직전 창 모드로 돌아간다. 창의 최대화 버튼을 누르면 실제 창 크기에 맞춰 UI가 다시 배치된다. 키를 바꾸려면 `Project Settings → Input Map → toggle_fullscreen`을 편집한다.

에디터에서 전체화면을 확인하려면 **Game** 화면의 실행 옵션에서 **Embed Game on Next Play**를 끄고 `F5`로 실행한다. 내장 미리보기에서 창 크기에 맞춰 화면을 써야 할 때는 크기 모드의 **Stretch to Fit**을 선택한다. [Godot 게임 임베딩 문서](https://docs.godotengine.org/en/4.7/tutorials/editor/game_embedding.html)

`GameSession`과 규칙은 `RefCounted` 객체다. 씬에 붙이는 노드 없이 코드에서 만들어 쓰며, 더 이상 참조하는 곳이 없으면 Godot이 객체를 정리한다. `Cell`과 `Result`는 `enum`으로, 칸 상태와 결과를 이름 있는 정수로 표현한다. 화면에 보이는 문자를 바꿔도 이 값은 그대로이므로 판정에 영향이 없다.

## 대국 화면을 에디터에서 편집하기

| 바꾸고 싶은 것 | 에디터에서 찾는 위치 |
| --- | --- |
| 칸 최소 크기 | `game/cell.tscn` 열기 → `Cell` 선택 → 인스펙터의 `Layout` → `Custom Minimum Size` |
| X/O 크기, 두께, 미리보기 | `cell.tscn`의 `Mark` → **기호 모양**에서 `Radius`, `Stroke Width`, `Shape`를 바꾼다. 실행하면 현재 칸 상태가 `Shape`에 반영된다. |
| 사용할 셀 씬 | `game/main.tscn` 열기 → 루트 `Main` 선택 → **게임판 표시 → 셀 씬**. 다른 씬을 연결할 때 루트는 `Button`이어야 한다. |
| X, O, 차단 표시 문자 | `Main` → **게임판 표시 → 칸 표시 문자**. 기본값 X와 O는 보드에서 둥근 기호로 표시된다. 이 설정은 차례와 승리 문구에도 반영된다. |
| 사용할 봇과 생각 시간 | `Main` → **봇 설정**의 `Bot Strategy`, **생각 시간**의 `Minimum Bot Delay`, `Maximum Bot Delay` |
| 스테이지 본제목과 글자 크기 | 본제목은 `stage/stage_titles.tres`의 `Titles`, 크기는 `main.tscn`의 `StageLabel`, `StageTitle` → `Theme Overrides → Font Sizes` |
| 배경 장식 색과 크기 | `BlueCorner`, `RoseCorner`의 `Theme Overrides → Styles → Panel`과 `Layout` |
| 카드 색과 테두리 | `PlayerCard`, `BotCard`의 `Theme Overrides → Styles → Panel`은 대기 상태, **대결 카드 → Active Style**은 현재 차례에 사용한다. |
| 카드 글자와 기호 크기 | `game/match_card.tscn`의 `ParticipantName`, `TurnStatus` 글자 크기와 `Mark`의 `Radius`, `Stroke Width` |
| 보드와 버튼 간격 | `Board`의 `H Separation`, `V Separation`, `Content`와 `Actions`의 `Separation`을 편집한다. 모두 해당 노드의 `Theme Overrides → Constants`에 있다. |
| 대국 화면의 창 배율 | `Main` → **화면 배치 → Layout Reference Size**. 대국 씬에서 사용하는 기준 해상도다. 다른 씬으로 이동하면 프로젝트에서 쓰던 기준을 복원한다. |
| 뒤로 가기 위치와 확인 문구 | `BackButton`의 `Layout`, `LeaveConfirmation`의 `Dialog Text`, `OK Button Text`, `Cancel Button Text` |

`@export`는 변수를 인스펙터에 노출한다. `@export_category`는 큰 항목을 만들고 `@export_group`은 관련 변수들을 묶는다. 인스펙터에서 변수 이름에 마우스를 올리면 `##` 주석으로 작성한 용도를 확인할 수 있다. 설정을 저장하고 `F5`로 실행해 확인한다. 게임이 실행 중이면 `F8`로 멈춘 뒤 다시 실행한다.

셀 씬의 기본 `Text`와 `Disabled`는 대국 중 코드가 갱신한다. 보드의 `Columns`도 규칙에 맞춰 설정한다. 화면 속성을 편집할 때는 셀의 최소 크기, 스타일, 메인 씬의 간격 또는 위의 인스펙터 설정부터 바꿔 보면 된다.

## Normal 봇의 판단과 조절 방법

`choose_move()`는 현재 규칙의 `get_legal_moves()`로 후보를 만든다. `_simulate()`는 후보마다 새 배열을 복사해 `apply_move()`를 호출하고, 즉시 이기는 수는 `evaluate()`로 찾는다. 상대에게 즉시 승리하는 수가 있으면, 각 후보를 가상으로 둔 뒤 상대에게 남은 즉시 승리 수를 센다. 남은 수를 가장 적게 만드는 후보가 우선이다. 그 후보들 또는 일반적인 상황의 모든 후보에서 점수를 비교하며, 최고점이 같으면 난수로 하나를 선택한다.

파일시스템에서 `game/bots/normal_bot.tres`를 열고 인스펙터의 **평가 가중치**를 편집한다. 열린 줄은 현재 착수 가능한 빈칸과 해당 기호로 이루어진 줄이다.

| 설정 | 기본값 | 점수에 반영하는 방식 |
| --- | --- | --- |
| `Attack Weight` | 4 | 내 열린 줄마다 내 기호 수의 제곱에 곱한다. |
| `Connection Weight` | 3 | 내 열린 줄에서 첫 기호 이후 연결한 기호 수에 곱한다. |
| `Defense Weight` | 5 | 상대의 열린 줄에서 가상 착수로 줄어든 상대 기호 수에 곱한다. 막힌 줄은 0개로 계산한다. |
| `Path Weight` | 2 | 이번 후보 칸이 포함된 내 열린 줄마다 더한다. |
| `Position Weight` | 2 | 기본 규칙의 위치 값에 곱한다. 중앙은 2, 모서리는 1, 변의 가운데는 0이다. |

가중치는 전술 우선순위 다음에 적용된다. `Defense Weight`를 높이면 즉시 막아야 할 위협이 없는 차례에도 상대 길을 끊는 수를 더 선호한다. `Position Weight`를 높이면 중앙과 모서리를 더 선호한다. 상대 다음 차례까지만 전술을 검사하므로, 두 개의 승리 길을 만드는 포크에 걸릴 수 있다.

새 난이도를 만들려면 `bot_strategy.gd`를 상속하고 `choose_move()`를 구현한 리소스를 새로 만든다. `@abstract`는 이 함수를 상속한 스크립트에서 구현하게 한다. `game/main.tscn`의 `Bot Strategy`에 리소스를 선택하면 같은 대국 화면과 타이머를 사용한다.

자동 검증은 프로젝트 폴더에서 `godot --headless --path . --script res://tests/normal_bot_test.gd`로 실행한다. Windows에서 Godot을 PATH에 등록하지 않았다면 `godot` 대신 설치 경로의 `*_console.exe`를 실행한다.

## 변형 규칙 추가하기

1. `blocked_center_rules.gd`를 참고해 `classic_rules.gd`를 상속하는 스크립트를 만든다. 초기 배치를 바꾸려면 `create_board()` 안에서 `super.create_board()`로 기본 보드를 만들고 원하는 칸을 수정한다.
2. 착수 제한은 `can_play()`, 착수 시 보드 변화는 `apply_move()`, 승리 조건은 `evaluate()`에서 바꿀 수 있다. 학습용으로는 가운데 칸 대신 모서리 한 칸을 막는 변경부터 시도해 볼 수 있다.
3. `game_session.gd`에서 새 스크립트를 `preload()`하고, `.new()`로 만든 규칙을 `_stages` 배열에 추가한다. 배열 순서가 플레이 순서다. 3~9번은 규칙을 등록하면 앞 스테이지의 결과에 따라 순서대로 열린다.
4. 10번부터는 `stage_map.tscn`의 `StagePath` 아래에 `stage_button.tscn` 인스턴스를 순서대로 추가하고 스케치처럼 다음 칸을 배치한다. 줄을 늘릴 때는 `StagePath`의 `Custom Minimum Size` 높이도 늘린다.

봇도 같은 규칙의 `can_play()`, `apply_move()`, `evaluate()`를 사용한다. 가상 착수에서는 전달된 `board`가 복사본이므로 `apply_move()`는 그 배열에만 변화를 기록한다. 승리 조합이나 전략적으로 좋은 위치가 달라지면 `get_winning_lines()`와 `get_position_value()`도 함께 살펴본다.

**수정 주의** — 현재 판의 인덱스는 다음과 같다. 보드 크기를 바꿀 때는 보드 생성, 화면 배치, `WINNING_LINES`, 변형 규칙의 고정 칸 번호를 함께 검토한다. 메인 씬의 노드 이름이나 경로를 바꿀 때는 `main.gd`의 `@onready` 경로도 맞춘다.

```text
0 1 2
3 4 5
6 7 8
```

새 기능을 추가할 때는 관련 파일과 함수, 노드 구조, 인스펙터에서 편집하는 방법을 이 문서에도 갱신한다.
