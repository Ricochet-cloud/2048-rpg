# 합수사: 별조각 여행 (가제)

Godot 4.8 로 만드는 2D 도트 탑뷰 몬스터 수집 RPG. 배틀은 2048 퍼즐로 공격하고 기술 게이지를 채워요.
몬스터·타입·기술 데이터와 몬스터 그림은 [Demon-2048](https://github.com/Ricochet-cloud/Demon-2048) 에서 가져와요.

## 처음 한 번

1. Godot 4.8 을 설치하고 이 폴더의 `project.godot` 을 열어요.
2. 몬스터 그림 복사 (Demon-2048 폴더 위치를 넣어요):
   ```
   node tools/import_demon2048.js C:\My_Project_Pri\2048 --art
   ```
   그림은 저장소에 안 올라가요(.gitignore). 데이터 json 은 올라가요.
3. F5 로 실행. 방향키·WASD 로 걷고, Z·Enter·Space 로 말 걸기.

## 폴더

- `data/` 게임 숫자·대사·맵 (json). 숫자는 여기서만 고쳐요.
- `scripts/autoload/` 전역: `Data`(json 읽기·상성), `Game`(진행·저장·입력 키)
- `scripts/world/` 맵 그리기·걷기·주민, `scripts/ui/` 대화창·화면 패드
- `tools/` Demon-2048 변환 도구, `tests/` 머리 없이 도는 시험

시험: `godot --headless --script res://tests/run_tests.gd`

기획: [docs/개발노트.md](docs/개발노트.md)
글꼴: 갈무리11 (SIL OFL, `assets/fonts/Galmuri-OFL.md`)
