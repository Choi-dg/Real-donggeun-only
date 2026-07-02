"""수집된 뉴스를 Claude API로 종목별 팩트 요약합니다.

- "매수/매도하세요", "목표가", "적정 주가" 등 투자 판단 표현은
  프롬프트로 금지하고, 생성 결과에서도 한 번 더 걸러냅니다.
  (유사투자자문업 규제 리스크 회피 목적)
- ANTHROPIC_API_KEY가 없으면 요약 없이 뉴스 제목 목록으로 대체합니다.
"""
import os

CLAUDE_MODEL = os.environ.get("CLAUDE_MODEL", "claude-opus-4-8")

# 이 단어가 포함된 줄은 요약에서 제거 (투자 판단 표현 차단)
BANNED_TERMS = [
    "매수하세요", "매도하세요", "매수 추천", "매도 추천", "매수추천", "매도추천",
    "목표가", "목표주가", "적정 주가", "적정주가", "적정가",
    "지금 사", "지금 팔", "매수 타이밍", "매도 타이밍", "저가 매수",
]

SYSTEM_PROMPT = """당신은 개인 투자자의 보유 종목 뉴스를 정리해주는 요약 비서입니다.

반드시 지켜야 할 규칙:
1. 제공된 뉴스에 실제로 있는 내용만 요약한다. 추측하거나 지어내지 않는다.
2. 투자 판단·권유 표현을 절대 쓰지 않는다. 금지 표현 예:
   "매수하세요", "매도하세요", "목표가", "적정 주가", "저평가", "고평가",
   "지금이 기회", "비중 확대/축소" 등. 전망이나 의견도 쓰지 않는다.
3. "이런 뉴스가 있었다" 수준의 사실 전달만 한다.
   증권사 리포트 관련 뉴스가 있어도 목표가 숫자는 언급하지 않는다.
4. 종목마다 핵심 뉴스를 최대 3개의 불릿(- )으로 요약한다.
   불릿 하나는 60자 이내의 한국어 한 문장으로 쓴다.
5. 요약할 만한 뉴스가 없으면 "- 특별한 뉴스 없음" 한 줄만 쓴다.
6. 출력 형식은 종목마다 아래와 같이 쓴다. 다른 말은 붙이지 않는다.

[종목명]
- 요약1
- 요약2
"""


def _build_user_prompt(collected):
    lines = ["다음은 오늘 수집한 보유 종목별 뉴스입니다. 규칙에 따라 종목별로 요약해 주세요.\n"]
    for r in collected:
        lines.append(f"### {r['name']} ({r['ticker']})")
        if r["news"]:
            for n in r["news"]:
                summary = (n.get("summary") or "").strip()
                item = f"- 제목: {n['title']}"
                if n.get("source"):
                    item += f" (출처: {n['source']})"
                lines.append(item)
                if summary:
                    lines.append(f"  내용: {summary[:300]}")
        else:
            lines.append("- (수집된 뉴스 없음)")
        lines.append("")
    return "\n".join(lines)


def _filter_banned(text):
    kept = []
    removed = 0
    for line in text.splitlines():
        if any(term in line for term in BANNED_TERMS):
            removed += 1
            continue
        kept.append(line)
    return "\n".join(kept).strip(), removed


def _fallback_headlines(collected):
    lines = []
    for r in collected:
        lines.append(f"[{r['name']}]")
        if r["news"]:
            for n in r["news"][:3]:
                lines.append(f"- {n['title'][:60]}")
        else:
            lines.append("- 특별한 뉴스 없음")
        lines.append("")
    return "\n".join(lines).strip()


def summarize(collected):
    """종목별 뉴스 요약 텍스트를 반환합니다. API 키가 없거나 실패하면 제목 목록으로 대체."""
    try:
        import anthropic
    except ImportError:
        print("[요약] anthropic 패키지가 없어 뉴스 제목 목록으로 대체합니다.")
        return _fallback_headlines(collected)

    if not any(r["news"] for r in collected):
        return _fallback_headlines(collected)

    try:
        client = anthropic.Anthropic()
        response = client.messages.create(
            model=CLAUDE_MODEL,
            max_tokens=2000,
            system=SYSTEM_PROMPT,
            messages=[{"role": "user", "content": _build_user_prompt(collected)}],
        )
        text = next((b.text for b in response.content if b.type == "text"), "")
        text, removed = _filter_banned(text)
        if removed:
            print(f"[요약] 투자 판단 표현이 포함된 {removed}개 줄을 제거했습니다.")
        return text or _fallback_headlines(collected)
    except anthropic.AuthenticationError:
        print("[요약] ANTHROPIC_API_KEY가 없거나 잘못되어 뉴스 제목 목록으로 대체합니다.")
        return _fallback_headlines(collected)
    except Exception as e:
        print(f"[요약] Claude API 호출 실패({e}). 뉴스 제목 목록으로 대체합니다.")
        return _fallback_headlines(collected)
