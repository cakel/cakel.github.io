#!/usr/bin/env bash
# R5 ② 전환 롤백: 새 사이트 → To-Do 사이트(legacy 빌더) 복귀. 비상용, 재실행 가능 (스펙 §12 계약)
# 사용: bash scripts/rollback-todo.sh      # 중간에 실패하면 원인을 고친 뒤 같은 명령을 다시 실행 (끝난 git 단계는 건너뜀)
#       SKIP_PAGES=1 bash scripts/rollback-todo.sh   # 리허설 전용: git 단계만 하고 Pages 설정은 건드리지 않음
main() {                                          # 함수로 감싸 bash가 끝까지 읽은 뒤 실행 (실행 중 git switch가 파일을 바꿔도 안전)
set -euo pipefail
MSG="롤백: To-Do 사이트 복원"                    # 재전환 때 이 메시지로 커밋을 찾음 (바꾸지 말 것)
KEEP=(':!docs' ':!.gitignore' ':!scripts/rollback-todo.sh')   # 지우지 않을 경로 (재실행을 위해 이 스크립트도 남김)
git rev-parse -q --verify 'todo-site-final^{commit}' >/dev/null || { echo "todo-site-final 태그가 없음 — git fetch origin --tags 후 다시 실행"; exit 1; }
git fetch origin
# 1단계 완료 판정은 커밋 제목이 아니라 원격 트리 상태로: .nojekyll 있음 + 워크플로 파일 없음
# rev:path 형식은 Git Bash가 경로 목록으로 오인해 바꾸므로(실측) ls-tree로 확인
remote_done() { [ -n "$(git ls-tree --name-only origin/master -- .nojekyll)" ] && [ -z "$(git ls-tree --name-only origin/master -- .github/workflows/pages.yml)" ]; }
# ── 1단계(git)
if ! remote_done; then
  git diff --quiet && git diff --cached --quiet || { echo "작업 트리에 변경이 있음 — 커밋하거나 치운 뒤 다시 실행"; exit 1; }
  git switch master
  if [ "$(git log -1 --format=%s HEAD)" != "$MSG" ]; then   # 로컬에 롤백 커밋이 이미 있으면(지난번 push 실패) 커밋을 건너뛰고 push만
    git pull --ff-only
    RB=rollback/todo-site-$(date +%Y%m%d%H%M%S)
    git switch -c "$RB"
    git rm -r -q -- . "${KEEP[@]}"                # 남길 경로 외 전부 제거 (.gitignore가 없으면 _site·node_modules가 커밋될 수 있음)
    git checkout todo-site-final -- . "${KEEP[@]}"  # To-Do 사이트 파일 복원 (워크플로 파일 없음)
    touch .nojekyll && git add .nojekyll          # legacy 빌더가 Jekyll을 돌리지 않게 함 (docs의 Liquid 예시로 빌드가 깨지는 것 방지)
    git commit -m "$MSG"
    git switch master
    git merge --ff-only "$RB"
  fi
  git push origin master                          # 워크플로가 없으므로 Actions 실행 없음, 직전 배포가 잠시 유지됨
  git fetch origin
fi
remote_done || { echo "원격 master가 롤백 상태가 아님 — Pages 설정을 바꾸지 않고 중단"; exit 1; }
HEAD_SHA=$(git rev-parse origin/master)
[ "${SKIP_PAGES:-0}" = 1 ] && { echo "SKIP_PAGES: git 단계 완료($HEAD_SHA), Pages 단계 생략 (리허설 전용)"; exit 0; }
# ── 2단계(Pages): 같은 요청을 다시 보내도 결과가 같음
gh api -X PUT repos/cakel/cakel.github.io/pages -f build_type=legacy -f "source[branch]=master" -f "source[path]=/"
gh api -X POST repos/cakel/cakel.github.io/pages/builds   # legacy 빌드 요청
SITE=$(gh api repos/cakel/cakel.github.io/pages --jq .html_url)   # 전용 도메인으로 옮긴 뒤에도 맞는 주소
ST=waiting
for i in $(seq 1 30); do                          # 최대 5분 대기. 이전 빌드의 "built"를 오인하지 않도록 커밋까지 비교
  ST=$(gh api repos/cakel/cakel.github.io/pages/builds/latest --jq 'if .commit == "'"$HEAD_SHA"'" then .status else "waiting" end') || ST=waiting   # 일시적 오류는 재시도
  echo "$ST"
  [ "$ST" = built ] && break; [ "$ST" = errored ] && break
  sleep 10
done
[ "$ST" = built ] || { echo "legacy 빌드가 끝나지 않음($ST) — 원인 확인 후 bash scripts/rollback-todo.sh 다시 실행"; exit 1; }
OK=no
for i in $(seq 1 12); do                          # Pages CDN 캐시(최대 약 10분) 때문에 재시도
  BODY=$(curl -sL "${SITE%/}/?nocache=$(date +%s)") || BODY=""   # 파이프를 쓰지 않음 (pipefail·EPIPE 오판 방지)
  case "$BODY" in *style.css*) OK=yes; echo "To-Do 사이트 확인"; break ;; esac
  sleep 60
done
[ "$OK" = yes ] || { echo "12분 동안 To-Do 사이트가 보이지 않음 — 원인 확인"; exit 1; }
}
main "$@"
