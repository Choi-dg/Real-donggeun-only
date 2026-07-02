"""워치리스트 전체 파이프라인을 한 번에 실행합니다.

수집(뉴스+시세) -> Claude 요약(팩트만) -> 카카오톡 발송

사용법:
    python run_watchlist.py              # 수집 + 요약 + 카카오톡 발송
    python run_watchlist.py --dry-run    # 발송하지 않고 화면에만 출력 (카카오 설정 전 테스트용)
    python run_watchlist.py --days 7     # 최근 7일 뉴스 수집 (기본 3일)
"""
import argparse
from datetime import datetime, timezone, timedelta

from watchlist_store import load_watchlist
from collect_news import collect_all
from summarize_news import summarize

KST = timezone(timedelta(hours=9))
DISCLAIMER = "※ 뉴스 요약 정보이며 투자 권유가 아닙니다."


def format_price_line(r):
    if r["price"] is None:
        return None
    if r["price"] >= 1000:
        price_str = f"{r['price']:,.0f}"
    else:
        price_str = f"{r['price']:,.2f}"
    line = f"현재가 {price_str}"
    if r["change_pct"] is not None:
        sign = "+" if r["change_pct"] >= 0 else ""
        line += f" (매수가 대비 {sign}{r['change_pct']:.1f}%)"
    return line


def build_message(collected, summary_text):
    today = datetime.now(KST).strftime("%m/%d")
    lines = [f"📈 {today} 보유종목 뉴스 브리핑", ""]

    # 요약 본문에 종목별 시세 한 줄씩 끼워 넣는다
    price_by_name = {r["name"]: format_price_line(r) for r in collected}
    for line in summary_text.splitlines():
        lines.append(line)
        stripped = line.strip("[] ")
        if line.startswith("[") and stripped in price_by_name and price_by_name[stripped]:
            lines.append(price_by_name[stripped])

    lines += ["", DISCLAIMER]
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--dry-run", action="store_true", help="카카오톡 발송 없이 화면 출력만")
    parser.add_argument("--days", type=int, default=3, help="뉴스 수집 기간(일), 기본 3")
    args = parser.parse_args()

    if not load_watchlist():
        print("워치리스트가 비어 있습니다. 먼저 종목을 추가하세요:")
        print("  python add_stock.py 005930 삼성전자 71000 2025-01-15")
        return

    print("1/3 뉴스·시세 수집 중...")
    collected = collect_all(days=args.days)

    print("2/3 Claude로 요약 생성 중...")
    summary_text = summarize(collected)

    message = build_message(collected, summary_text)

    if args.dry_run:
        print("\n--- 발송될 메시지 (dry-run, 실제 발송 안 함) ---")
        print(message)
        print("--- 끝 ---")
        return

    print("3/3 카카오톡 발송 중...")
    from kakao_send import send_to_me
    send_to_me(message)


if __name__ == "__main__":
    main()
