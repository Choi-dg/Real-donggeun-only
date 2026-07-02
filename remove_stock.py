"""watchlist.json에서 종목을 삭제합니다.

사용법:
    python remove_stock.py <티커>

예시:
    python remove_stock.py 005930
"""
import sys

from watchlist_store import load_watchlist, save_watchlist, find


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)

    ticker = sys.argv[1].strip().upper()
    items = load_watchlist()
    existing = find(items, ticker)
    if not existing:
        print(f"워치리스트에 없는 종목입니다: {ticker}")
        sys.exit(1)

    items.remove(existing)
    save_watchlist(items)
    print(f"삭제 완료: {ticker} {existing['name']}")
    if items:
        print(f"현재 워치리스트 ({len(items)}종목): " + ", ".join(f"{i['ticker']} {i['name']}" for i in items))
    else:
        print("워치리스트가 비었습니다.")


if __name__ == "__main__":
    main()
