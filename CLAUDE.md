# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

A personal stock analysis tool ("나만의 주식 분석 툴") built with Streamlit, deployed on Streamlit Cloud (`Main file path = app.py`). Features: watchlist management, daily valuation snapshots (price, PER, PBR, EV/EBITDA, market cap), Korean-language Google News RSS feed, price charts, and a Kelly criterion calculator. The UI is in Korean.

## Commands

```bash
pip install -r requirements.txt   # install dependencies (Python 3.12, see runtime.txt)
streamlit run app.py              # run the app locally
python -m backend.scheduler       # run the standalone daily refresh scheduler (07:00 Asia/Seoul)
```

There are no tests, linters, or build steps configured.

## Architecture

- **`app.py`** — the entire Streamlit UI: sidebar (watchlist editor + manual "refresh all" button) and four tabs (snapshot table, news feed, price chart, Kelly calculator). Loads `config.yaml` at startup and copies `st.secrets["FMP_API_KEY"]` into the `FMP_API_KEY` env var if present.
- **`backend/`** — plain functions, no classes or global state; every data-store function takes `db_path` as its first argument:
  - `data_store.py` — SQLite layer. Two tables: `quotes` (PK: `ticker, asof` — one snapshot per ticker per UTC day, upserted via `INSERT OR REPLACE`) and `news` (append-only, no dedup).
  - `finance.py` — market data. `fetch_snapshot()` prefers the FMP API (needs `FMP_API_KEY` env var) and falls back to yfinance; price history is yfinance-only. Fetch failures are swallowed and return `None` fields rather than raising.
  - `news.py` — builds a Google News RSS search URL (`ko-KR`/`KR` locale, `"{company_name} OR {ticker} when:{days}d"`) and parses it with feedparser.
  - `kelly.py` — one function, `kelly_fraction(p, r) = p - (1-p)/r`.
  - `scheduler.py` — APScheduler-based standalone process that runs the same refresh logic as the sidebar button daily; not started by the Streamlit app.

The refresh flow (fetch snapshot → upsert quote → fetch news → insert batch) is duplicated in `app.py` (button handler) and `backend/scheduler.py` (`refresh_all`) — keep them in sync when changing it.

## Configuration

- `config.yaml` — watchlist tickers, `company_names` (ticker → display/search name, used to build news queries), `database_path` (default `stocks.db`), `default_price_period`. Note: the `fmp_api_key` field in this file is not read by code — the key comes only from the `FMP_API_KEY` env var / Streamlit secret.
- Timestamps: quote dates (`asof`) use UTC; the scheduler cron runs in `Asia/Seoul`.
