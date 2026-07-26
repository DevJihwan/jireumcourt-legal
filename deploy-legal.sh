#!/usr/bin/env bash
# 앱인토스 약관·개인정보 페이지를 GitHub Pages로 배포하고 콘솔 첨부용 URL을 확보한다.
# 사용법: 치환 완료된 index/privacy/terms/styles가 있는 폴더에서 실행.
#   ./deploy-legal.sh <repo-slug> [gh-account]
#   예) ./deploy-legal.sh photoresize-legal DevJihwan
# 요건: gh(로그인됨), git. 결과: https://<account>.github.io/<repo-slug>/privacy.html
set -euo pipefail
SLUG="${1:?repo slug 필요 (예: photoresize-legal)}"
ACCT="${2:-$(gh api user --jq .login)}"
EMAIL="$(git config user.email 2>/dev/null || echo dl.studio2025@gmail.com)"

[ -f privacy.html ] && [ -f terms.html ] || { echo "privacy.html/terms.html 없음 — 템플릿 치환 먼저"; exit 1; }

git init -q 2>/dev/null || true
git add -A
git -c user.email="$EMAIL" -c user.name="$ACCT" commit -q -m "${SLUG} 개인정보처리방침·서비스 이용약관 공개 페이지" || echo "(커밋 변경 없음)"

if gh repo view "$ACCT/$SLUG" >/dev/null 2>&1; then
  echo "repo 이미 존재 → push만"; git push -q origin HEAD 2>/dev/null || git push -q -u origin HEAD
else
  gh repo create "$ACCT/$SLUG" --public --source=. --push --description "앱인토스 약관·개인정보처리방침 공개 페이지"
fi

BRANCH="$(git rev-parse --abbrev-ref HEAD)"
gh api -X POST "repos/$ACCT/$SLUG/pages" -f "source[branch]=$BRANCH" -f "source[path]=/" >/dev/null 2>&1 \
  || echo "(Pages 이미 활성화됨)"

BASE="https://$(echo "$ACCT" | tr '[:upper:]' '[:lower:]').github.io/$SLUG"
echo "== Pages 빌드 대기 (최대 4분) =="
for i in $(seq 1 20); do
  code=$(curl -s -o /dev/null -w "%{http_code}" "$BASE/privacy.html")
  echo "  try $i: $code"
  [ "$code" = "200" ] && break
  sleep 12
done
echo "== 콘솔 첨부 URL =="
echo "  개인정보 처리방침: $BASE/privacy.html"
echo "  서비스 이용약관:   $BASE/terms.html"
