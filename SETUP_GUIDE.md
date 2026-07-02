# 워치리스트 뉴스 알림 — 설정 가이드

보유 종목을 등록해두면, 종목별 뉴스를 수집해 Claude가 팩트 요약을 만들고
카카오톡 "나에게 보내기"로 발송해주는 개인용 자동화입니다.

## 0. 준비물 설치 (처음 한 번)

```
pip install -r requirements.txt
```

## 1. 종목 등록

```
python add_stock.py 005930 삼성전자 71000 2025-01-15
python add_stock.py TSLA 테슬라 250.5
python remove_stock.py TSLA
```

- 형식: `python add_stock.py <티커> <종목명> [매수가] [매수일]`
- 한국 주식은 6자리 코드(005930), 미국 주식은 티커(TSLA)를 쓰면 됩니다.
- 매수가/매수일은 생략 가능. 넣으면 알림에 "매수가 대비 +x.x%"가 표시됩니다.
- watchlist.json 파일을 직접 열어 수정해도 됩니다.

**성공 확인:** "추가 완료" 메시지와 함께 현재 워치리스트 목록이 출력되면 성공.

## 2. 발송 전 테스트 (카카오/Claude 설정 없이 가능)

```
python run_watchlist.py --dry-run
```

**성공 확인:** "발송될 메시지" 아래에 종목별 뉴스 요약(또는 뉴스 제목 목록)이 출력되면 성공.
Claude API 키가 아직 없으면 요약 대신 뉴스 제목 목록이 나옵니다(정상).

## 3. Claude API 키 설정 (뉴스 요약용)

1. https://console.anthropic.com 에서 가입 후 API Keys 메뉴에서 키 발급 (`sk-ant-...`)
2. 터미널에서 환경변수로 설정:
   - Mac/Linux: `export ANTHROPIC_API_KEY=sk-ant-...`
   - Windows(PowerShell): `$env:ANTHROPIC_API_KEY="sk-ant-..."`
3. 다시 `python run_watchlist.py --dry-run` 실행

**성공 확인:** 뉴스 제목 나열이 아니라 종목별 3줄 이내의 요약 문장이 나오면 성공.

- 요약에는 매수/매도 권유, 목표가 같은 투자 판단 표현이 들어가지 않도록
  프롬프트 + 사후 필터로 이중 차단되어 있습니다 (summarize_news.py).
- 사용 모델은 기본 `claude-opus-4-8`이며, 비용을 줄이고 싶으면
  `export CLAUDE_MODEL=claude-haiku-4-5` 로 바꿀 수 있습니다.

## 4. 카카오톡 연동 (처음 한 번)

1. https://developers.kakao.com → 로그인 → [내 애플리케이션] → [애플리케이션 추가]
   - 앱 이름은 아무거나 (예: "내주식알리미")
2. 만든 앱 클릭 → **[앱 키]에서 REST API 키 복사**
3. [플랫폼] → Web 플랫폼 등록 → 사이트 도메인에 `https://localhost` 입력
4. [카카오 로그인] → 활성화 ON → Redirect URI에 `https://localhost` 등록
5. [카카오 로그인] → [동의항목] → **"카카오톡 메시지 전송(talk_message)"** → 이용 중 동의 켜기
6. 터미널에서 토큰 발급:

```
python get_kakao_token.py
```

   화면 안내대로 브라우저 인증 → code 값 붙여넣기 → secrets.json에 자동 저장됩니다.

7. 테스트 발송:

```
python kakao_send.py test
```

**성공 확인:** 내 카카오톡의 "나와의 채팅"에 테스트 메시지가 도착하면 성공.

- secrets.json은 .gitignore에 등록되어 있어 GitHub에 올라가지 않습니다.
- 리프레시 토큰은 약 2개월 유효하며, 스크립트를 주기적으로 실행하면 자동 갱신됩니다.
  오래 안 쓰다 만료되면 `python get_kakao_token.py`를 다시 실행하면 됩니다.

## 5. 전체 실행 (매일 이거 하나만)

```
python run_watchlist.py
```

**성공 확인:** "카카오톡 발송 완료" 메시지가 뜨고, 나와의 채팅에
"📈 보유종목 뉴스 브리핑" 메시지가 도착하면 성공.

- 메시지가 길면 카카오 글자수 제한(200자) 때문에 (1/3), (2/3)처럼 나눠서 옵니다.
- 옵션: `--days 7` (최근 7일 뉴스), `--dry-run` (발송 없이 미리보기)

## 파일별 역할

| 파일 | 역할 |
|---|---|
| watchlist.json | 보유 종목 목록 (티커, 종목명, 매수가, 매수일) |
| add_stock.py / remove_stock.py | 종목 추가/삭제 CLI |
| collect_news.py | 워치리스트 종목만 뉴스(Google News RSS)·시세(yfinance) 수집 — 기존 backend/ 코드 재사용 |
| summarize_news.py | Claude API로 종목별 팩트 요약 (투자 판단 표현 차단) |
| kakao_send.py | 카카오톡 나에게 보내기 발송 (긴 메시지 자동 분할) |
| get_kakao_token.py | 카카오 토큰 최초 발급 도구 |
| run_watchlist.py | 위 전체를 한 번에 실행 |
| secrets.json | 카카오 키/토큰 저장 (git에 안 올라감) |
