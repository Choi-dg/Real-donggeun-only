"""워치리스트 종목만 대상으로 뉴스와 시세를 수집합니다.

기존 backend/news.py(Google News RSS 종목별 검색)와
backend/finance.py(yfinance 시세)를 그대로 재사용합니다.

단독 실행하면 수집 결과를 화면에 출력합니다(테스트용):
    python collect_news.py
"""
import sys

from backend.news import fetch_news_for
from backend.finance import fetch_snapshot
from watchlist_store import load_watchlist


def yf_symbol(ticker):
    # 한국 종목(6자리 숫자 코드)은 yfinance에서 .KS(코스피)/.KQ(코스닥) 접미사가 필요
    if ticker.isdigit() and len(ticker) == 6:
        for suffix in (".KS", ".KQ"):
            snap = fetch_snapshot(ticker + suffix)
            if snap.get("price") is not None:
                return ticker + suffix, snap
        return ticker + ".KS", {"price": None}
    return ticker, fetch_snapshot(ticker)


def dedupe_news(rows, limit):
    seen = set()
    out = []
    for row in rows:
        key = row["title"].strip()
        if not key or key in seen:
            continue
        seen.add(key)
        out.append(row)
        if len(out) >= limit:
            break
    return out


def collect_for_entry(entry, days=3, max_news=8):
    ticker = entry["ticker"]
    name = entry.get("name") or ticker

    news_rows = fetch_news_for(ticker, name, days=days)
    news_rows = dedupe_news(news_rows, max_news)

    symbol, snap = yf_symbol(ticker)
    price = snap.get("price")

    change_pct = None
    buy_price = entry.get("buy_price")
    if price is not None and buy_price:
        change_pct = (price - buy_price) / buy_price * 100

    return {
        "ticker": ticker,
        "name": name,
        "symbol": symbol,
        "price": price,
        "buy_price": buy_price,
        "buy_date": entry.get("buy_date"),
        "change_pct": change_pct,
        "news": news_rows,
    }


def collect_all(days=3, max_news=8):
    items = load_watchlist()
    results = []
    for entry in items:
        print(f"[수집] {entry['ticker']} {entry.get('name', '')} ...", file=sys.stderr)
        try:
            results.append(collect_for_entry(entry, days=days, max_news=max_news))
        except Exception as e:
            print(f"[수집 실패] {entry['ticker']}: {e}", file=sys.stderr)
            results.append({
                "ticker": entry["ticker"],
                "name": entry.get("name") or entry["ticker"],
                "symbol": entry["ticker"],
                "price": None,
                "buy_price": entry.get("buy_price"),
                "buy_date": entry.get("buy_date"),
                "change_pct": None,
                "news": [],
                "error": str(e),
            })
    return results


if __name__ == "__main__":
    for r in collect_all():
        price = f"{r['price']:,.2f}" if r["price"] is not None else "조회 실패"
        print(f"\n=== {r['ticker']} {r['name']} (현재가: {price}) ===")
        for n in r["news"]:
            print(f"  - {n['title']}  [{n['source']}]")
        if not r["news"]:
            print("  (수집된 뉴스 없음)")
