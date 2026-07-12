# 터치바 타자게임 (TouchBarRush)

**한국어** · [English](README.en.md)

한컴타자연습의 산성비 감성을 터치바 가로 스트립으로 옮긴 단어 타자 게임.

![단어 러시](docs/screenshot-rush.png)

## 모드

- **단어 러시 — 한글/영어**: 단어가 오른쪽에서 왼쪽으로 흐른다. 왼쪽 방어선을 넘기 전에 정확히 입력하면 제거되고 점수를 얻는다.
- 콤보가 쌓이면 점수가 늘고, 10콤보부터 **피버 모드**가 발동한다.
- 레벨이 오르면 2레인, 테마 변화, 긴 단어, 보스 단어가 등장한다.
- 특수 단어: 전체 제거, 슬로우, 회복, 위험 보너스.
- 판정: PERFECT / GOOD / LATE / MISS.

## 조작

- 플로팅 게임 창을 클릭하고 타이핑한다.
- 터치바를 탭하면 게임 창이 앞으로 온다.
- 단어 러시는 Enter로 입력 버퍼를 비운다. 게임 오버 뒤 Enter는 재시작.
- 게임 중에는 긴장감 배경음이 깔리고, 신기록을 세우면 팡파르가 나온다.

## 빌드

```sh
./build.sh
open TouchBarRush.app
```

첫 실행은 앱을 우클릭 → 열기 → 열기 확인. 별도 권한은 필요 없다.

## 테스트

```sh
.build/release/TouchBarRush --test-engine
.build/release/TouchBarRush --render-sample /tmp/touchbar-rush-samples
```
