#!/usr/bin/env bash
# 온누리치과의원 홈페이지 → GitHub Pages 배포
# 사용: bash onnuri_site/deploy.sh
# 전제: onnuridentalclinic-ops/onnuridentalclinic-ops.github.io 저장소가 이미 존재해야 함
#       (Pickle GitHub 앱 권한에 administration이 없어 저장소 생성은 사용자가 해야 함)
set -u
REPO="onnuridentalclinic-ops/onnuridentalclinic-ops.github.io"
SITE="https://onnuridentalclinic-ops.github.io/"
cd "$(dirname "$0")" || exit 1

echo "== 0. 저장소 확인 =="
if ! gh api "repos/$REPO" -q '.full_name + " | private=" + (.private|tostring) + " | default_branch=" + (.default_branch // "-")' 2>/dev/null; then
  echo "저장소가 없습니다. https://github.com/new 에서 이름 $REPO 로 생성이 필요합니다."
  exit 2
fi

echo "== 1. 푸시 =="
# 저장소 생성 시 README가 함께 만들어졌다면 그 위로 얹는다
git fetch origin main 2>/dev/null && git rebase origin/main >/dev/null 2>&1 || true
git push -u origin main || exit 3
git log --oneline -1

echo "== 2. Pages 상태 =="
gh api "repos/$REPO/pages" -q '.status + " | " + .html_url + " | branch=" + (.source.branch // "-") + (.source.path // "")' 2>&1 || true

echo "== 3. 접속 검증 (최대 10분, 60초 간격) =="
for i in $(seq 1 10); do
  code=$(curl -s -o /tmp/onnuri.html -w '%{http_code}' "$SITE")
  echo "[$i] HTTP $code  ($(date +%H:%M:%S))"
  if [ "$code" = "200" ] && grep -q '온누리치과의원' /tmp/onnuri.html; then
    echo "OK: $SITE 에서 페이지 본문 확인"
    exit 0
  fi
  sleep 60
done
echo "미게시: 저장소 Settings > Pages 에서 Source=Deploy from a branch / main / (root) 활성화가 필요할 수 있습니다."
exit 4
