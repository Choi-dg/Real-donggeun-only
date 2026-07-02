"""보유 종목을 watchlist.json에 추가합니다.

사용법:
    python add_stock.py <티커> <종목명> [매수가] [매수일]

예시:
    python add_stock.py 005930 삼성전자 71000 2025-01-15
    python add_stock.py TSLA 테슬라 250.5 2025-03-02
    python add_stock.py AAPL 애플            (매수가/매수일 생략 가능)
"""
import sys

from watchlist_store import load_watchlist, save_watchlist, find


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(1)

    ticker = sys.argv[1].strip().upper()
    name = sys.argv[2].strip()
    buy_price = None
    buy_date = None
    if len(sys.argv) >= 4:
        try:
            buy_price = float(sys.argv[3].replace(",", ""))
        except ValueError:
            print(f"매수가는 숫자여야 합니다: {sys.argv[3]}")
            sys.exit(1)
    if len(sys.argv) >= 5:
        buy_date = sys.argv[4].strip()

    items = load_watchlist()
    existing = find(items, ticker)
    entry = {
        "ticker": ticker,
        "name": name,
        "buy_price": buy_price,
        "buy_date": buy_date,
    }
    if existing:
        items[items.index(existing)] = entry
        print(f"업데이트: {ticker} {name}")
    else:
        items.append(entry)
        print(f"추가 완료: {ticker} {name}")

    save_watchlist(items)
    print(f"현재 워치리스트 ({len(items)}종목):")
    for it in items:
        extra = ""
        if it.get("buy_price"):
            p = it["buy_price"]
            extra = f"  매수가 {p:,.0f}" if p == int(p) else f"  매수가 {p:,.2f}"
        if it.get("buy_date"):
            extra += f" ({it['buy_date']})"
        print(f"  - {it['ticker']} {it['name']}{extra}")


if __name__ == "__main__":
    main()
