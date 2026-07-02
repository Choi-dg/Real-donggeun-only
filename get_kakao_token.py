"""카카오 리프레시 토큰을 처음 한 번 발급받는 도구입니다.

사전 준비 (SETUP_GUIDE.md 참고):
1. developers.kakao.com에서 앱 생성 후 REST API 키 확인
2. 앱 설정 > 플랫폼 > Web에 https://localhost 등록
3. 제품 설정 > 카카오 로그인 활성화, Redirect URI에 https://localhost 등록
4. 동의항목에서 '카카오톡 메시지 전송(talk_message)' 활성화

실행:
    python get_kakao_token.py
"""
import json
import os

import requests

SECRETS_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "secrets.json")
REDIRECT_URI = "https://localhost"


def main():
    secrets = {}
    if os.path.exists(SECRETS_PATH):
        with open(SECRETS_PATH, "r", encoding="utf-8") as f:
            secrets = json.load(f)

    rest_key = secrets.get("kakao_rest_api_key") or input("카카오 REST API 키를 입력하세요: ").strip()

    auth_url = (
        "https://kauth.kakao.com/oauth/authorize"
        f"?client_id={rest_key}&redirect_uri={REDIRECT_URI}"
        "&response_type=code&scope=talk_message"
    )
    print("\n1) 아래 주소를 브라우저에 붙여넣고 카카오 로그인 후 동의해 주세요:\n")
    print(f"   {auth_url}\n")
    print("2) 동의하면 브라우저 주소창이 https://localhost/?code=XXXX 로 바뀝니다.")
    print("   (페이지는 '연결할 수 없음'으로 떠도 정상입니다. 주소창의 code= 뒤 값만 복사하세요.)\n")
    code = input("3) code= 뒤의 값을 붙여넣으세요: ").strip()

    resp = requests.post("https://kauth.kakao.com/oauth/token", data={
        "grant_type": "authorization_code",
        "client_id": rest_key,
        "redirect_uri": REDIRECT_URI,
        "code": code,
    }, timeout=20)
    data = resp.json()
    if "refresh_token" not in data:
        print(f"\n토큰 발급 실패: {data}")
        print("code 값이 만료됐을 수 있습니다(1회용, 수 분 내 사용). 처음부터 다시 시도해 주세요.")
        return

    secrets["kakao_rest_api_key"] = rest_key
    secrets["kakao_refresh_token"] = data["refresh_token"]
    with open(SECRETS_PATH, "w", encoding="utf-8") as f:
        json.dump(secrets, f, ensure_ascii=False, indent=2)
        f.write("\n")

    print("\n발급 성공! secrets.json에 저장했습니다.")
    print("테스트: python kakao_send.py test")


if __name__ == "__main__":
    main()
