"""카카오톡 '나에게 보내기'로 메시지를 발송합니다.

필요한 값 (secrets.json 또는 환경변수):
- kakao_rest_api_key / KAKAO_REST_API_KEY : 카카오 개발자 앱의 REST API 키
- kakao_refresh_token / KAKAO_REFRESH_TOKEN : get_kakao_token.py로 발급받은 리프레시 토큰

테스트 발송:
    python kakao_send.py test
"""
import json
import os
import sys

import requests

SECRETS_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "secrets.json")
TOKEN_URL = "https://kauth.kakao.com/oauth/token"
MEMO_URL = "https://kapi.kakao.com/v2/api/talk/memo/default/send"
TEXT_LIMIT = 190  # 카카오 텍스트 템플릿 제한(200자)보다 여유 있게


def load_secrets():
    secrets = {}
    if os.path.exists(SECRETS_PATH):
        with open(SECRETS_PATH, "r", encoding="utf-8") as f:
            secrets = json.load(f)
    rest_key = os.environ.get("KAKAO_REST_API_KEY") or secrets.get("kakao_rest_api_key")
    refresh_token = os.environ.get("KAKAO_REFRESH_TOKEN") or secrets.get("kakao_refresh_token")
    return rest_key, refresh_token, secrets


def save_refresh_token(secrets, refresh_token):
    secrets["kakao_refresh_token"] = refresh_token
    with open(SECRETS_PATH, "w", encoding="utf-8") as f:
        json.dump(secrets, f, ensure_ascii=False, indent=2)
        f.write("\n")


def get_access_token():
    rest_key, refresh_token, secrets = load_secrets()
    if not rest_key or not refresh_token:
        raise RuntimeError(
            "카카오 설정이 없습니다. SETUP_GUIDE.md를 따라 secrets.json에 "
            "kakao_rest_api_key와 kakao_refresh_token을 넣어주세요."
        )
    resp = requests.post(TOKEN_URL, data={
        "grant_type": "refresh_token",
        "client_id": rest_key,
        "refresh_token": refresh_token,
    }, timeout=20)
    data = resp.json()
    if "access_token" not in data:
        raise RuntimeError(f"카카오 토큰 갱신 실패: {data}")
    # 카카오가 새 리프레시 토큰을 주면 저장해둔다 (기존 토큰 만료 임박 시)
    if data.get("refresh_token") and not os.environ.get("KAKAO_REFRESH_TOKEN"):
        save_refresh_token(secrets, data["refresh_token"])
    return data["access_token"]


def _chunk_text(text, limit=TEXT_LIMIT):
    chunks = []
    current = ""
    for line in text.splitlines():
        while len(line) > limit:
            if current:
                chunks.append(current)
                current = ""
            chunks.append(line[:limit])
            line = line[limit:]
        candidate = f"{current}\n{line}" if current else line
        if len(candidate) > limit:
            chunks.append(current)
            current = line
        else:
            current = candidate
    if current.strip():
        chunks.append(current)
    return chunks


def send_to_me(text):
    """긴 텍스트를 200자 단위로 나눠 '나에게 보내기'로 순서대로 발송합니다."""
    access_token = get_access_token()
    headers = {"Authorization": f"Bearer {access_token}"}
    chunks = _chunk_text(text)
    total = len(chunks)
    for i, chunk in enumerate(chunks, 1):
        body = chunk if total == 1 else f"({i}/{total})\n{chunk}"
        template = {
            "object_type": "text",
            "text": body,
            "link": {"web_url": "https://finance.naver.com", "mobile_web_url": "https://finance.naver.com"},
        }
        resp = requests.post(
            MEMO_URL,
            headers=headers,
            data={"template_object": json.dumps(template, ensure_ascii=False)},
            timeout=20,
        )
        result = resp.json()
        if result.get("result_code") != 0:
            raise RuntimeError(f"카카오톡 발송 실패: {result}")
    print(f"카카오톡 발송 완료 ({total}건)")


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "test":
        send_to_me("워치리스트 알림 테스트 메시지입니다. 이 메시지가 보이면 카카오톡 연동 성공!")
    elif len(sys.argv) > 1:
        send_to_me(sys.argv[1])
    else:
        print(__doc__)
