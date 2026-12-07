#!/usr/bin/env bash
# 방금 push한 커밋(현재 브랜치·HEAD)의 Actions "pages" 실행을 찾아 끝날 때까지 기다리고 결과를 출력한다.
# 사용: bash scripts/ci-status.sh   (스펙 §3 계약. 붙여 넣어 실행하지 않는다 — exit 1이 대화형 터미널을 닫지 않도록)
REPO=$(gh repo view "$(git remote get-url origin)" --json nameWithOwner --jq .nameWithOwner)   # remote가 여럿이어도 묻지 않게
SHA=$(git rev-parse HEAD); BR=$(git branch --show-current)
[ -n "$BR" ] || { echo "브랜치를 체크아웃한 상태에서 실행하세요(detached HEAD)"; exit 1; }
for i in $(seq 1 12); do
  # 같은 커밋이 다른 브랜치에서 이미 실행됐을 수 있으므로(fast-forward) 브랜치·이벤트까지 지정
  # 워크플로는 이름으로 거름(pages.yml의 name: "pages"). gh run list --json에는 path 필드가 없음(cycle 7 실측)
  # 워크플로 파일 자체가 잘못되면 실행 이름이 파일 경로가 될 수 있으므로 둘 다 허용
  RUN=$(gh run list -R "$REPO" --commit "$SHA" --branch "$BR" --event push --json databaseId,workflowName --jq '[.[] | select(.workflowName == "pages" or (.workflowName | endswith("pages.yml")))][0].databaseId // empty')
  [ -n "$RUN" ] && break; sleep 10                       # run 등록 대기 (최대 2분)
done
[ -n "$RUN" ] || { echo "실행을 찾지 못함"; exit 1; }
gh run watch -R "$REPO" "$RUN" --exit-status; RC=$?                # 끝날 때까지 대기
gh run view -R "$REPO" "$RUN" --json jobs --jq '.jobs[] | "\(.name): \(.conclusion)"'   # master면 deploy가 success인지 확인
[ $RC -eq 0 ] || gh run view -R "$REPO" "$RUN" --log-failed          # 실패할 때만 원인 출력
exit $RC
