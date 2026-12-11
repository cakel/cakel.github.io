# Spec: 오피스 밸리 지점 소개 사이트

- 상태: **v13 — v12(적대적 검토 10회) + 2026-12-08 사용자 결정(지점별 톡톡 계정) 반영, 구현 기준판** (마지막 보충 2026-12-11: 직원 답변 반영 — 예약 안내·전화 버튼·옮긴 주소 안내)
- 작성일: 2026-12-06
- 근거: [확정된 의도](../intent/officevalley.md)
- 변경 이력
  - v1: 초안 / v2: 미결 질문 결정, GitHub Actions 추가
  - v3: cycle 1 반영. Jekyll 4 + linkinator, 톡톡 URL 확보 후 첫 배포, SEO 필드·도메인 이전·롤백 수정
  - v4: cycle 2 반영. 콘텐츠 검증 플러그인, 브랜치 CI, 롤백 2종, 상담 버튼 include 재설계, 명령어 셸별 분리
  - v5: cycle 3 반영. linkinator skip 패턴, 출력 이스케이프·ID 형식 검증, 검증 플러그인 강화, 권한 한정, 롤백 R5, Lighthouse 판정, 404·메뉴 접근성
  - v6: cycle 4 반영. linkinator 다중 경로 오류(실측) → `--server-root` + 도달성 검사 스크립트, Jekyll의 title 자동 채움 대응(원본 front matter 검사), 모든 텍스트 escape·`map_url` 스킴 검증, 상담 URL을 `capture`로 전달(include 범위 비의존), configure-pages 제거·워크플로 단위 직렬화, 이미지 비율 정책, title·description 중복 검사, 롤백 `.nojekyll`, Lighthouse 기준 일원화
  - v7: cycle 5 반영. 이번부터 수렴 기준 적용(실행으로 확인될 도구 세부는 "구현 시 확인"). check-links를 라이브러리 호출·URL 정규화·CSS 검사 증명으로 확정(실측), Markdown 본문 안전 규칙, T12 배포 확인을 브랜치·이벤트로 구분, 롤백 빌드 상태 대기 루프, linkinator lockfile agy 반영: 선택 항목 nil 허용·예외 처리, `_config.yml` 검증(규칙 0), 메타 누락 검사, 히어로를 배경 이미지 방식으로(모바일 글자 넘침), 롤백 빌드 커밋 대조·태그 선 push, map_url 호스트 목록, wcs 로드 방식
  - v8: cycle 6 반영. 본문 안전을 "원시 HTML·IAL 금지 + 지점 본문 Liquid 끔 + 렌더 후 링크 스킴 허용 목록"으로 재설계(실수 방지 목적), `jekyll serve`의 url 덮어쓰기 대응, 지점 예약 키 금지, `require_talktalk` 플래그, 정적 HTML·이미지 용량 규칙, 성공 기준 1·3·4 범위 정리, `gh run` 조회에서 `--workflow` 제거, 롤백 `.gitignore` 보존
  - v9: cycle 7 반영(이번부터 Claude 단독 검토). `gh run` 조회를 `workflowName`으로(실측: `path` 필드 없음), 상태 확인을 `scripts/ci-status.sh`로, `require_talktalk`은 URL만 강제·`_data/site.yml`로 이동, front matter·데이터 키 허용 목록(오타 검출), BOM 전용 오류, 이미지 경로를 `/assets/images/`로 제한, 본문 자동 링크 허용, `unlinked_html` 매칭 방식 단일화, 롤백 재전환 절차
  - v10: cycle 8 반영. 롤백 서브셸 `set -euo pipefail`·사전 점검·push 확인 후에만 Pages 전환, `unlinked_html`을 단순 문법(파일 접두어·폴더 접두어, 앞 `/` 없는 경로, 대소문자 구분)으로, 문자열 필드는 String 타입 필수(따옴표 없는 0으로 시작하는 전화번호가 8진수로 읽히는 문제), 본문 규칙 9를 kramdown AST 기반으로, og 이미지는 jpg/png만, 아이콘 판정을 `talktalk-icon.html` 하나로
  - v11: cycle 9 반영. 규칙 9의 IAL 판정을 `options[:ial]`·`:ald`로(링크·이미지·제목의 자체 attr은 허용), `{::nomarkdown}`·`{::options}` 금지, 롤백을 재실행 가능한 `scripts/rollback-todo.sh`(2단계, DRY_RUN 리허설)로, `unlinked_html` 접두어 1글자 이상·permalink 금지, 톡톡 아이콘 경로 규칙 통일
  - v12: cycle 10 반영. 롤백 1단계 완료 판정을 원격 트리 상태로(push 실패 후 재실행 가능), 태그 사전 확인, `DRY_RUN`→`SKIP_PAGES`, 확인 URL을 Pages API `html_url`에서, 함수로 감싼 스크립트, 빈 `talktalk_icon` 허용, 블록 IAL·`{::nomarkdown}` 음성 사례
  - v13: **2026-12-08 사용자 결정** — 지점마다 네이버 톡톡 계정이 따로 있음(지점 선택 방식). 지점 front matter에 `talktalk_url`(선택), `_data/site.yml`의 `talktalk_url`은 자기 주소가 없는 지점이 쓰는 공통 예비 주소, 지점 페이지의 플로팅·히어로 버튼은 그 지점 톡톡으로 바로, 메인의 플로팅·히어로·하단 버튼과 404의 플로팅 버튼은 지점 선택 상자(`<details>`, 유효 URL이 있는 지점이 1개면 바로 가는 링크), 분석 이벤트에 `branch`, `require_talktalk`은 지점마다 유효 URL을 강제(§5 규칙 2·8, §6, §7, §8, §10 성공 기준 2, §11 Q9, §12 R2)
  - v13 보충(2026-12-09, 페이지 안 네이버 지도): **사용자 결정** — 지점 페이지 "기본 정보"에 네이버 지도를 넣는다. map.naver.com은 다른 사이트의 iframe 안에서 열리지 않으므로(`X-Frame-Options: DENY`, 실측) 네이버 클라우드 플랫폼 **Maps JavaScript API v3**를 쓴다. `_data/site.yml`에 `naver_maps_client_id`(선택), 지점 front matter에 `map_latlng: [위도, 경도]`(선택). 처음에는 Client ID가 빈 값이고 좌표는 군포점만 있었으나, 아래 "실제 지점 정보" 보충에서 둘 다 채웠다. 둘 다 있을 때만 지도 상자를 출력하고, 지도 스크립트는 상자가 화면 가까이 왔을 때만 받는다(§5 규칙 2·6·8, §6 "지점 페이지"·"페이지 안 지도", §8 "페이지 안 지도 기록", §13). 빈 Client ID에서는 HTML 출력이 전과 같다
  - v13 보충(2026-12-09, 실제 지점 정보): 군포·평택·화성병점의 실제 주소·요금·사진(`.webp`, 공유 미리보기 `og.jpg`)을 네이버 예약 기준으로 넣었다. 사용자가 받은 Client ID `d5y5el52b0`(네이버 클라우드 콘솔에 `https://cakel.github.io`와 `http://localhost:4000`만 등록)을 `naver_maps_client_id`에 넣었고, 지점 파일 4개 모두에 `map_latlng`가 있다. **사용자 결정(임시):** 화성병점점은 소유자가 정할 때까지 회의실 `/hwaseong-byeongjeom/`(톡톡 `wgm3vua`)과 스터디룸 `/hwaseong-byeongjeom-studyroom/`(톡톡 `w4og0o`) 두 페이지로 나눈다. 그래서 지점 페이지는 4개, 전체 HTML 페이지는 6개(메인·404 포함)다. 사진에 찍힌 비밀번호·직원 휴대전화 번호는 흐리게 가린다
  - v13 보충(2026-12-09): 톡톡 버튼·지점 선택 항목을 진한 초록 `#00873d` + 흰 글자로(사용자 결정, §6 디자인 토큰)
  - v13 보충(2026-12-08, 배포 후): 사진 목록 넘침 판정을 `ResizeObserver`로(배포본 TBT 원인 수정, §8 "배포본 성능 진단·수정")
  - v13 보충(2026-12-08, 배포 후): 톡톡 아이콘으로 talk.naver.com 파비콘(192px) 사용 — 사용자 결정(§11 Q4, §12 R3). 템플릿·검증 규칙 변경 없음
  - v13 보충(2026-12-08, PR #1 검토 반영, 6fbd685): 링크 검사 포트 재시도(§3 `check-links`), 지점 페이지 SEO 메타를 `WebPage`로 하고 날짜 메타 제거(`_plugins/seo_undated.rb`, §5), 규칙 9의 `{::options}` 판정 정밀화(`handle_extension`, §5), `main.js`가 실패해도 메뉴가 펼쳐져 보이게 대비(§6). 본문에 "PR #1 검토 결정"으로 표시한 4곳이다. 버전 번호는 v13 그대로 둔다
  - v13 보충(2026-12-09~10): 실제 지점 정보·사진과 페이지 안 네이버 지도(§6 "페이지 안 지도"), 화성병점을 회의실·스터디룸 두 페이지로(§11 Q9), 메인 배경 CC0 사진(`hero.webp`·`hero_image_small`)
  - v13 보충(2026-12-10): 공간 사진 크게 보기 `<dialog>`(§6 지점 페이지), 공간 사진·배경 사진의 휴대폰용 작은 사진 `srcset`(`_plugins/responsive_variant.rb`, §5 이미지 비율 정책), 본문 폰트를 셀프 호스팅 "OV Body"로(§2, §8 "폰트 변경 기록"), master 반영은 PR로만(§4 "기존 파일 처리와 브랜치")
  - v13 보충(2026-12-11, 직원 답변 반영 — [docs/plan-staff-reply.md](../plan-staff-reply.md)): **사용자(운영자) 결정** — 시간 단위 요금·방 번호·비밀번호는 사이트 어디에도 싣지 않는다(검증 규칙이 아니라 콘텐츠 규칙). 스키마: 지점 front matter에 `phone`·`booking[]`(label·url)·`address_label`·`addresses[]`(label·address·map_url), `plans[].booking_url`, `gallery[].label`을 더하고 `plans[].price`를 선택으로(§5). 검증: 규칙 2·4·6·8 확장, **규칙 13**(네이버 예약 주소)·**규칙 14**(옮긴 주소 안내 페이지 `redirects/`) 추가(§5). 템플릿: "요금 안내"(`price-table.html`)를 "예약 안내"(`booking-menu.html`)로, 지점 히어로에 "전화 문의" 버튼, 주소 여러 곳, 사진 위 작은 표시, 오른쪽 아래 플로팅 묶음(`float-buttons.html` = 전화 `phone-float.html` 위 + 톡톡 아래), 아이콘 키 `phone`, 분석 이벤트 `phone_click`, 휴대폰에서 지도 고정(§6). 옮긴 주소 안내 레이아웃 `_layouts/redirect.html`과 링크 검사의 추가 시작 경로(§3). 화성병점 페이지 재구성: `/hwaseong-byeongjeom/`(화성 병점점 — 회의실·스터디룸·사무실, 주소 두 곳)과 `/hwaseong-byeongjeom-reading-room/`(화성 병점점 독서실), 옛 `/hwaseong-byeongjeom-studyroom/`은 새 독서실 주소로 넘겨 줌(§4, §11 Q9). 톡톡 아이콘은 그대로(§11 Q4, §12 R3)

---

## 1. 목표 (Objective)

일반 고객(B2C)이 오피스 밸리의 군포·평택·화성병점 지점 정보를 PC와 모바일에서 확인하고, **어느 페이지에서든 네이버 톡톡으로 바로 상담을 시작**하게 만든다. 톡톡 계정은 지점마다 따로 있다(2026-12-08 사용자 결정): 지점 페이지에서는 그 지점 톡톡으로 바로 가고, 메인·404에서는 지점을 골라 그 지점 톡톡으로 간다.

### 사용자 스토리

| # | 누가 | 무엇을 | 왜 |
|---|---|---|---|
| U1 | 예비 입주자 | 메인에서 지점들을 한눈에 비교하고 싶다 | 내 위치에 맞는 지점을 고르려고 |
| U2 | 예비 입주자 | 지점 페이지에서 사진·요금·위치·교통을 보고 싶다 | 방문이나 문의 전에 판단하려고 |
| U3 | 예비 입주자 / 기존 입주자 | 어느 페이지에서든 톡톡 버튼으로 대화를 시작하고 싶다 | 입주 상담이나 사용 문의를 하려고 |
| U4 | 사이트 소유자 | YAML·Markdown 파일만 고쳐 push하면 내용이 바뀌길 원한다 | 코드 구조를 몰라도 운영하려고 |
| U5 | 사이트 소유자 | 나중에 전용 도메인과 관리자 화면(CMS)을 붙이고 싶다 | 사이트를 다시 만들지 않으려고 |

---

## 2. 기술 스택 (Tech Stack)

| 영역 | 선택 | 이유 |
|---|---|---|
| 정적 사이트 생성 | **Jekyll 4.4** (`github-pages` gem 사용 안 함) | Actions 배포라 허용 목록 제약 없음. Jekyll 3.10 고정·Windows 네이티브 gem 문제·`exclude` 함정 회피 |
| Ruby | **3.3** (로컬: RubyInstaller+DevKit, CI: `ruby/setup-ruby`) | 로컬·CI 버전 일치 |
| 배포 | GitHub Pages + **GitHub Actions** (모든 브랜치 push → 빌드·검사, `master`만 배포) | 검사를 통과해야만 배포. 실패 시 직전 배포 유지 |
| 콘텐츠 검증 | **`_plugins/validate_content.rb`** (Jekyll 훅) + `strict_front_matter: true` | 소유자 편집 실수를 로컬·CI 빌드 실패로 만듦 |
| 링크·이미지 검사 | **linkinator 8.1.0** (`--check-css`)을 감싼 **`scripts/check-links.mjs`** — 로컬·CI 공통 | linkinator 단독 종료 코드로는 "아무것도 검사하지 않음"을 못 잡으므로 도달성까지 확인 |
| 템플릿 | Liquid (`_layouts`, `_includes`) | Jekyll 기본 |
| 스타일 | 순수 CSS 1개 파일 (CSS 변수, Grid/Flex) | 빌드 단순 |
| 스크립트 | 바닐라 JS 최소 사용 (모바일 메뉴, 분석 이벤트, 톡톡 지점 선택, 페이지 안 지도, 사진 크게 보기) | 의존성 없음 |
| 플러그인 | `jekyll-seo-tag`, `jekyll-sitemap` | 메타 태그·sitemap 자동화 |
| 폰트 | 본문 **OV Body** — Pretendard Variable v1.3.9(OFL)를 사이트용으로 줄여 셀프 호스팅(2026-12-10 사용자 결정, 아래 "폰트 변경 기록"). 파일 두 개: `assets/fonts/OVBody-Variable.woff2`(사이트에 쓰는 글자, preload)·`OVBody-Variable-ext.woff2`(나머지 KS X 1001 한글 2,350자·기호, 필요할 때만). 굵기 400~700 가변. OFL 예약 이름 "Pretendard" 때문에 "OV Body"로 개명, 라이선스 `assets/fonts/OFL-Pretendard.txt`, 다시 만들기 `scripts/build-body-font.py` / 제목 목 **Gmarket Sans Bold 1종의 서브셋** (셀프 호스팅, OFL 예약 폰트 이름 조건으로 `"OV Heading"`이라는 이름으로 사용 — R4) | Gmarket Sans는 공식 CDN 없음 |

외부 JS 라이브러리, CSS 프레임워크는 쓰지 않는다. 예외: 분석 ID가 설정된 production 빌드의 GA4(`gtag.js`)·네이버 애널리틱스(`wcslog.js`), Client ID와 좌표가 있는 지점 페이지에서 지도 근처에 왔을 때만 받는 네이버 지도 Maps JavaScript API v3(§6 "페이지 안 지도").

---

## 3. 명령어 (Commands)

명령은 **Git Bash 기준**이다. PowerShell이 다른 경우 따로 적는다.

### 콘텐츠 수정·배포 (소유자)
```bash
git switch feature/officevalley && git pull --ff-only && git merge --ff-only origin/master
git add -A
git commit -m "지점 요금 수정"
git push origin feature/officevalley      # 검사(build)만
gh pr create --base master --head feature/officevalley --title "지점 요금 수정" --body "…"
# PR: build + AI 리뷰(ai-review.yml). 사용자가 GitHub에서 Create a merge commit으로 merge
# merge 뒤 master에서: 빌드(콘텐츠 검증 포함) → 링크 검사 → 배포 (2~3분)
# 검사 실패 시 배포되지 않고 직전 사이트가 유지됨
```
2026-12-10부터 `master`에는 직접 커밋·push하지 않고 PR로만 반영한다(사용자 결정, 소유자 콘텐츠 수정 포함. 예외는 비상 롤백 스크립트와 그 되돌리기 — EDITING.md 15절). github.com 웹 편집기로 고칠 때도 브랜치를 `feature/officevalley`로 바꿔 커밋한 뒤 PR을 연다.

### 빌드·배포 상태 확인 (방금 push한 커밋 기준)
```bash
bash scripts/ci-status.sh        # 현재 브랜치·HEAD 커밋의 실행을 찾아 끝날 때까지 기다리고 결과를 출력
```
`scripts/ci-status.sh` 내용(계약). 붙여 넣어 실행하지 않고 스크립트로 실행한다(실패 시 `exit 1`이 대화형 터미널을 닫지 않도록):
```bash
#!/usr/bin/env bash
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
```
- `gh`가 없는 PC에서는 GitHub 저장소의 **Actions** 탭에서 해당 커밋의 실행을 확인한다.
- 짧은 간격으로 여러 번 push하면 중간 커밋의 대기 실행은 `cancelled`가 될 수 있다(GitHub concurrency 동작). 실패가 아니며, **가장 최근 커밋의 실행**만 보면 된다.

### 로컬 환경 (최초 1회, PowerShell)
```powershell
winget install --id RubyInstallerTeam.RubyWithDevKit.3.3 --exact --silent --accept-package-agreements --accept-source-agreements
# PATH 반영: 새 터미널을 열거나, 현재 셸에서 다시 읽기
$env:Path = [Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [Environment]::GetEnvironmentVariable("Path","User")
ridk install 3                    # MSYS2 + MINGW 개발 도구
bundle install                    # Ruby 3.3에 포함된 bundler 사용
bundle exec jekyll -v             # jekyll 4.4.x 출력 확인
```
다른 PC에서 처음 설정할 때 `bundle install`이 bundler 버전 불일치를 알리면 `gem install bundler -v <Gemfile.lock의 BUNDLED WITH>`를 먼저 실행한다.

### 로컬 미리보기
```bash
bundle exec jekyll serve --livereload --config _config.yml,_config.dev.yml
# → http://127.0.0.1:4000  (_config.yml 변경 시 서버 재시작 필요)
# _config.dev.yml: talktalk_preview: true (URL 없이 상담 버튼 확인용)
```

### 검증 (로컬)
```bash
# 1) 배포와 같은 조건으로 빌드 (dev 설정 미포함). 콘텐츠 검증 실패 시 여기서 멈춤
JEKYLL_ENV=production bundle exec jekyll build

# 2) 링크 검사 (내부 링크·이미지·CSS url(), 외부 링크 제외)
node scripts/check-links.mjs --site _site

# 3) Lighthouse — 터미널 A에서 서버 실행(계속 켜 둠)
python -m http.server 4001 -d _site
#    터미널 B: 측정마다 새 폴더에 저장
OUT=$(cygpath -m "$(mktemp -d)")   # Windows 네이티브 node가 읽을 수 있는 경로(C:/...)로 변환
for page in home gunpo; do
  path=$([ "$page" = home ] && echo "" || echo "$page/")
  for n in 1 2 3; do
    npx --yes lighthouse@13.7.0 "http://localhost:4001/$path" --quiet --chrome-flags="--headless=new" \
      --only-categories=performance,accessibility,seo,best-practices \
      --output=json --output-path="$OUT/lh-$page-$n.json"
  done
done
node scripts/lh-median.mjs --local "$OUT"/lh-*.json   # 판정 규칙은 §8 "Lighthouse 판정"
```
PowerShell에서 production 빌드:
```powershell
try { $env:JEKYLL_ENV = "production"; bundle exec jekyll build } finally { Remove-Item Env:JEKYLL_ENV -ErrorAction SilentlyContinue }
```

### `scripts/check-links.mjs` 동작 (계약)
- **실행 방식:** linkinator 8.1.0을 `package.json` devDependency(+ `package-lock.json`)로 두고 **라이브러리로 import**해 호출한다(`npm ci` 후 `node scripts/check-links.mjs`). CLI를 셸로 띄우지 않는다 — Windows에서 `npx` 직접 실행은 `ENOENT`, `shell: true`는 cmd.exe가 정규식의 `|`·`^`를 해석해 깨진다(cycle 5 실측).
- `--site <dir>`: 경로 `.`과 `404.html`(그리고 아래 옮긴 주소 안내 페이지), `serverRoot: <dir>`, `recurse: true`, `checkCss: true`, 건너뛰기 `^https?://(?!127\.0\.0\.1|localhost)`.
  - **시작 경로마다 `check()`를 따로, 차례로 호출하고 결과(`links`)를 합쳐 판정한다**(`--base`도 같음). 두 경로를 한 번의 호출에 넘기지 않는다: linkinator는 시작 경로마다 `rootPath`를 그 URL로 잡고 `rootPath`로 시작하는 URL만 재귀하며, 한 호출 안에서는 같은 URL을 한 번만 검사한다. 그래서 `404.html`이 `main.css`를 먼저 발견한 실행에서는 `main.css`가 재귀 없이 캐시되어 `url()` 자원이 검사되지 않고 통과 조건 3이 실패했다(T2 실측: 150회 중 15회, 비결정적). 따로 부르면 루트(`.`) 호출이 항상 사이트 전체를 재귀하고 `404.html` 호출은 그 페이지의 링크만 확인하므로 결과가 시작 순서에 좌우되지 않는다.
  - **`--site` 서버 포트는 스크립트가 고른다**(호출마다 빈 포트를 잡아 linkinator `port`로 전달). OS가 주는 임의 포트가 WHATWG fetch "bad port" 목록(5060, 6000, 6665~6669, 10080 등)에 걸리면 Node `fetch`가 접속을 거부해 시작 경로가 상태 0(`fetch failed: bad port`)으로 깨진다. 이 Windows PC의 TCP 동적 포트 범위가 1024~14999라 실제로 생겼다(T2 실측: 1500회 중 5~6회). 목록의 포트는 피한다. 수정 후 같은 프로세스 3000회·스크립트 100회 반복 모두 통과.
  - **포트를 고른 뒤 서버가 뜨기 전 틈 (PR #1 검토 결정, 2026-12-08):** 빈 포트를 확인하고 놓은 뒤 linkinator가 그 포트를 열기까지 사이에 다른 프로그램이 같은 포트를 잡을 수 있다. 그래서 `--site`의 `check()` 호출마다 **최대 3번** 새 포트로 다시 한다. 다시 하는 경우는 둘뿐이다: ① `check()`가 `EADDRINUSE`·`EACCES`·`EADDRNOTAVAIL`로 서버를 열지 못함 ② 시작 경로 자체가 상태 0(응답 없음). 응답을 받은 실패(404 등)나 다른 깨진 링크는 다시 하지 않고 그대로 판정한다(진짜 깨짐을 숨기지 않음). 3번 모두 ②면 마지막 결과로 실패하고, ①이 3번이면 오류로 실패한다. `--self-test`가 이것을 단언한다: 첫 포트를 미리 잡아 두면 두 번째 포트에서 통과, 페이지 안의 없는 링크(404)는 한 번만 검사하고 깨짐 1개로 돌려줌.
  - **옮긴 주소 안내 페이지 (2026-12-11):** `<dir>`의 `.html` 가운데 `<meta http-equiv="refresh">`가 있는 파일(`isRedirectHtml`, `_layouts/redirect.html`이 만든 페이지)은 사이트 안 어디서도 링크되지 않으므로, 루트·404 다음에 이름 순으로 **시작 경로로 더한다.** 그래서 도달성 검사를 통과하고, 화면의 "새 페이지로 이동" 링크(새 주소)도 깨짐 검사를 받는다. `--self-test`가 판정 함수를 단언한다(`http-equiv="refresh"`·대소문자·따옴표 없음 → 예, `name="description" content="refresh"`·`http-equiv="refresh-x"` → 아니오).
  - 경로는 반드시 `serverRoot` 기준 상대 경로로 준다. linkinator는 로컬 경로를 2개 이상 받고 서버 루트가 없으면 현재 폴더를 루트로 잡아 정상 사이트도 실패시킨다(cycle 4 실측).
- `--base <url>`: `<url>`은 끝을 `/`로 정규화. 경로 `<url>`과 `<url>404.html`, `recurse: true`, `checkCss: true`, 건너뛰기 `^https?://(?!<호스트를 정규식 이스케이프>(?:[/:]|$))`. `sitemap.xml`은 HTTP 200이고 `<loc>`가 1개 이상이어야 하며, 아니면 실패.
- **URL 정규화** (결과 비교 전에 적용, cycle 5 실측 기반): 결과 URL은 `--site`에서 `.\`(Windows)·`./`(Linux) 루트와 앞에 `/` 없는 상대 경로(`gunpo/`, `assets/css/main.css`)로, `--base`에서 절대 URL로 나온다. ① 쿼리·프래그먼트 제거 ② `\` → `/` ③ `--base`는 `new URL()`로 파싱해 같은 origin이면 `pathname`만 사용 ④ `.`, `./` → `/`, 그 밖에는 앞에 `/` 붙임 ⑤ `/x/index.html`·`/x/`를 `/x/`로 통일(`/index.html` → `/`), 마지막 구간에 확장자(`.`)가 없는 `/x`만 `/x/`로 바꿈(`/404.html`, `/assets/css/main.css`는 그대로). `_site` 파일 경로도 같은 규칙으로 바꿔 비교한다. 정규화 함수는 Windows·Linux 표기 예시를 단언하는 자체 검사(`--self-test`)를 갖는다.
- **통과 조건** (모두):
  1. 깨진 링크(`state: BROKEN`) 0개.
  2. **도달성:** `--site`는 `<dir>` 안의 모든 `.html` 파일(404 포함, 아래 예외 제외), `--base`는 `sitemap.xml`의 모든 URL + `404.html`이 정규화 후 "OK 결과" 목록에 있다. 하나라도 빠지면 실패(skip 패턴이 내부 링크를 삼키는 회귀와 고립 페이지를 잡음).
     - 예외: `_config.yml`의 `unlinked_html` 목록(§5의 단순 문법, 기본 `google*.html`, `naver*.html`, `admin/` — 검색 엔진 소유 확인 파일, 향후 CMS 관리 화면). 같은 항목은 defaults로 `sitemap: false`, 검증 규칙 10에서도 허용. 매칭 함수는 Ruby·JS가 같은 테스트 벡터(§5)를 자체 검사로 단언한다.
  3. **CSS 검사 증명:** `parent`가 정규화 후 `/assets/css/main.css`인 OK 결과가 1개 이상(CSS에서만 참조하는 자원, 예: `@font-face`의 woff2 또는 CSS 전용 장식 SVG). `main.css` 자체가 OK인 것만으로는 `checkCss`가 꺼진 회귀를 못 잡는다(cycle 5 실측). **preload하는 폰트는 근거가 되지 못한다:** linkinator는 같은 URL을 한 번만 검사하므로 HTML의 `<link rel="preload">`에서 먼저 발견된 woff2는 `parent`가 HTML 페이지가 된다(T2 실측). 그래서 근거 자원은 CSS 전용 장식 SVG `/assets/images/common/pattern-grid.svg`(`main.css`의 `--pattern-grid`)다.
- 실패 시 깨진 링크와 누락 페이지를 한국어로 출력하고 종료 코드 1.
- **한계:** Windows 로컬 서버는 대소문자가 틀린 경로도 200으로 응답한다(cycle 5 실측). 대소문자 일치는 front matter 경로는 검증 규칙 5가, 나머지(템플릿·CSS·본문)는 **Linux CI의 링크 검사**가 보장한다.

### 검증 (배포본)
```bash
node scripts/check-links.mjs --base https://cakel.github.io/
curl -sI http://cakel.github.io/ | grep -iE '^(HTTP/|location:)'   # 301 + Location: https://cakel.github.io/
# Lighthouse: 위 반복문의 주소를 https://cakel.github.io/ 로 바꾸고 lh-median.mjs를 --prod로 실행
```

---

## 4. 프로젝트 구조 (Project Structure)

```
cakel.github.io/
├── _config.yml                 # ★(드묾) 사이트 제목·태그라인·설명·url, 컬렉션, defaults, 플러그인, exclude
├── _config.dev.yml             # 로컬 전용 (talktalk_preview). 배포 빌드에 쓰지 않음
├── _plugins/validate_content.rb # 콘텐츠 검증 훅
├── _plugins/seo_undated.rb     # 지점 페이지의 seo-tag 날짜 메타 끄기 (§5 "SEO 메타(지점 페이지)")
├── scripts/
│   ├── check-links.mjs         # linkinator 래퍼 (로컬·CI 공통)
│   ├── ci-status.sh            # 방금 push한 커밋의 Actions 실행 결과 확인
│   ├── rollback-todo.sh        # R5 ② 전환 롤백 (비상용, 재실행 가능)
│   └── lh-median.mjs           # Lighthouse JSON → 중앙값·진단
├── package.json / package-lock.json  # 검사 도구(linkinator 8.1.0) 고정. CI는 npm ci
├── Gemfile / Gemfile.lock      # Jekyll 4.4 + 플러그인. lock 플랫폼: x64-mingw-ucrt, x86_64-linux, x86_64-linux-gnu
├── .gitignore                  # _site/, .jekyll-cache/, .jekyll-metadata, vendor/, .bundle/, node_modules/, .DS_Store, Thumbs.db, desktop.ini
├── .gitattributes              # * text=auto eol=lf
├── .github/workflows/pages.yml # CI/CD (빌드·검사, master면 배포)
├── .github/workflows/ai-review.yml # PR AI 코드 리뷰
├── index.html                  # 메인 (layout: home, title 없음 — §5)
├── 404.html                    # 404 (고유 title·description, sitemap 제외, noindex)
├── _data/
│   ├── site.yml                # ★ 톡톡 공통 예비 URL·require_talktalk·아이콘, 연락처, 사업자 정보, 분석 ID
│   └── home.yml                # ★ 메인 문구 (히어로, 장점, FAQ, 하단 CTA)
├── _branches/                  # ★ 지점 컬렉션 — 파일 1개 = 지점 페이지 1개 (하위 폴더 금지), 지점별 톡톡 URL 포함
│   ├── gunpo.md
│   ├── pyeongtaek.md
│   ├── hwaseong-byeongjeom.md
│   └── hwaseong-byeongjeom-reading-room.md   # 2026-12-11 hwaseong-byeongjeom-studyroom.md에서 이름 바꿈
├── redirects/                  # 옮긴 주소 안내 페이지(검증 규칙 14). hwaseong-byeongjeom-studyroom.html
├── _layouts/  default.html · home.html · branch.html · redirect.html
├── _includes/ head.html · header.html · footer.html · analytics.html · icon.html
│              talktalk-url.html · talktalk-link.html · talktalk-picker.html · talktalk-icon.html · talktalk-button.html · talktalk-float.html
│              float-buttons.html · phone-float.html
│              branch-card.html · booking-menu.html · gallery.html · faq.html
├── assets/
│   ├── css/main.css
│   ├── js/main.js
│   ├── fonts/                  # (R4 ②) OVHeading-Bold.woff2(Gmarket Sans Bold 서브셋) + OFL-GmarketSans.txt, 본문 OVBody-Variable.woff2·OVBody-Variable-ext.woff2(§2) + OFL-Pretendard.txt
│   └── images/
│       ├── common/             # hero.webp·hero-800.webp(2026-12-11부터 군포점 공용 공간 사진), og.png, favicon.svg, pattern-grid.svg(CSS 전용 장식), talktalk.png(2026-12-11: 눈 두 개 말풍선, 사장님 요청, Q4), talktalk-n-backup.png(이전 N 아이콘 백업)
│       └── branches/<slug>/    # 지점별 사진: thumb.webp, hero.webp·hero-800.webp, og.jpg, <번호>-<이름>.webp·-600.webp
└── docs/                       # 의도·스펙·수정 가이드. 빌드 제외(사이트에는 안 나옴)
                                #  ※ 저장소가 public이라 GitHub에서는 누구나 볼 수 있음
```

★ = 소유자가 콘텐츠 수정 시 건드리는 파일. 소유자가 `_config.yml`에서 고치는 것은 브랜드명·태그라인·사이트 설명뿐이다(SEO 플러그인이 읽는 위치). `unlinked_html` 등 나머지는 개발자용.

### 역할별 규칙
| 변경 종류 | 누가 | 필수 확인 |
|---|---|---|
| 콘텐츠 (★ 파일, 이미지) | 소유자 | CI 검사(콘텐츠 검증 + 링크)로 충분. 로컬 미리보기는 권장 |
| 레이아웃·CSS·JS·설정·워크플로 | 개발자 | push 전 로컬 production 빌드 + 링크 검사 + 화면 확인 필수 |

### URL과 슬러그 규칙

| 페이지 | URL |
|---|---|
| 메인 | `/` |
| 군포점 | `/gunpo/` |
| 평택점 | `/pyeongtaek/` |
| 화성 병점점 | `/hwaseong-byeongjeom/` |
| 화성 병점점 독서실 | `/hwaseong-byeongjeom-reading-room/` |
| (옮긴 주소 안내) | `/hwaseong-byeongjeom-studyroom/` → `/hwaseong-byeongjeom-reading-room/` (`redirects/`, sitemap 제외) |
| 404 | `/404.html` |

- 지점 파일명 = 슬러그 = URL. **영문 소문자·숫자·하이픈만**, 확장자 `.md`, `_branches/` 바로 아래에만.
- 예약어 금지: `assets`, `docs`, `404`, `index`, `sitemap`, `robots`, `feed`, `scripts`, `admin`, 그리고 `google`·`naver`로 시작하는 이름(`unlinked_html` 패턴과 겹치지 않게).
- 위 규칙은 콘텐츠 검증 플러그인이 강제한다(§5).
- 지점 삭제(폐점)는 허용하되 **최소 1개**는 있어야 한다(검증 규칙 1). 세 지점의 존재는 강제하지 않는다.
- 슬러그를 바꾸면 옛 주소마다 `redirects/<옛 슬러그>.html`(front matter `permalink`·`redirect_to`·`title`·`description`)을 둔다. `_config.yml` defaults가 `redirects/`에 `layout: redirect`, `sitemap: false`를 준다(검증 규칙 14, 2026-12-11).

### 기존 파일 처리와 브랜치
- 작업은 `feature/officevalley` 브랜치에서 한다. T12 전까지 **`master`는 동결**(소유자의 github.com 편집 포함). 동결 중 `master`에 push하면 legacy 빌더가 공개 배포하기 때문이다. T12는 2026-12-08에 끝났고, 2026-12-10부터 모든 변경(소유자 콘텐츠 수정 포함)은 master에 직접 push하지 않고 `feature/officevalley` → `master` PR로만 반영한다(AI 리뷰 `.github/workflows/ai-review.yml` 뒤 사용자가 merge commit으로 머지, HANDOFF §4).
- T1에서 `git ls-files`로 전체 목록을 확인하고, `docs/`를 제외한 To-Do 사이트 파일(현재 `index.html`, `style.css`, `js/`, `img/`)을 삭제한다.
- To-Do 사이트의 마지막 커밋 `8ef7c51`에 T1에서 태그 `todo-site-final`을 붙인다(전환 롤백 기준점, R5).

---

## 5. 데이터 모델 (콘텐츠 스키마)

### `_config.yml` (발췌)
```yaml
title: 오피스 밸리                       # ★ 브랜드명 (단일 출처)
tagline: 경기 남부 공유오피스            # ★ 메인 <title> 뒷부분
description: 군포·평택·화성병점 등 경기 남부에서 바로 시작하는 공유오피스  # ★ 기본 meta description
url: https://cakel.github.io             # 도메인 이전 시 이 값만 변경
baseurl: ""                              # 항상 빈 값 (루트 배포 전용)
lang: ko-KR                              # <html lang>에 사용. seo-tag는 og:locale을 ko_KR로 변환
strict_front_matter: true                # front matter YAML 오류 시 빌드 실패
collections:
  branches:
    output: true
    permalink: /:name/
defaults:
  - scope: { path: "", type: branches }
    values: { layout: branch, render_with_liquid: false, seo: { type: WebPage } }   # 본문 Liquid 끔(레이아웃 Liquid는 정상). seo.type: 지점은 글(BlogPosting)이 아닌 WebPage (날짜 메타는 _plugins/seo_undated.rb가 끔)
  - scope: { path: "" }
    values: { image: /assets/images/common/og.png }
  - scope: { path: "google*.html" }       # unlinked_html의 각 항목과 1:1로 둠 (규칙 0이 대조)
    values: { sitemap: false }
  - scope: { path: "naver*.html" }
    values: { sitemap: false }
  - scope: { path: "admin/" }            # 끝의 / 필수 (Jekyll defaults는 *가 없으면 접두어 비교라 admin-x.html까지 걸림)
    values: { sitemap: false }
  - scope: { path: "redirects/" }        # 옮긴 주소 안내 페이지(2026-12-11, 검증 규칙 14)
    values: { layout: redirect, sitemap: false }
unlinked_html: ["google*.html", "naver*.html", "admin/"]   # 개발자용. 어디서도 링크되지 않아도 되는 HTML
```
- **`unlinked_html` 문법(glob 아님):** 항목은 두 종류뿐이다. ① `이름*.html` — 사이트 루트에 있고, 파일 이름이 `이름`으로 시작하고 `.html`로 끝나는 파일 ② `폴더/` — 사이트 루트 바로 아래 한 구간 폴더(`admin/`; `a/b/` 같은 중첩 폴더 항목은 형식 오류)의 아래 모든 파일(깊이 무관). 비교 대상은 **앞의 `/`를 뗀 사이트 기준 경로**(예: `google123.html`, `admin/preview/index.html`)이고 **대소문자를 구분**한다. Ruby(검증 규칙 0·10)와 JS(`check-links.mjs`)는 같은 함수를 각자 구현하고 같은 테스트 벡터를 자체 검사로 단언한다: `google123.html`→예, `Google123.html`→아니오, `sub/google1.html`→아니오, `admin/index.html`→예, `admin/a/b.html`→예, `admin-x.html`→아니오, `administrator/x.html`→아니오.
```yaml
kramdown:                         # T5 결정: 지점 본문(Markdown) 제목 처리
  auto_id_prefix: "c-"             # 본문 제목 자동 id가 레이아웃 고정 id(info-title 등)와 겹치지 않게 함
  header_offset: 1                 # 본문 "##" → <h3> ("지점 소개" <h2> 아래 단계)
plugins: [jekyll-seo-tag, jekyll-sitemap]
exclude: [docs/, scripts/, README.md, Gemfile, Gemfile.lock, package.json, package-lock.json, node_modules/, vendor/, .bundle/, _config.dev.yml]
```
- **지점 본문 제목 (T5 결정):** 위 `kramdown` 설정으로 본문 제목의 자동 id는 모두 `c-`로 시작해(실측: `## 이런 분께 맞아요` → `<h3 id="c-이런-분께-맞아요">`, `## Gallery Title` → `id="c-gallery-title"`) 레이아웃의 고정 id와 겹치지 않는다. 레이아웃 고정 id는 `c-`로 시작하지 않게 짓는다. 본문 `##`은 `<h3>`, `#`은 `<h2>`가 되므로 수정 가이드(T10)는 본문 소제목에 `##`을 쓰고 `#`은 쓰지 말라고 안내한다.
- **메인 `<title>`:** jekyll-seo-tag는 페이지에 `title`이 없는 홈에서 "사이트 title | tagline"을 만든다. 그래서 `index.html`에는 **`title`을 두지 않는다**(두면 "페이지 title | 사이트 title"로 순서가 뒤집힘). T8에서 결과가 다르면 `head.html`에서 홈만 `{% seo title=false %}`로 바꾸고 `<title>{{ site.title | escape }} | {{ site.tagline | escape }}</title>`을 직접 출력한다. **T8 실측(jekyll-seo-tag 2.9.1, Jekyll 4.4.1):** 그냥 `{% seo %}`로 메인 `<title>오피스 밸리 | 경기 남부 공유오피스</title>`, 지점 `군포점 | 오피스 밸리`, 404 `페이지를 찾을 수 없습니다 | 오피스 밸리`가 나와 대안은 적용하지 않았다.
- **SEO 메타(지점 페이지) — 글이 아니라 웹페이지 (PR #1 검토 결정, 2026-12-08):** 지점 문서는 컬렉션 문서라 front matter에 `date`가 없어도 Jekyll 4.4.1이 빌드 시각(`site.time`)을 `date`로 준다. jekyll-seo-tag 2.9.1은 `page.date`가 있으면 `og:type`을 `article`로 바꾸고 `article:published_time`·`article:modified_time`, JSON-LD `@type: BlogPosting`·`datePublished`·`dateModified`·`mainEntityOfPage`를 넣었다 — 배포할 때마다 바뀌는 빌드 시각이 "게시 시각"으로 나가고, 지점 소개를 블로그 글로 알리게 된다. 결정: 지점 페이지는 **`og:type` `website`, JSON-LD `@type` `WebPage`, 날짜 메타 없음**.
  - `@type`은 `_config.yml` defaults의 `seo: { type: WebPage }`(seo-tag가 공식 지원하는 설정)로 정한다. `seo`는 defaults에만 두는 값이라 소유자가 지점 파일에 쓰는 키(검증 규칙 2의 허용 목록)와는 무관하다.
  - 날짜는 설정으로 끌 수 없다(`date: null`을 줘도 `Document#date`가 다시 `site.time`을 채움). 그래서 `_plugins/seo_undated.rb`가 seo-tag의 `Drop`에 `prepend`해 **`branches` 컬렉션 문서일 때만** `date_published`·`date_modified`를 `nil`로 돌려준다. 그러면 seo-tag 템플릿이 `og:type` `website`를 출력하고 `article:*`·`datePublished`·`dateModified`를 출력하지 않는다. 문서의 `date` 자체는 건드리지 않는다.
  - 이 패치는 seo-tag 2.9.x의 내부 메서드에 기대므로, 버전이 2.9.x가 아니거나 메서드가 없으면 **빌드를 멈춘다**(조용히 무시되어 문제가 되살아나지 않게). seo-tag를 올릴 때 새 `drop.rb`를 보고 이 파일을 다시 맞춘다.
  - 메인·404는 원래 `date`가 없어 `website`·`WebSite`/`WebPage`가 나오던 그대로다(변경 전후 production 빌드의 `index.html`·`404.html`이 바이트 단위로 같음).
  - 남은 점(이번 결정 범위 밖): jekyll-sitemap은 지점 URL의 `<lastmod>`를 여전히 `site.time`(빌드 시각)으로 쓴다.

### `_data/site.yml`
```yaml
talktalk_url: ""          # 선택. 공통 예비 주소 — 자기 talktalk_url이 없는 지점이 대신 쓴다(2026-12-08 사용자 결정). 지금은 빈 값
                          # 형식: 네이버가 준 상담 링크 그대로 https://talk.naver.com/ct/xxxxxx (?frm=… 같은 쿼리 허용)
require_talktalk: true    # true + production 빌드에서 유효 URL(지점 talktalk_url, 없으면 위 공통 주소)이 없는 지점이 있으면 빌드 실패
                          # (상담 버튼이 조용히 사라지는 것 방지). 2026-12-08에 true로 바꿈(지점별 URL 입력과 함께, 첫 배포 조건)
                          # false면 유효 URL이 없는 지점만 상담 버튼이 빠진다. 공식 아이콘 누락은 항상 경고만
talktalk_icon: /assets/images/common/talktalk.png   # 네이버 공식 아이콘. 파일이 없으면 임시 버튼(경고만 출력)
talktalk_icon_size: [56, 56]                        # 공식 아이콘의 표시 크기 [가로, 세로] (원본 비율, R3 가이드 우선)
naver_maps_client_id: "d5y5el52b0"  # 선택(2026-12-09). 네이버 클라우드 Maps의 Client ID(cakel.github.io·localhost:4000 등록). 비면 지도 없음(버튼만). 형식 [A-Za-z0-9_-] 1~64자(규칙 8)
                          # NCP 콘솔 → Services → Application Services → Maps → Application 등록(Dynamic Map 선택),
                          # Web 서비스 URL에 https://cakel.github.io 와 http://localhost:4000 등록
phone: ""                 # 선택. 있으면 푸터·하단 CTA에 tel: 링크로 표시 (예: 031-123-4567). 지점 phone이 하나도 없을 때 플로팅 전화 버튼도 이 번호(2026-12-11)
analytics:                # 구조만 준비. production 빌드 + 값이 있을 때만 출력
  ga4_id: ""              # 형식 G-XXXXXXXXXX
  naver_wcs_id: ""        # 네이버 애널리틱스 사이트 ID (예: s_1a2b3c4d). 켜는 시점에 실제 ID로 형식 재확인
business:                 # 푸터 사업자 정보 (빈 항목은 표시 안 함)
  name: ""
  ceo: ""
  registration_no: ""
  address: ""
  email: ""
```

### `_data/home.yml`
```yaml
hero:
  title: "필요한 만큼, 바로 시작하는 오피스"     # 필수
  image: /assets/images/common/hero.webp        # 필수
  image_small: /assets/images/common/hero-800.webp   # 선택. 같은 사진을 가로 800px로 줄인 휴대폰용(srcset 800w). 경로 규칙은 image와 같다(검증 규칙 5)
  cta_label: "톡톡으로 상담하기"                 # 필수
  # 부제는 지점 목록(short)에서 자동 생성: "군포 · 평택 · 병점 · 병점 독서실"
features:                 # 1~6개. 각 항목 icon(선택), title(필수), text(필수)
  - icon: clock
    title: "365일 24시간 출입"
    text: "..."
faq:                      # 0개 이상. 각 항목 q·a 필수. 0개면 FAQ 섹션 숨김
  - q: "사업자 등록 주소로 쓸 수 있나요?"
    a: "..."
bottom_cta:
  title: "궁금한 점은 톡톡이나 전화로 편하게 물어보세요"   # 필수
  cta_label: "톡톡 상담 시작하기"                   # 필수
```

### `_branches/<slug>.md` (front matter)
```yaml
---
title: 군포점                     # 필수. 페이지 제목·<title>·카드 지점명
short: 군포                       # 필수. 메뉴·히어로 부제용 짧은 이름
description: "금정역 도보 5분, 1인실부터 10인실까지"   # 필수. 카드 요약·meta description (지점끼리 달라야 함)
order: 1                          # 필수. 정수(따옴표 없이), 지점끼리 중복 불가
region: 경기 군포시                # 필수
thumbnail: /assets/images/branches/gunpo/thumb.webp    # 필수. 메인·다른 지점 카드 사진 (4:3으로 잘려 표시)
hero_image: /assets/images/branches/gunpo/hero.svg    # 필수. 지점 페이지 상단 배경 사진 (화면 크기에 맞춰 잘려 표시)
# image: /assets/images/branches/gunpo/og.jpg         # 선택. 공유 미리보기(1200×630 권장). 쓰지 않을 때는 키를 아예 지움(빈 값 금지)
address: "(임시) 경기도 군포시 ..."   # 필수. 대표 주소(페이지 안 지도·map_url이 가리키는 주소)
# address_label: "1지점"          # 선택(2026-12-11). 대표 주소 앞 이름, 한 줄 12자 이하. 있으면 지도 버튼·지도 이름에도 붙음
# addresses:                      # 선택(2026-12-11). 대표 주소 아래에 더 보일 주소. 각 label(12자 이하)·address 필수, map_url 선택(규칙 6)
#   - label: "2지점"
#     address: "..."
#     map_url: "https://map.naver.com/p/search/..."   # 페이지 안 지도는 없음, 새 창 링크만
map_url: "https://map.naver.com/p/search/..."   # 선택. https://map.naver.com/ 또는 https://naver.me/ 로 시작. 없으면 지도 버튼 숨김
map_latlng: [37.3636107, 126.9405996]   # 선택(2026-12-09). 페이지 안 지도의 [위도, 경도], 따옴표 없는 숫자. site.yml의 Client ID도 있어야 지도가 나옴
talktalk_url: "https://talk.naver.com/ct/wcst7v"   # 선택(require_talktalk: true면 이 값 또는 site.yml 공통 주소 필수). 이 지점의 네이버 톡톡 상담 링크 그대로
phone: "031-689-3977"             # 선택(2026-12-11, 없으면 경고). site.yml phone과 같은 형식. 지점 히어로 "전화 문의"·플로팅 전화 버튼·메인 전화 지점 선택
hours: "24시간 (상주 매니저 평일 09:00–18:00)"    # 선택
transport:                        # 선택. 문자열 목록. 비면 섹션 숨김
  - "1·4호선 금정역 3번 출구 도보 5분"
booking:                          # 선택(2026-12-11). "예약 안내" 맨 위 큰 버튼. 각 label·url 필수, url은 규칙 13
  - label: "네이버 예약 바로가기"
    url: "https://booking.naver.com/booking/10/bizes/821041"
plans:                            # 필수. 1개 이상. 각 항목 name 필수, price·note·booking_url 선택(2026-12-11: price 선택으로)
  - name: "회의실"
    note: "최소 2시간부터 예약 가능"
    booking_url: "https://booking.naver.com/booking/10/bizes/821041/items/4785865"   # 있으면 카드 전체가 이 예약 상품 링크(규칙 13)
  - name: "사무실 대여 (상주)"
    price: "톡톡 또는 전화로 문의"   # 시간·월 요금 숫자는 쓰지 않는다(2026-12-11 운영자 결정)
facilities:                       # 선택. 각 항목 label 필수, icon 선택(없는 키는 기본 아이콘)
  - icon: meeting
    label: 회의실
gallery:                          # 필수. 1개 이상. 각 항목 src·alt 필수, label 선택 (4:3으로 잘려 표시)
  - src: /assets/images/branches/gunpo/01-entrance.webp
    alt: "군포점 라운지"
    # label: "참고 사진"          # 선택(2026-12-11). 사진 왼쪽 위 작은 표시(aria-hidden), alt 끝에 " (참고 사진)"으로도 붙음. 한 줄 12자 이하
---
본문(Markdown): 지점 소개 자유 서술. 본문 이미지는 표준 Markdown `![설명](/assets/...)` (루트 배포 전용, §7).
```

- `layout`은 `defaults`로 자동 지정되므로 파일에 쓰지 않는다.
- **지점의 유효 톡톡 URL**(2026-12-08 사용자 결정) = 이 지점 `talktalk_url`(`strip`) → 비면 `_data/site.yml`의 `talktalk_url`(`strip`) → 비면 없음. 판정은 `_includes/talktalk-url.html` 한 곳에서만 한다(§6 "상담 버튼 공통 규칙"). 현재 지점 파일 4개 모두 자기 주소가 있다: 군포 `https://talk.naver.com/ct/wcst7v`, 평택 `https://talk.naver.com/ct/wcea5e`, 화성 병점점 `https://talk.naver.com/ct/wgm3vua`(회의실 계정), 화성 병점점 독서실 `https://talk.naver.com/ct/w4og0o`(스터디룸 계정, 2026-12-09).
- **지점 전화번호**(2026-12-11): 군포 `031-689-3977`, 평택 `031-647-6440`, 화성 병점점·독서실 `031-237-4867`. 예전 평택 `0507-…` 번호(네이버 발급)는 쓰지 않는다.
- **싣지 않는 내용(2026-12-11 운영자 결정, 콘텐츠 규칙 — 빌드 검사 없음):** 시간 단위·월 요금(카드·본문·`description`·`alt` 모두), 방 번호(주소의 건물 층은 허용), 비밀번호·입금 계좌. 네이버 예약이 없는 상품은 `price: "톡톡 또는 전화로 문의"`. 상품 이름은 "사무실 대여 (상주)"·"주소지 대여 (비상주)".
- 처음의 임시 이미지는 `.svg`였고, 2026-12-09부터 실제 사진(`.webp`, 공유 미리보기 `og.jpg`)이다. 확장자가 다른 사진으로 바꿀 때는 **front matter 경로의 확장자도 함께** 바꾼다(수정 가이드에 명시). 경로는 **대소문자까지 정확히** 일치해야 한다(Linux CI 기준).

### 이미지 비율 정책
- 템플릿이 출력하는 이미지는 **고정 비율 상자 + `object-fit: cover`** 로 표시하고, `width`·`height` 속성은 그 비율의 고정값을 쓴다. 원본 비율이 달라도 왜곡되지 않고 가장자리가 잘린다.

  | 용도 | 비율 | 속성값 |
  |---|---|---|
  | 지점 카드 `thumbnail` | 4:3 | `width="800" height="600"` |
  | 지점 히어로 `hero_image`, 메인 히어로 | 배경(컨테이너를 꽉 채움) | `width="1600" height="900"` |
  | 갤러리 | 4:3 | `width="1200" height="900"` |
  | 톡톡 아이콘 | `talktalk_icon_size` | 데이터 값 |
  - (2026-12-10) 갤러리·지점 배경 사진은 같은 폴더에 `<이름>-600.webp`·`hero-800.webp`가 있으면 `srcset`(600w/1200w, 800w/1600w)으로 함께 내보낸다(`_plugins/responsive_variant.rb`의 `responsive_variant` 필터, 파일이 없으면 원본만). 메인 히어로는 `home.yml`의 `hero.image_small`(800w)로 같은 효과를 낸다.

- Markdown 본문 이미지는 크기 속성이 없으므로 `.prose img { max-width: 100%; height: auto; }`로 표시하고 레이아웃 이동은 감수한다(§8 진단에서 본문 이미지 제외). 수정 가이드에 "본문 이미지는 꼭 필요할 때만" 적는다.

### 콘텐츠 검증 규칙 (`_plugins/validate_content.rb`)
위반을 **모두 모아 한국어 메시지로 출력한 뒤 빌드를 실패**시킨다(로컬·CI 공통). **타입부터 검사**한 뒤 값에 접근하므로, 예상과 다른 타입(목록 자리에 문자열, 맵 자리에 목록 등)도 Ruby 예외 대신 한국어 위반으로 보고한다. "비어 있음" 판정은 항상 `to_s.strip`이 빈 문자열인지로 한다. **선택 항목**은 키가 없거나 값이 비어 있으면(YAML에서 값만 지운 `nil` 포함) "없음"으로 보고 통과하며, 값이 있을 때만 타입·형식을 검사한다. **문자열 필드는 반드시 String 타입**이어야 한다(값이 있을 때). 따옴표 없는 숫자는 YAML에서 정수가 되고, 특히 `0`으로 시작하고 0~7만 있는 값은 SafeYAML이 **8진수**로 읽는다(예: `phone: 0311234567` → 52771191, T3 실측으로 정정). 정수·실수·날짜·true/false가 오면 "따옴표로 감싸세요"로 실패. 필수 문자열은 모두 `strip` 후 비어 있지 않아야 한다(목록 안의 `alt`·`name`·`label`·`transport` 항목 포함). 선택 문자열 하위 키(`plans[].price`(2026-12-11부터 선택)·`plans[].note`·`plans[].booking_url`, `gallery[].label`, `facilities[].icon`, `features[].icon`)도 값이 있으면 문자열이어야 한다. **예외:** 지점 `image`는 키가 있으면(원본 front matter 기준) `nil`·공백도 실패 — 값만 지우면 defaults의 공유 이미지를 `nil`로 덮어써 og:image가 사라지기 때문. `home.yml`의 `faq`는 키 없음·`nil`·`[]` 모두 0개로 통과. 형식 검사 중 Ruby 예외(`URI::InvalidURIError` 등)는 잡아서 한국어 위반으로 바꾼다.

`:post_read` 훅 (데이터 검사):
0. **사이트 설정(`_config.yml`):** `title`·`tagline`·`description`은 비어 있지 않은 문자열, `baseurl == ""`. `url`은 **`Jekyll.env == "production"`일 때만** 검사한다: `https://`로 시작, 호스트가 있고, 경로가 비어 있음(끝의 `/`나 하위 경로 금지 — `baseurl` 빈 값 계약). (`jekyll serve`는 개발 모드에서 `url`을 `http://localhost:4000`으로 덮어쓰므로.) `unlinked_html`은 위 문법의 문자열 목록이고(파일 항목의 접두어는 1글자 이상 — `*.html`은 모든 루트 HTML을 도달성 검사에서 빼므로 금지), 이 항목에 맞는 소스 파일은 `permalink`를 쓸 수 없으며(defaults는 소스 경로, 링크 검사는 출력 경로로 비교하므로 둘이 같아야 함), 각 항목마다 같은 `path`(폴더 항목은 끝 `/` 포함)를 가진 `sitemap: false` defaults가 있어야 한다(설정 문자열끼리 대조).
1. **지점 폴더 구성:** `_branches/`의 항목(`Dir.children`) 중 `.`으로 시작하거나 `~`로 끝나는 것(숨김·편집기 임시 파일)과 OS 잡파일(`desktop.ini`, `Thumbs.db` — `.gitignore`와 같은 목록)은 무시한다. 나머지는 모두 `^[a-z0-9]+(-[a-z0-9]+)*\.md$` 형식의 파일이고 예약어가 아니다. 하위 폴더 금지. front matter가 없어 문서로 인식되지 않은 파일(컬렉션의 `files`)이 0개. 유효한 파일 수 == 출력되는 지점 문서 수(`published: false` 등으로 조용히 빠지는 문서 방지), 1개 이상. `_branches/` 폴더 자체가 없으면(git은 빈 폴더를 추적하지 않음) "지점 문서 0개" 위반. 첫 3바이트가 UTF-8 BOM(`EF BB BF`)인 파일은 "BOM 없는 UTF-8로 저장하세요" 전용 메시지로 실패(Jekyll 4.4는 BOM을 벗기기 전에 front matter 여부를 판정하므로 이런 파일은 front matter 없는 정적 파일로 분류됨 — `Utils.has_yaml_header?`).
2. **지점 필수 필드 — 원본 front matter 기준:** Jekyll은 `title`이 없으면 파일명으로 자동으로 채우므로(`Document#populate_title`), 필수 키는 **각 파일의 원본 front matter를 다시 읽어** 확인한다. 읽기는 Jekyll과 같은 방식(`site.file_read_opts`, `Jekyll::Document::YAML_FRONT_MATTER_REGEXP`로 추출, `SafeYAML.load`)을 재사용한다(CRLF 파일에서 Jekyll과 판정이 어긋나지 않게). `title`, `short`, `description`, `region`, `address`는 비어 있지 않은 문자열. `thumbnail`, `hero_image`는 이미지 경로. **키 허용 목록:** 원본 front matter의 키는 위 스키마의 키(`title short description order region thumbnail hero_image image address map_url map_latlng talktalk_url hours transport plans facilities gallery`)만 허용한다(`talktalk_url`은 2026-12-08 사용자 결정으로 추가, 형식은 규칙 8. `map_latlng`는 2026-12-09 사용자 결정으로 추가, 형식은 규칙 6. 2026-12-11에 `address_label addresses phone booking` 추가 — 지금 허용 목록은 `title short description order region thumbnail hero_image image address address_label addresses map_url map_latlng talktalk_url phone hours transport booking plans facilities gallery`). 그 밖의 키는 "알 수 없는 키 — 오타인지 확인하세요(예: hour → hours)"로 실패. Jekyll 동작을 바꾸는 키(`permalink`, `layout`, `published`, `sitemap`, `noindex`, `canonical_url`, `date`, `lang` 등)도 이 규칙으로 막힌다. 목록 항목의 하위 키(`plans[]` = `name price note booking_url`, `facilities[]`, `gallery[]` = `src alt label`, `booking[]` = `label url`, `addresses[]` = `label address map_url`)도 스키마의 키만 허용. 출력 URL이 `/<슬러그>/`인지도 확인.
3. **`order`:** 정수(원본 기준), 지점끼리 중복 없음.
4. **목록 필드:** `plans`(목록, 1개 이상, 각 항목은 맵이고 `name` 문자열 필수, `price`·`note`는 있으면 문자열 — 2026-12-11 `price` 선택으로), `gallery`(목록, 1개 이상, 각 `src`·`alt`), `facilities`(목록, 각 `label`), `transport`(문자열 목록). 선택 목록(`facilities`·`transport`)에 빈 문자열·공백만 넣으면 실패(쓰지 않으려면 줄을 지우거나 `[]`, 2026-12-10 추가 — 템플릿이 글자 수를 목록 길이로 세어 빈 항목이 보이던 문제). 선택 문자열 `hours`는 있으면 문자열. **2026-12-11 추가:** `booking`(선택 목록, 각 항목은 맵이고 `label` 필수 — `url`은 규칙 13), `addresses`(선택 목록, 각 항목은 맵이고 `label`·`address` 필수), 짧은 이름표 `address_label`(선택)·`addresses[].label`(필수)·`gallery[].label`(선택)은 문자열·한 줄(줄바꿈 없음)·`strip` 후 12자 이하.
5. **이미지 경로:** 지점 `thumbnail`·`hero_image`·`image`·`gallery[].src`, `home.yml` `hero.image`·`hero.image_small`(선택), `defaults`의 `image`는 `/assets/images/`로 시작하고, 확장자가 `.jpg .jpeg .png .webp .svg` 중 하나(공유 미리보기용인 지점 `image`와 defaults `image`는 `.jpg .jpeg .png`만 — 메신저·SNS가 SVG·일부 WebP를 표시하지 않음)이며, **`site.static_files`의 `relative_path`(`\`를 `/`로 바꾼 값)와 대소문자까지 정확히 일치**하는 파일이 있다. (Ruby의 `StaticFile#path`는 OS 절대 경로이므로 쓰지 않는다.) `image` 키가 있으면 빈 값 금지.
6. **외부 링크:** `map_url`(과 2026-12-11부터 `addresses[].map_url`, 같은 함수)은 비어 있거나, `URI.parse` 결과가 `scheme == "https"`, 호스트가 `map.naver.com`·`m.map.naver.com`·`place.naver.com`·`m.place.naver.com`·`naver.me` 중 하나, 경로가 `/`보다 길고, `userinfo`가 없고, 문자열에 공백·따옴표·`<`·`>`가 없다. 한글 등 비ASCII 문자는 허용하지 않으며, 오류 메시지에 "브라우저 주소창에서 복사한 `%`로 인코딩된 주소를 그대로 붙여 넣으세요"를 안내한다.
   - **`map_latlng`(2026-12-09 사용자 결정):** 비어 있으면(키 없음·`nil`·공백 문자열) 통과("없음" — 그 지점은 지도 상자 없이 버튼만). 값이 있으면 원소 2개의 목록 `[위도, 경도]`이고, 둘 다 따옴표 없는 숫자(정수 또는 실수, 유한값 — 따옴표 친 문자열·`true`·`.nan`은 실패)이며, 위도 33~39·경도 124~132(한국 범위 — 위도·경도를 바꿔 쓰면 이 검사로 실패하고 메시지가 순서를 확인하라고 안내)여야 한다. 위반은 `[규칙 6] _branches/<슬러그>.md:`로 보고.
7. **`home.yml`:** 최상위 키는 `hero features faq bottom_cta`만, `hero`는 `title image image_small cta_label`(`image_small`은 선택), `bottom_cta`는 `title cta_label`, 항목 하위 키도 스키마 키만(그 밖은 "알 수 없는 키" 실패). 최상위·`hero`·`bottom_cta`는 맵, `features`는 목록(1~6개), `faq`는 없거나 목록. 각 필수 항목은 비어 있지 않은 문자열.
8. **`site.yml`:** 최상위는 맵이고 키는 스키마 키(`talktalk_url require_talktalk talktalk_icon talktalk_icon_size naver_maps_client_id phone analytics business`)만, `analytics`·`business`의 하위 키도 스키마 키만. `require_talktalk`은 없거나 true/false. `analytics`·`business`는 없거나 맵, 그 안의 값은 없거나 문자열. `talktalk_icon_size`만 목록.
   - `talktalk_url`(`site.yml`의 공통 예비 주소와 **지점 front matter의 `talktalk_url`** — 2026-12-08 사용자 결정, 둘 다 이 규칙으로 같은 함수가 검사하고 위반은 `[규칙 8] <파일>:`로 보고): 비어 있으면 통과("없음"). 비어 있지 않으면 문자열이어야 하고, `strip`한 값을 Ruby `URI.parse`로 `scheme == "https"`, `host == "talk.naver.com"`, 경로가 `/`보다 김, 문자열 전체에 공백·따옴표·`<`·`>`가 없음. 쿼리·프래그먼트는 허용.
   - `analytics.ga4_id`: 비어 있거나 `\AG-[A-Z0-9]+\z`. `analytics.naver_wcs_id`: 비어 있거나 `\A[A-Za-z0-9_]+\z`.
   - `phone`: 비어 있거나 `\A(?=.*\d)[0-9\-+ ]+\z`(숫자 1개 이상).
   - **지점 `phone`(2026-12-11):** `site.yml`의 `phone`과 같은 함수(`check_phone`)로 검사하고 위반은 `[규칙 8] <지점 파일>:`로 보고. 비어 있으면(키 없음·`nil`·공백) 실패가 아니라 **경고**("phone이 없습니다 — 이 지점 페이지에 전화 문의 버튼이 나오지 않습니다").
   - `naver_maps_client_id`(2026-12-09): 비어 있으면 통과(지도 없음). 값이 있으면 문자열이고 `strip`한 값이 `\A[A-Za-z0-9_-]{1,64}\z`.
   - `talktalk_icon`(선택): 비어 있으면 "아이콘 없음"(임시 버튼, 경고만)으로 보고 경로 검사를 건너뛴다. 값이 있으면 `strip`하고 앞에 `/`가 없으면 붙인 경로가 규칙 5의 접두어(`/assets/images/`)·확장자 조건에 맞아야 하고 `|`를 포함하면 안 된다(어기면 **실패** — 템플릿과 판정이 갈리지 않게). 그 경로의 파일이 없으면 **경고만**(임시 버튼으로 표시됨을 한국어로 알림). `talktalk_icon_size`는 값이 있으면 아이콘 유무와 관계없이 양의 정수 2개이고, 아이콘 파일이 있으면 필수(키 없음·`nil` 모두 실패). "값이 있음"은 위의 `to_s.strip` 기준이므로 `[]`·`{}`도 값이 있는 것으로 보고 형식 위반으로 실패(T3 검토에서 명시). 크기 값이 없으면 템플릿은 아이콘 대신 임시 버튼을 쓴다(아이콘이 있을 때는 이 규칙이 빌드를 실패시키므로 실제 배포에서는 도달하지 않음).
   - **`require_talktalk: true` + production:** 유효 URL이 없는 지점(지점 `talktalk_url`과 공통 `talktalk_url`이 모두 비어 있음)마다 경고가 아니라 **실패**하고, 메시지에 그 지점 파일과 이름을 적는다(2026-12-08 사용자 결정 — 전에는 공통 `talktalk_url`만 봤음). 예: `[규칙 8] _branches/pyeongtaek.md: 평택점의 톡톡 상담 주소(talktalk_url)가 없습니다 — _data/site.yml이 require_talktalk: true라서 …`. 값이 있지만 형식이 틀린 주소는 위 형식 검사가 실패시키므로 이 검사는 "비어 있음"만 본다. 지점 정보가 필요하므로 지점 검사 뒤에 판정한다. `false`면 유효 URL이 없는 지점은 상담 버튼만 빠진다. 공식 아이콘 누락은 이 플래그와 무관하게 경고만(R2: 아이콘은 나중에 넣어도 됨).
9. **Markdown 본문 규칙(원문):** 지점 본문(front matter 뒤)을 사이트와 같은 kramdown 설정(`site.config["kramdown"]`, GFM 입력)으로 **파싱한 AST**를 순회해, `:html_element`·`:xml_comment`·`:xml_pi`(원시 HTML), `:raw`(`{::nomarkdown}`), `:comment`(`{::comment}` — kramdown이 내용을 이스케이프 없이 `<!-- … -->`로 출력해 `-->`로 닫고 HTML을 넣을 수 있음, T3 검토에서 추가), IAL·ALD(`el.options[:ial]`이 있는 노드, ALD 정의 노드 — kramdown은 `:eob` 타입에 값 `:ald`로 넣으므로 구현 시 타입·값을 실측해 판정. **T3 실측(kramdown 2.6.1 + GFM): ALD 정의와 붙을 블록이 없는 블록 IAL은 파싱이 끝나면 AST에서 사라지고(`:eob` 노드가 남지 않음) ALD는 파서의 `@alds`에만 남는다 → 파서 인스턴스를 직접 만들어 `@alds`가 비어 있지 않으면 실패** — kramdown 속성 문법 `{:`), 숫자 엔티티(`:entity` 중 `el.options[:original]`이 `&#`로 시작)가 있으면 실패하고, `{::options …}` 확장이 실제로 처리되면 실패한다(블록이면 빈 `:eob`, 글 안이면 노드 없이 파서 설정만 바꿔 AST로는 알 수 없으므로, 검사용 파서 인스턴스의 `handle_extension`을 감싸 이름이 `options`인 호출을 잡는다. **PR #1 검토 후 변경(2026-12-08):** 이전에는 원문 문자열 `{::options`를 찾아 코드 스팬·코드 블록 안에 글자로 쓴 경우도 실패했다. 지금은 코드 스팬·펜스·들여쓰기 코드 블록 안의 `{::options …}`는 확장으로 처리되지 않으므로 통과하고, 닫는 `}`가 없는 `{::options …`도 kramdown이 글자로 출력하므로 통과한다). **`attr` 자체로는 판정하지 않는다** — kramdown은 링크(`href`)·이미지(`src`·`alt`)·제목(`id`)·언어 지정 코드 블록(`class`)에 스스로 attr을 채우기 때문. 자동 링크(`<https://…>`, `<http://…>`, `<a@b.com>`)와 코드 블록·코드 스팬 안의 글자는 AST에서 각각 링크·코드로 나오므로 자연히 허용된다(정규식 판정과 실제 해석이 어긋나지 않게). GFM 작업 목록(`- [ ] …`)은 체크박스 HTML 요소가 되어 실패한다(수정 가이드에 명시). **GFM 취소선(`~~x~~`)은 허용**(T3 결정 — 예: 할인 전 가격): kramdown은 이것을 `:html_element` `del`로 만들지만 옵션이 `:category`·`:line`뿐이고, 원시 HTML `<del>`은 `:content_model`·`:is_closed`가 붙으므로(T3 실측, kramdown 2.6.1 + GFM) 값 `del`·`:category` `:span`·`:content_model`/`:is_closed` 없음인 노드만 통과시키고 그 안쪽은 계속 검사한다(안쪽의 원시 HTML·IAL은 여전히 실패, `~~x~~{: …}`도 `options[:ial]`로 실패). 원시 `<del>`은 실패. 메시지에 규칙 번호와 "순수 Markdown만 쓰세요"를 넣는다. **본문 표의 칸 수**(가장 긴 줄의 칸 수 기준, 코드 블록 안의 표 모양 글자는 제외)는 10칸 이하를 권장한다. **11칸이면 경고**(빌드는 성공, 10칸 이하로 나누라고 안내), **12칸 이상이면 실패**한다(메시지에 `[규칙 9]`·칸 수·"표를 10칸 이하로 나누세요"). 12칸부터는 320px에서 한글 표도 가로 스크롤이 생기기 때문(T9 실측, §8 "긴 콘텐츠" 참고). 경고였던 12칸 이상을 실패로 바꾼 것은 **사용자 결정(2026-12-08)**. 본문은 **순수 Markdown**만 쓴다(수정 가이드에 명시). 지점 본문은 defaults의 `render_with_liquid: false`로 Liquid가 실행되지 않는다.
   - 목적은 **실수 방지**다. 본문을 고칠 수 있는 사람은 레이아웃도 고칠 수 있으므로 보안 경계로 보지 않는다. 진짜 경계는 저장소 쓰기 권한이다.
10. **정적 파일:** 필수 파일 `assets/images/common/og.png`, `assets/images/common/favicon.svg`, R4 결과에 따른 제목 폰트 파일(`OVHeading-Bold.woff2`·`OFL-GmarketSans.txt`), 본문 폰트 파일(`OVBody-Variable.woff2`·`OVBody-Variable-ext.woff2`·`OFL-Pretendard.txt`, 2026-12-10 추가)이 있다. `assets/images/` 아래 이미지 파일은 **500KB 이하**(초과 시 실패, 300KB 초과는 경고). front matter 없는 `.html` 정적 파일은 `unlinked_html` 패턴에 맞을 때만 허용(그 외는 메타·noindex 없이 배포되므로 실패).

`:post_read` 훅 추가 규칙 (2026-12-11, 같은 훅에서 0~10과 함께 모아 보고):

13. **네이버 예약 주소:** 지점 `booking[].url`(필수)과 `plans[].booking_url`(선택)은 문자열이고, `strip`한 값에 공백·따옴표·`<`·`>`·비ASCII가 없고, `URI.parse` 결과가 `scheme == "https"`, 호스트 `booking.naver.com`, 경로가 `/booking/`로 시작하고 그보다 길며, `userinfo`가 없다. 메시지는 "네이버 예약 페이지를 열고 브라우저 주소창의 주소를 그대로 붙여 넣으세요(예: https://booking.naver.com/booking/10/bizes/821041)"를 안내한다. 예약 링크는 템플릿에서 같은 창으로 연다(§6 외부 링크 공통 규칙의 예외).
14. **옮긴 주소 안내 페이지(`redirects/`):** `site.pages` 가운데 소스 경로가 `redirects/`로 시작하는 페이지마다 ① 확장자 `.html` ② `layout == "redirect"`, `sitemap == false`(둘 다 `_config.yml` defaults가 줌) ③ `title`·`description` 비어 있지 않은 문자열(중복은 규칙 11) ④ `permalink`: `\A/[a-z0-9][a-z0-9\-/]*/\z`, `//` 없음, 지금 있는 다른 페이지·지점 문서의 URL과 겹치지 않음, 안내 페이지끼리 중복 없음 ⑤ `redirect_to`: `/`로 시작하는 사이트 안 경로(`//`로 시작 금지)이고 그 URL의 페이지·지점 문서가 있음(끝 `/`까지 일치). 또 `redirects/` 밖의 페이지가 `layout: redirect`를 쓰면 실패. 출력(`_layouts/redirect.html`, `head.html`·`{% seo %}`를 쓰지 않는 독립 레이아웃)은 `<title>`·description, `<meta name="robots" content="noindex">`, canonical = `redirect_to | absolute_url`, `<meta http-equiv="refresh" content="0; url=…">`, 화면의 "새 페이지로 이동" 링크다. 링크 검사는 이 페이지를 시작 경로로 더한다(§3).

`:post_render` 훅 (출력 검사):
11. **메타 존재·중복:** `:site, :post_render` 훅에서(빌드마다 새로 집계 — `jekyll serve` 재빌드 시 누적 금지) `site.pages + site.documents` 중 출력 확장자가 `.html`인 것(404 포함)의 `<title>`·`<meta name="description">`을 모아, 빠졌거나 비었거나 서로 중복이면 해당 페이지 경로를 한국어로 출력하고 실패.
    - 증분 빌드(`jekyll build --incremental`, `jekyll serve`의 기본값 아님)에서는 바뀌지 않은 페이지가 다시 렌더링되지 않는다. 이때 규칙 11은 이전 빌드가 써 둔 출력 파일을 읽어 집계에 넣고(출력 파일도 없으면 그 페이지는 빠짐), 규칙 12는 다시 렌더링되지 않은 지점을 건너뛴다(이전 빌드에서 이미 통과한 본문). 배포(CI)와 배포 전 확인은 항상 일반 빌드라 모든 페이지를 검사한다(2026-12-10 기록).
12. **렌더링된 지점 본문의 링크:** 각 지점 문서의 렌더링된 본문(`doc.content`, 레이아웃 적용 전)에서 `href`·`src` 값을 HTML 엔티티를 풀고 공백·제어문자를 제거한 뒤 검사한다. `http:`·`https:`·`mailto:`·`tel:`·`/`·`#`로 시작하는 것만 허용(그 외 `javascript:`·`data:`·`vbscript:` 등은 실패). 엔티티·제어문자 처리 함수는 플러그인 안의 자체 검사(예시 입력 → 기대 출력 단언, 빌드마다 실행)로 검증한다(링크 URL 안의 엔티티, 예: `[a](jav&#x09;ascript:x)`는 AST에서 `:entity`가 아니라 href 문자열이므로 규칙 9가 아니라 **이 규칙**이 잡는다). **T5 구현·실측:** kramdown 2.6.1은 링크 URL 안의 엔티티(`&#x09;`, `&colon;` 등)를 href에 그대로 출력하므로 반드시 풀어서 판정한다. 속성은 **실제 태그 안에서만**, 앞에서부터 차례로 읽는다(본문 글자 `&lt;img src=x&gt;`나 다른 속성 값 안의 `href=` 글자를 링크로 오인하던 오탐을 T5 이스케이프 테스트에서 확인해 고침). 이름 엔티티는 kramdown 표 + 보충 표로 풀고, 표에 없는 이름은 남겨 두는데 허용 접두어에 `&`가 없으므로 실패 쪽으로 판정된다(허용 목록 방식). 자체 검사는 속성 추출 예시도 단언한다. 사이트 안 상대 경로(`gunpo/`)도 이 규칙으로 실패한다(`/`로 시작해야 함). **T5 결정:** `/` 허용은 사이트 안 주소를 위한 것이므로, 정규화 뒤 `//`나 `/\`로 시작하는 주소(프로토콜 상대 주소 — 브라우저는 `\`를 `/`로 보아 다른 호스트로 이동)는 실패한다(다른 사이트는 `https://`로 쓴다). 자체 검사 예시에 `//x.com`·`/\x.com`·`&#47;&#47;x.com`·`/ /x.com`·`/&#92;x.com` → 실패를 넣었고, 실패 메시지는 보이지 않는 글자(폭 없는 문자 등)를 `\u{…}`로 드러낸다.

※ front matter의 **YAML 문법 오류**는 이 훅보다 먼저 Jekyll이 `strict_front_matter`로 빌드를 중단시킨다(영문 메시지). 수정 가이드에 메시지 예시와 읽는 법을 적는다.

- **CMS 호환은 목표이지 보장이 아니다.** 데이터가 YAML·front matter에 모여 있어 Pages CMS·Decap CMS 설정으로 편집 폼을 정의할 수 있다. 단 필드 정의·미디어 폴더·인증(Decap CMS는 OAuth 중계 서버 필요)은 별도 설계가 필요하고, CMS가 저장한 파일에도 위 검증이 똑같이 적용된다. CMS를 붙일 때는 문자열 필드를 항상 따옴표로 저장하도록 설정한다(SafeYAML은 YAML 1.1이라 `0311…`을 8진수, `yes`/`no`를 불리언으로 읽음 — 문자열 타입 규칙이 빌드를 실패시킴).

---

## 6. 화면 구성

### 메인 (`/`)
1. **헤더** — 로고(브랜드명), 지점 메뉴(컬렉션에서 자동 생성, `order` 순). 모바일은 햄버거 메뉴(아래 접근성 규칙).
2. **히어로** — 파란 그라데이션 + 이미지(어두운 오버레이), 제목, 자동 부제, 상담 버튼(`hero.cta_label`, 지점 선택 — 아래 "상담 버튼 공통 규칙").
3. **공통 장점** — 아이콘 카드.
4. **지점 카드** — 모든 지점. 썸네일, 지점명, 지역, 요약. 카드 전체가 링크이고 링크 문구는 "{지점명} 안내 보기"(Lighthouse link-text 감사 대응).
5. **FAQ** — `<details>` 아코디언. 항목이 없으면 섹션 숨김.
6. **하단 CTA** — 상담 버튼(`bottom_cta.cta_label`, 지점 선택) + `phone`이 있으면 전화 링크. 상담 버튼의 `capture` 결과(유효 URL이 있는 지점이 0개면 빈 값, preview 포함)와 `phone`이 모두 비면 **섹션 전체를 숨김**.
7. **푸터** — 사업자 정보·전화(빈 항목 생략), 지점 링크(자동), 저작권.

### 지점 페이지 (`/<slug>/`)
1. 헤더 (현재 지점 `aria-current="page"`)
2. **지점 히어로** — 대표 사진(오버레이), 지점명, 요약, "이 지점 상담하기" 버튼(이 지점의 유효 톡톡 URL로 바로, 없으면 버튼 없음), 그 옆에 "전화 문의 {phone}" 버튼(2026-12-11, `.btn--light`, `tel:` 링크, `data-track="phone_click" data-location="branch-hero"`, `phone`이 없으면 없음). 둘 다 없으면 버튼 줄 생략
3. **기본 정보** — 주소(`address_label`이나 `addresses`가 있으면 목록 `.address-list`: 첫 줄 "{address_label} {address}", 이어서 "{label} {address}"와 `map_url`이 있으면 새 창 "네이버 지도에서 보기" 텍스트 링크 — 추가 주소는 페이지 안 지도 없음, 2026-12-11), 운영시간(있을 때), 교통편(있을 때), 페이지 안 지도(`naver_maps_client_id`와 이 지점 `map_latlng`가 둘 다 있을 때, 아래 "페이지 안 지도"), "네이버 지도에서 보기" 버튼(`map_url` 있을 때, 지도 아래. `address_label`이 있으면 "{address_label} 네이버 지도에서 보기")
4. **갤러리** — 모바일: 가로 스크롤(scroll-snap), PC: 그리드. `loading="lazy"`. 사진을 누르면 화면 위에 큰 사진 창(`<dialog>`, 어두운 바탕)이 열린다(2026-12-10 사용자 요청, `main.js` 6절). 닫기: × 버튼·Escape·바탕 누르기(닫으면 누른 사진으로 포커스 복귀). 넘기기: ‹ › 버튼·좌우 화살표 키·휴대폰 좌우 밀기, 끝에서 처음으로. "3 / 10" 순서와 사진 설명(alt)을 보인다. `gallery[].label`(2026-12-11, 예: "참고 사진")이 있으면 사진 왼쪽 위에 작은 표시(`.gallery__badge`, `aria-hidden`)를 두고 `alt` 끝에 " ({label})"을 붙인다(그래서 큰 사진 창 설명에도 나옴). 열려 있는 동안 뒤 페이지는 스크롤되지 않는다. 각 사진은 사진 파일로 가는 링크라 JS가 없거나 `<dialog>`를 지원하지 않으면 파일이 그대로 열린다. 창 안 고정 UI 문구: "공간 사진 크게 보기"(창 이름), "닫기"·"이전 사진"·"다음 사진"(버튼 이름).
5. **예약 안내** (2026-12-11 "요금 안내"에서 바뀜, `_includes/booking-menu.html branch=page`) — 맨 위에 `booking[]`마다 큰 버튼(`.btn--primary.btn--lg.booking__btn`, 휴대폰에서 전체 폭, 없으면 버튼 줄 생략), 그 아래 `plans` 카드(이름, `price`·`note`는 있을 때만). `booking_url`이 있는 카드는 이름이 링크이고 `::after`가 카드 전체를 덮으며(지점 카드와 같은 방식, 포커스 링 보임) 아래에 "예약하기 →"(`aria-hidden`). 네이버 예약 링크는 같은 창에서 연다. 플랜이 없으면 섹션 생략
6. **시설·서비스** — 있을 때만
7. **본문** — Markdown (`.prose`)
8. **다른 지점 보기** — 현재 지점을 제외한 모든 지점 카드. 다른 지점이 없으면 섹션 전체 숨김.
9. 푸터

### 페이지 안 지도 (2026-12-09 사용자 결정)
- **출력 조건:** `site.data.site.naver_maps_client_id`(`strip`)가 비어 있지 않고 지점 `map_latlng`가 원소 2개일 때만 `<div class="branch-map" role="region" aria-label="{지점명} 위치 지도" data-client-id data-lat data-lng data-title>`를 출력한다(모든 값 `escape`). 하나라도 없으면 출력은 지도 기능 전과 **같다**(실측: 빈 Client ID로 5개 페이지 HTML이 바이트 단위로 같음).
- **자리 잡기:** 상자는 640px 미만 4:3, 이상 16:9(최대 880px), 배경 `--color-bg-soft`. 스크립트가 오기 전에 크기가 정해져 레이아웃 이동이 없다.
- **안내 문구(고정 UI 문구):** JS 있음 "지도를 불러오는 중…", JS 없음(또는 `main.js` 실패로 `html.js`가 떨어짐) "지도는 자바스크립트가 켜져 있어야 보입니다. 아래 ‘네이버 지도에서 보기’ 버튼을 이용하세요."(뒷문장은 `map_url`이 있을 때만), 실패 "지도를 불러오지 못했습니다. 아래 ‘네이버 지도에서 보기’ 버튼을 이용해 주세요."
- **불러오는 시점(`main.js` 5번):** 페이지 load 뒤부터 `IntersectionObserver`(`rootMargin: 200px 0px`)로 상자를 지켜보고, ① 사용자가 스크롤했고 상자가 화면 200px 안쪽이거나 ② 상자의 1/4 이상이 이미 보일 때 `https://oapi.map.naver.com/openapi/v3/maps.js?ncpKeyId=<ID>`를 한 번만 넣는다(새 키의 매개변수 이름은 `ncpKeyId`, 예전 `ncpClientId`는 쓰지 않음). "200px 안쪽"만으로 받지 않는 이유: 군포점 상자는 휴대폰 화면 바로 아래(375×800에서 위쪽 876px, Lighthouse 모바일 412×823에서 879px)라 스크롤 없이 곧바로 받았고, 그때 Lighthouse 성능이 떨어졌다(§8 "페이지 안 지도 기록"). `IntersectionObserver`가 없으면 load 뒤에 바로 받는다.
- **지도 이름:** `aria-label`은 "{지점명} 위치 지도", `address_label`이 있으면 "{지점명} {address_label} 위치 지도"(2026-12-11).
- **지도:** `new naver.maps.Map(상자, { center, zoom: 16, scrollWheel: false, zoomControl: true })` + 같은 위치에 `Marker`(`clickable: false`). 마커는 눌러도 아무 일이 없다. 그래도 SDK가 마커 그림에 빈 링크(`<area href="#">`, 이름 "마커의 경위도는 경도,위도 입니다.")를 붙이므로, 만든 직후 그 `<area>`에 `tabindex="-1"`·`aria-hidden="true"`를 달아 Tab 순서와 화면 낭독기에서 뺀다(`alt`는 SDK가 나중에 다시 써서 바꿔도 남지 않는다). 지점 이름은 지도 상자의 `aria-label`("군포점 위치 지도")이 알려 준다. 실측(2026-12-09, 실제 Client ID, 포트 4000, 지점 4곳): 마커 링크가 접근성 트리와 Tab 순서에 없음, 확대 후에도 유지, 페이지 오류 0. 지도 안에 남는 Tab 정지점은 SDK의 NAVER 로고·확대/축소 버튼뿐이다. 휠 확대를 꺼서 페이지 스크롤이 지도에 갇히지 않게 하고, 대신 +·- 확대 버튼을 켠다(`zoomControl` 기본값은 꺼짐).
- **휴대폰에서 지도 고정 (2026-12-11 사용자 결정):** `matchMedia('(pointer: coarse)')`가 참인 기기(주 입력이 손가락 — 휴대폰·태블릿)에서는 옵션에 `draggable: false`, `pinchZoom: false`, `disableDoubleTapZoom: true`, `disableTwoFingerTapZoom: true`를 더하고 상자에 `data-touch="static"`을 붙인다. 한 손가락으로 지도 위를 밀면 페이지가 스크롤되고, +·- 버튼과 "네이버 지도에서 보기"는 그대로다. 마우스가 주 입력인 기기(터치 화면 노트북 포함)는 전과 같이 끌 수 있다. CSS `touch-action`은 바꾸지 않는다(네이버가 만든 요소는 모두 `auto`라 끌기를 끄면 SDK가 터치를 막지 않음. `pan-x pan-y`로 바꾸면 지도 위의 페이지 두 손가락 확대까지 막힘). 실측(Chrome 159 headless, 375×800 터치 흉내): 지도 위에서 위로 밀면 페이지가 130~180px 내려가고 지도는 그대로, +버튼 확대 됨, 대조군(끌기 켬)은 페이지가 움직이지 않음. 실기기 확인은 남음.
- **실패:** 스크립트 받기 실패(`error`), `naver.maps`가 없음, 지도 생성 중 예외, `window.navermap_authFailure`(네이버 인증 실패 — 등록하지 않은 주소에서 열었거나 ID가 틀림) → 만든 지도가 있으면 `map.destroy()`로 지우고, 네이버가 상자에 붙인 인라인 `style`(인증 실패 무늬 배경)과 `tabindex`를 지운 뒤 상자 안을 실패 문구(`role="status"`)로 바꾼다. "네이버 지도에서 보기" 버튼은 그대로이고, 버튼이 없는 지점(`map_url` 없음)이면 문구에서 버튼 안내 문장을 뺀다.
- **preconnect 안 함:** `<link rel="preconnect" href="https://oapi.map.naver.com">`를 넣은 변형을 Lighthouse로 재 보니 스크립트가 로딩 중에 오지 않으므로 "Unused preconnect" 경고만 나왔다(2026-12-09 실측). 그래서 넣지 않는다.
- `on*` 속성은 쓰지 않는다(이벤트는 `addEventListener`).

### 404 (`/404.html`)
- `title: 페이지를 찾을 수 없습니다`, 고유 `description`, `sitemap: false`, `noindex: true`.
- `_includes/head.html`이 `page.noindex`가 참이면 `<meta name="robots" content="noindex">`를 출력한다(jekyll-seo-tag는 이를 만들지 않음).
- 홈·지점 링크와 플로팅 버튼 포함(`default` 레이아웃). 플로팅 톡톡·전화 버튼은 메인과 같은 지점 선택.

### 옮긴 주소 안내 (`redirects/*.html`, 2026-12-11)
- `_layouts/redirect.html` 단독 레이아웃(헤더·푸터·플로팅 버튼 없음). 화면 글자(고정 UI 문구): "페이지 주소가 바뀌었습니다. 자동으로 넘어가지 않으면 새 페이지로 이동하세요." — 출력 규칙은 §5 검증 규칙 14.

### 모바일 메뉴 접근성
- 토글은 `<button type="button" aria-expanded="false" aria-controls="site-nav">`, 접근 가능한 이름 "메뉴 열기/닫기".
- 열리면 `aria-expanded="true"`, 첫 메뉴 항목으로 포커스 이동. `Escape`로 닫히고 포커스가 토글로 돌아온다. 메뉴 항목을 선택하면 닫힌다.
- JS가 꺼져 있으면 메뉴가 펼쳐진 상태로 보인다(점진적 향상). 접힘 상태는 `head`의 인라인 스크립트가 `html`에 `js` 클래스를 붙여 첫 페인트 전에 정하고 CSS는 `.js .site-nav`에만 접힘을 적용한다(로딩 중 레이아웃 이동 방지).
- **`main.js`를 못 받았을 때 (PR #1 검토 결정, 2026-12-08):** `js`를 붙이기만 하면 `main.js`가 막히거나 실패할 때 메뉴는 접힌 채 토글이 동작하지 않는다. 그래서 `main.js`가 토글을 연결한 뒤 `js-ready`를 붙이고, `head`의 같은 인라인 스크립트가 `js-ready`보다 먼저 ① `main.js`의 `error` 이벤트(받기 실패·차단, `window`에서 capture로 받음) ② 3초 경과(`main.js` 요청이 응답 없이 멈추면 `load`도 오지 않음) ③ 페이지 `load`(받았지만 실행 중 오류) 중 하나가 오면 `js`를 뗀다 → 메뉴가 펼쳐진 JS 없는 상태로 돌아간다. 늦게 도착한 `main.js`는 `js`·`js-ready`를 다시 붙여 메뉴를 접고 토글을 살린다. `js`를 `main.js`가 실행될 때만 붙이는 방식은 쓰지 않았다: `main.js`는 `defer`라 첫 페인트 뒤에 실행될 수 있어 느린 연결에서 메뉴가 펼쳐졌다 접히는 깜빡임·레이아웃 이동이 생긴다.(실측, Chrome 158 headless: 인라인 스크립트 없이 `main.js`만 `js`를 붙이게 한 복사본에서 `main.js`를 2초 늦추면 `/`·`/gunpo/`·`/404.html` × 320·375px 6회 모두 그동안 메뉴가 펼쳐져 보였다가 접혔다. 현재 방식은 같은 조건에서 처음부터 접힘) **대가:** 최악이면 3초 동안 메뉴가 접힌 채 토글이 동작하지 않고, `main.js`가 3초보다 늦게 오면 그때 메뉴가 펼쳐졌다 다시 접힌다(레이아웃 이동 1번). `on*` 속성(`onerror` 등)은 쓰지 않는다(출력 이스케이프 검사가 `on*` 0건을 본다).

### 고정 UI 문구와 콘텐츠의 구분
- **콘텐츠**(소유자가 바꾸는 문구): `_data/*.yml`과 지점 front matter에 둔다.
- **고정 UI 문구**(내비게이션·버튼 동사): "이 지점 상담하기", "전화 문의 {번호}", "{지점명} 안내 보기", "네이버 지도에서 보기", "다른 지점 보기", "톡톡 상담", 지점 선택 상자의 "상담할 지점을 고르세요"·"{지점명} 톡톡 상담"·화면 밖 "(지점 선택)", 전화 플로팅의 "전화 걸기"·"전화할 지점을 고르세요"·"{지점명} {번호}"·화면 밖 "전화 걸기 (지점 선택)", 예약 안내 카드의 "예약하기 →", 옮긴 주소 안내 문구, "메뉴 열기/닫기", 404 안내 문구, 메인 섹션 제목("모든 지점 공통 혜택", "지점 안내", "자주 묻는 질문" — T4 결정: `home.yml` 스키마에 섹션 제목 키가 없음), 지점 페이지 섹션 제목·표지("기본 정보", "주소", "운영시간", "교통편", "공간 사진", "예약 안내"(2026-12-11, 전 "요금 안내"), "시설·서비스", "지점 소개" — T5 결정: 지점 스키마에 섹션 제목 키가 없음), 전화 링크·푸터 항목 앞 표지("전화", "상호" 등), 페이지 안 지도의 이름 "{지점명} 위치 지도"와 안내 문구(§6 "페이지 안 지도", 템플릿·`main.js`). 템플릿에 두며 수정 가이드에 위치를 적는다.

### 외부 링크 공통 규칙
- 템플릿이 만드는 외부 링크(톡톡, 네이버 지도 — 추가 주소의 지도 링크 포함)는 `target="_blank" rel="noopener"`, 접근 가능한 이름에 "(새 창)"을 포함한다. 지점 본문 Markdown의 링크는 이 규칙의 대상이 아니며 같은 탭에서 열린다. **예외(2026-12-11):** 예약 안내의 네이버 예약 버튼·카드 링크(규칙 13)는 본문 링크처럼 같은 창에서 연다.
- 전화 링크: 표시는 `phone | strip | escape`, `href`는 `tel:{{ phone | strip | remove: " " | escape }}`.

### 상담 버튼 공통 규칙 (톡톡)
**2026-12-08 사용자 결정:** 지점마다 네이버 톡톡 계정이 따로 있다. 사용자는 "지점 선택" 방식을 골랐다.

- `_includes/talktalk-url.html`(매개변수 `branch` = 지점 문서): 그 지점의 **유효 URL 문자열만 출력**한다 — URL 판정의 **단일 출처**. 호출하는 쪽은 `capture`로 받는다(include 안의 `assign`이 호출자에게 보이는지에 의존하지 않음).
  - 지점 `talktalk_url` → 비면 `site.yml`의 `talktalk_url` → 비면 빈 문자열(둘 다 `default: "" | strip`). 빈 문자열이면 그 지점의 상담 버튼을 렌더링하지 않는다.
  - 둘 다 비고 `talktalk_preview: true`이고 production이 아니면 `#talktalk-preview`(로컬 미리보기에서 버튼 모양 확인용). 이 값이면 링크에서 `target`·"새 창" 문구를 뺀다.
- `_includes/talktalk-link.html`: 상담 링크 `<a>`의 속성만 출력한다(`href`, `target="_blank" rel="noopener"`, `data-track="talktalk_click"`, `data-location`, `data-branch="<슬러그>"`, `aria-label="<보이는 글자> (네이버 톡톡, 새 창)"`). 모든 상담 링크가 이 include를 쓴다. 값은 모두 여기서 `escape`.
- **지점 페이지**(`page.collection == "branches"`): 플로팅 버튼(`talktalk-float.html`)과 지점 히어로 버튼(`talktalk-button.html branch=page`)이 **그 지점의 유효 URL로 바로** 간다. 유효 URL이 없으면 두 버튼 모두 없다.
- **그 밖의 페이지**(메인·404·그 밖의 페이지): 메인에서는 플로팅·히어로·하단 CTA 버튼이, 404와 그 밖의 페이지에서는 플로팅 버튼이 `_includes/talktalk-picker.html`을 쓴다(히어로·하단 CTA 버튼은 메인 레이아웃에만 있다). 유효 URL이 있는 지점(`order` 순)이
  - **0개** → 아무것도 출력하지 않음(`data-track="talktalk_click"` 링크 0개. 전화 링크(`phone_click`: 플로팅 전화 버튼, 지점 히어로 "전화 문의")는 지점 전화번호가 있으면 그대로 남는다. 하단 CTA 섹션은 `_data/site.yml`의 `phone`까지 비어 있으면 없다(지점 전화번호는 세지 않음))
  - **1개** → 그 지점 톡톡으로 바로 가는 링크(`data-branch` 포함)
  - **2개 이상** → **지점 선택 상자**: `<details class="tt-picker" data-tt-picker>` + `<summary>`(여는 버튼) + 목록. 각 항목은 그 지점 톡톡으로 바로 가는 링크(보이는 글자 "{지점명} 톡톡 상담", `aria-label`에 "(네이버 톡톡, 새 창)", `data-location`은 상자를 연 버튼의 위치, `data-branch`). 목록 제목 "상담할 지점을 고르세요"(`aria-labelledby`).
  - `data-track`은 **항목 링크에만** 둔다. 여는 버튼(`<summary>`)·`<details>`에는 없으므로 여는 클릭은 `talktalk_click`으로 집계되지 않는다.
- 지점 선택 상자 동작:
  - **JS 없이도** 네이티브 `<details>`로 열고 닫힌다(클릭·Enter·Space). 키보드 Tab으로 모든 항목에 간다.
  - `main.js`가 더하는 것: `<summary>`에 `aria-expanded` 동기화(클릭 순간과 `toggle` 이벤트 때), 하나를 열면 다른 상자는 닫음, `Escape`로 닫음(포커스가 그 상자 안에 있었거나 아무 곳에도 없었으면 여는 버튼으로 포커스 복귀, 다른 곳에 있었으면 그대로 둠 — 모바일 메뉴의 `Escape` 처리와 겹치지 않게 상자 처리가 먼저 돌고, 상자 안 포커스를 처리했으면 메뉴 처리는 건너뜀), 상자 바깥 클릭·항목 선택 시 닫음, 상자를 열면 모바일 메뉴를 닫음(둘이 함께 열려 있지 않게), 열린 플로팅 목록의 실제 높이를 `<body>`의 `--tt-panel-h`로 넣음(아래 가림 방지).
  - 여는 버튼의 접근 가능한 이름: 메인 히어로·하단은 보이는 글자 + 화면 밖 "(지점 선택)", 플로팅은 화면 밖 "톡톡 상담 (지점 선택)"(보이는 라벨은 `aria-hidden`). Chrome 접근성 트리에서 `DisclosureTriangle` 역할, 펼침 상태가 열고 닫힘에 따라 바뀐다(실측, §8 기록).
  - 플로팅: 목록이 버튼 **위로** 펼쳐지고 오른쪽을 버튼에 맞춘다(폭은 `min-width: min(14rem, calc(100vw - 32px))`·`max-width: calc(100vw - 32px)`라서 브라우저 기본 글자 크기를 키운 좁은 화면에서도 화면 밖으로 넘치지 않음, 높이가 화면보다 크면 목록 안에서 스크롤). 히어로·하단: 목록이 버튼 **아래 문서 흐름 안에** 펼쳐진다(겹침·잘림 없음, 폭 `min(20rem, 100%)`).
  - 항목은 진한 톡톡 초록 바탕(`--color-talktalk-strong` `#00873d`) + 흰 글자(대비 4.63:1, 2026-12-09 사용자 결정), 패널은 흰 바탕. 포커스 링은 `:focus-visible`.
- `_includes/talktalk-button.html`: 히어로·하단 CTA·지점 히어로 버튼. 매개변수 `label`, `location`, `class`, `branch`(지점 페이지만). `branch`가 있으면 바로 가는 링크, 없으면 `talktalk-picker.html`.
- `_includes/talktalk-float.html`: 플로팅 버튼. `default` 레이아웃의 `float-buttons.html`이 전화 버튼 아래에 넣으므로 **404 포함 모든 페이지**에 나온다(2026-12-11부터 화면 고정은 묶음 `.float-stack`이 맡음). 버튼 안쪽(아이콘·임시 버튼·라벨)은 이 파일에서 한 번만 만들어 링크와 지점 선택 상자가 같이 쓴다.
- 모든 상담 링크에 `data-track="talktalk_click" data-location="<float|hero|cta|branch-hero>" data-branch="<지점 슬러그>"`.

### 플로팅 버튼 묶음 (2026-12-11 사용자 결정)
- `_layouts/default.html`이 `_includes/float-buttons.html`을 넣는다. 이 파일은 전화(`phone-float.html`)와 톡톡(`talktalk-float.html`)을 `capture`해 하나라도 있으면 `<div class="float-stack">` 안에 **위 전화, 아래 톡톡** 순서로 출력한다(둘 다 비면 출력 없음).
- `.float-stack`만 `position: fixed`(오른쪽 아래, 아래 "톡톡 플로팅 버튼"의 위치)이고, 두 버튼은 그 안에서 세로로 쌓인다(오른쪽 끝 맞춤, 사이 12px). 묶음의 빈 자리는 클릭이 아래 페이지로 지나간다.
- **전화 플로팅 버튼(`phone-float.html`):** 56px 원(`--color-primary` 바탕, 흰 `phone` 아이콘 — 대비 5.1:1, hover `--color-primary-dark`), 포커스 링은 톡톡과 같음, PC(≥1024px)에서 "전화 걸기" 라벨.
  - 지점 페이지: 그 지점 `phone`으로 바로 거는 `tel:` 링크(`aria-label` "전화 걸기 {번호}"). `phone`이 없으면 없음.
  - 그 밖의 페이지(메인·404): `phone`이 있는 지점을 `order` 순으로 모으되 **같은 번호(공백 제거 후)는 처음 나온 지점 하나만** 남긴다. 0개 → `site.yml`의 `phone`이 있으면 그 번호로 바로, 없으면 버튼 없음. 1개 → 바로 거는 링크. 2개 이상 → 지점 선택 상자 `<details class="tt-picker tt-picker--float phone-float" data-tt-picker>`(목록 제목 "전화할 지점을 고르세요", 항목 "{지점명} {번호}", 여는 버튼의 화면 밖 이름 "전화 걸기 (지점 선택)"). 톡톡 상자와 같은 `data-tt-picker` 구조라 `main.js` 4번의 열기·닫기·`Escape`·바깥 클릭·하나만 열기·모바일 메뉴 닫기를 그대로 받는다.
  - 지금 데이터: 화성 병점점(`order: 3`)과 독서실(`order: 4`)이 같은 번호라 메인 목록은 군포점·평택점·화성 병점점 3개. 항목 이름은 앞선 지점의 `title`이므로 화성 병점점이 독서실보다 앞 순서여야 한다.
  - 분석: 링크(선택 항목 포함)에 `data-track="phone_click" data-location="float" data-branch`. 여는 버튼에는 없음.
- 지점 선택 목록(톡톡·전화)은 **묶음 전체 위로** 펼쳐지므로 아래 톡톡 목록이 위 전화 버튼을 덮지 않는다.

### 톡톡 플로팅 버튼 (모든 페이지)
- 위치: 우측 하단 고정(2026-12-11부터는 묶음 `.float-stack`의 위치). `right: 16px; bottom: calc(16px + env(safe-area-inset-bottom))`. viewport 메타에 `viewport-fit=cover`.
- **공식 아이콘이 있을 때** (`talktalk_icon`을 `strip`하고 앞에 `/`가 없으면 붙인 경로가 `site.static_files`에 있음): 아이콘을 **변형 없이**(마스크·배경·테두리 없음, `object-fit: contain`) `talktalk_icon_size`의 `width`·`height` 속성으로 표시한다. 단 전역 `img { height: auto }`를 되돌리기 위해 CSS가 세로를 `--tt-size`로 고정하므로 실제 세로는 CSS가 정한다. `--tt-size`와 `height` 속성은 둘 다 `talktalk-icon.html`의 세로 값에서 나오므로 늘 같다. 한쪽 출처만 바꾸지 않는다. PC(≥1024px)에서는 옆에 "톡톡 상담" 라벨(흰 배경·짙은 글자).
- **공식 아이콘이 없을 때**: 56×56px 원형 임시 버튼(배경 `#03c75a`, 글자 `#0b1f13` "톡톡").
- **R3(네이버 아이콘 사용 가이드)가 이 절의 크기·라벨 결합 규칙보다 우선한다.** 가이드가 라벨 결합이나 크기를 제한하면 가이드를 따르고 스펙을 고친다.
- 접근성: 링크일 때(지점 페이지, 또는 유효 URL이 있는 지점이 1개) `aria-label="톡톡 상담 (네이버 톡톡, 새 창)"`(preview일 때는 "(네이버 톡톡, 새 창)" 제외), 지점 선택 상자일 때 여는 버튼의 이름 "톡톡 상담 (지점 선택)". 둘 다 `:focus-visible` 포커스 링. 아이콘·임시 버튼의 모양과 크기(R3 포함)는 링크·상자 모두 같다.
- 아이콘 판정은 `_includes/talktalk-icon.html` 한 곳에서만 한다: `"경로|가로|세로"` 문자열을 출력(아이콘 없으면 `"|56|56"`)하고, 플로팅 버튼과 `default.html`이 `capture`로 받아 쓴다.
- 가림 방지 (2026-12-11 갱신): `default.html`이 `talktalk-icon.html`의 세로 값으로 `--tt-size`를 출력하고, CSS가 묶음 전체 높이 `--float-h`를 정한다(기본 `var(--tt-size, 56px)`, `body:has(.float-stack .phone-float)`이면 `calc(var(--tt-size, 56px) + 56px + 12px)`). 푸터는 `padding-bottom: calc(var(--float-h, 56px) + 40px + env(safe-area-inset-bottom))`, 목록 `max-height`는 `calc(100vh - var(--float-h, 56px) - 64px)`, 열린 상태 선택자는 `body:has(.float-stack details[open]) .site-footer`, `main.js`의 `measure()`는 `.float-stack details[open]` 목록을 잰다. **플로팅 지점 선택 상자를 연 동안에도** 페이지 끝에서 푸터 마지막 줄을 가리지 않는다(요구사항 그대로 — 열린 상태 예외 없음, 2026-12-08): 열린 상태 선택자의 `padding-bottom`을 `calc(var(--float-h, 56px) + 40px + 12px + var(--tt-panel-h, calc(100vh - var(--float-h, 56px) - 64px)) + env(safe-area-inset-bottom))`로 늘린다(2026-12-08에는 `--float-h` 자리가 `--tt-size`, 선택자가 `body:has(details.talktalk-float[open])`이었음). 12px는 목록과 버튼 사이 간격, `--tt-panel-h`는 `main.js`가 상자를 열 때·창 크기가 바뀔 때 잰 목록 높이다. JS가 없으면 목록의 최대 높이(`max-height`와 같은 식)를 써서 지점 수·이름 길이와 관계없이 가리지 않는다(여백만 더 큼). 목록은 위에 떠 있으므로 연 순간 그 자리의 글자는 덮일 수 있지만, 그 상태로 페이지 끝까지 내리면 마지막 줄은 목록 위에 보인다. 바깥을 누르거나 `Escape`로 닫힌다.

### 분석 (구조만, 기본 꺼짐)
- `jekyll.environment == "production"`이고 ID(`strip` 후)가 있을 때만 출력한다. 값은 검증 규칙 8로 형식이 보장되고, 스크립트 안에서는 `| jsonify`로 출력한다.
- GA4: 표준 스니펫. 상담 링크 클릭 시 `main.js`가 `gtag('event','talktalk_click',{location, branch})` 호출(`branch`는 `data-branch`, 2026-12-08 추가). 2026-12-11부터 이벤트 이름은 링크의 `data-track` 값이고, 전화 링크(플로팅 `float`, 지점 히어로 `branch-hero`, 전화 지점 선택 항목)는 `phone_click`이다(그 밖의 값은 보내지 않음). 지점 선택 상자를 여는 클릭은 집계하지 않는다(여는 버튼에 `data-track` 없음). `typeof gtag === 'function'` 검사는 ID 미설정 페이지에서의 오류 방지용이다.
- 네이버 애널리틱스: `body` 끝에 `<script src="https://wcs.naver.net/wcslog.js"></script>`(동기, `async`·`defer` 없음 — 바로 뒤 인라인 스크립트가 `wcs`를 쓰므로)와 `if(!wcs_add) var wcs_add={}; wcs_add["wa"]=ID; if(window.wcs) wcs_do();`. `body` 끝이라 첫 렌더링을 막지 않는다. 페이지뷰만.
- 실제 수신 확인(GA4 DebugView, 네이버 애널리틱스 실시간)은 **분석을 켜는 시점의 운영 절차**로 수정 가이드에 둔다. 이번 범위의 테스트는 스니펫 출력·이벤트 호출까지만 확인한다.
- 분석을 켜기 전에 개인정보처리방침 고지 여부를 소유자가 결정한다(범위 밖, 먼저 묻기).

### 아이콘
- `_includes/icon.html`에 인라인 SVG 세트. 키: `wifi, desk, meeting, lounge, parking, parcel, coffee, lock, clock, printer, phone-booth, shower, phone`(`phone`은 2026-12-11, Feather Icons "phone" 모양 — MIT, 플로팅 전화 버튼용).
- 목록에 없는 키·키 없음은 기본 아이콘(체크). 라벨은 항상 데이터의 `label`/`title`.

### 반응형 기준
- 모바일 우선. 기준점 **640px**, **1024px**. 콘텐츠 최대 폭 1200px.
- 320px~1920px에서 가로 스크롤 없음.

### 디자인 토큰 (분위기 참고: 미리캔버스 '파랑의 모던한 공유 오피스')
```css
:root {
  --color-primary: #1f5eff;
  --color-primary-dark: #0b2f8a;
  --color-accent: #4fd1ff;        /* 장식 전용. 위에 흰 글자 금지 */
  --gradient-hero: linear-gradient(135deg, #0b2f8a 0%, #1f5eff 55%, #4fd1ff 100%);
  --overlay-hero: linear-gradient(rgb(5 20 60 / 0.65), rgb(5 20 60 / 0.65));  /* 흰 배경 위 흰 글자 대비 ≈ 5.7:1 */
  --color-text: #1a1d26;
  --color-muted: #5b6275;
  --color-bg: #ffffff;
  --color-bg-soft: #f3f6ff;
  --color-talktalk: #03c75a;      /* 네이버 초록. 위에는 짙은 글자(#0b1f13)만 — 흰 글자 대비 2.25:1이라 금지(임시 플로팅 버튼용) */
  --color-talktalk-strong: #00873d;  /* 글자가 있는 톡톡 버튼 바탕(2026-12-09 사용자 결정: 네이버처럼 흰 글자). 흰 글자 대비 4.63:1 */
  --radius: 16px;
  --font-body: "OV Body", system-ui, "Apple SD Gothic Neo", "Malgun Gothic", sans-serif;  /* 2026-12-10 셀프 호스팅으로 변경 */
  --font-heading: "OV Heading", "OV Body", system-ui, sans-serif;  /* Gmarket Sans Bold 서브셋(R4 ②). R4 ①이면 --font-body와 같게 */
}
```
- 모든 텍스트는 WCAG AA 대비(본문 4.5:1, 큰 글자 3:1). 색 값은 이 조건 안에서 조정한다.
- **톡톡 버튼 글자색 (2026-12-09 사용자 결정):** 네이버 톡톡처럼 흰 글자. 네이버 초록 `#03c75a` 위 흰 글자는 대비 2.25:1이라(버튼 글자 16~17px 굵게는 "큰 글자"가 아님) 바탕을 진한 초록 `#00873d`(대비 4.63:1)로 바꿨다. 대상: 히어로·하단 "톡톡으로 상담하기", 지점 히어로 "이 지점 상담하기"(`.btn--talktalk`), 지점 선택 항목 "○○점 톡톡 상담"(`.tt-picker__link`). 임시 플로팅 버튼(`.talktalk-float__fallback`)은 네이버 초록 + 짙은 글자 그대로.
- 미리캔버스 원본 이미지·레이아웃을 복제하지 않는다.

---

## 7. 코드 스타일 (Code Style)

- 들여쓰기 2칸, UTF-8, LF(`.gitattributes`로 강제).
- CSS 클래스: BEM, `main.css` 한 파일에 섹션 주석.
- 템플릿의 내부 링크·이미지 경로에 **`| relative_url`**, 절대 URL은 **`| absolute_url`**. `cakel.github.io`를 템플릿·CSS·JS에 직접 쓰지 않는다.
- **`baseurl`은 항상 빈 값**(루트 배포 전용). 그래서 Markdown 본문은 `/assets/...`를 그대로 쓴다. 하위 경로 배포는 지원하지 않으며, 지원이 필요해지면 본문 이미지 규칙부터 다시 정한다.
- `<html lang="{{ site.lang | escape }}">` (`ko-KR`).
- **데이터에서 온 모든 문자열은 텍스트든 속성이든 `| escape`로 출력한다.** 예외는 Markdown 본문(`{{ content }}`)뿐이다. 선택 필드의 존재 판정은 `{% assign x = page.hours | default: "" | strip %}{% if x != "" %}` 형태로 한다(공백만 있는 값은 없는 것으로 봄).
- 콘텐츠 문자열을 레이아웃·include에 하드코딩하지 않는다(§6 고정 UI 문구 제외).
- 템플릿 이미지에는 `alt`와 §5 이미지 비율 정책의 `width`·`height` 속성을 지정한다.
- 지점 목록은 `site.branches | sort: "order"`(검증 플러그인이 정수·중복 없음 보장).

예시 — `_includes/talktalk-url.html` (한 지점의 유효 URL 문자열만 출력, 판정의 단일 출처 — 2026-12-08):
```liquid
{%- assign _ttu = include.branch.talktalk_url | default: "" | strip -%}
{%- if _ttu == "" -%}{%- assign _ttu = site.data.site.talktalk_url | default: "" | strip -%}{%- endif -%}
{%- if _ttu == "" and site.talktalk_preview and jekyll.environment != "production" -%}{%- assign _ttu = "#talktalk-preview" -%}{%- endif -%}
{{- _ttu -}}
```

예시 — `_includes/talktalk-link.html` (상담 링크 속성만 출력. 파일 끝 줄바꿈 없음, 호출 쪽이 앞에 공백을 둔다):
```liquid
{%- assign _ttl_preview = false -%}{%- if include.url == "#talktalk-preview" -%}{%- assign _ttl_preview = true -%}{%- endif -%}
href="{{ include.url | escape }}"{% unless _ttl_preview %} target="_blank" rel="noopener"{% endunless %} data-track="talktalk_click" data-location="{{ include.location | escape }}" data-branch="{{ include.branch | escape }}" aria-label="{{ include.label | escape }}{% unless _ttl_preview %} (네이버 톡톡, 새 창){% endunless %}"
```

예시 — `_includes/talktalk-button.html` (`{% include talktalk-button.html label=… location="branch-hero" class="btn btn--talktalk btn--lg" branch=page %}`, 메인은 `branch` 없이):
```liquid
{%- if include.branch -%}
{%- capture _ttb_url -%}{%- include talktalk-url.html branch=include.branch -%}{%- endcapture -%}
{%- assign _ttb_url = _ttb_url | strip -%}
{%- if _ttb_url != "" -%}
<a class="{{ include.class | escape }}" {% include talktalk-link.html url=_ttb_url location=include.location branch=include.branch.slug label=include.label %}>{{ include.label | escape }}</a>
{%- endif -%}
{%- else -%}
{%- include talktalk-picker.html label=include.label location=include.location class=include.class variant="inline" -%}
{%- endif -%}
```

예시 — `_includes/talktalk-picker.html` (요지. 지점마다 `talktalk-url.html`을 capture해 유효 URL이 있는 지점을 센다):
```liquid
{%- assign _tp_branches = site.branches | sort: "order" -%}
{%- assign _tp_count = 0 -%}
{%- for _tp_b in _tp_branches -%}
{%- capture _tp_u -%}{%- include talktalk-url.html branch=_tp_b -%}{%- endcapture -%}
{%- assign _tp_u = _tp_u | strip -%}
{%- if _tp_u != "" -%}{%- assign _tp_count = _tp_count | plus: 1 -%}{%- assign _tp_one = _tp_b -%}{%- assign _tp_one_url = _tp_u -%}{%- endif -%}
{%- endfor -%}
{%- if _tp_count == 1 -%}  … 그 지점으로 바로 가는 <a> (talktalk-link.html, 플로팅이면 안쪽은 include.inner)
{%- elsif _tp_count > 1 -%}
<details class="tt-picker tt-picker--{{ include.variant | escape }}…" data-tt-picker>
  <summary class="tt-picker__trigger …">…<span class="visually-hidden"> (지점 선택)</span></summary>
  <div class="tt-picker__panel">
    <p class="tt-picker__title" id="tt-picker-<location>-title">상담할 지점을 고르세요</p>
    <ul class="tt-picker__list" aria-labelledby="tt-picker-<location>-title">
      <li><a class="tt-picker__link" {% include talktalk-link.html url=_tp_u location=include.location branch=_tp_b.slug label=_tp_label %}>{{ _tp_label | escape }}</a></li>  … 유효 URL이 있는 지점마다
    </ul>
  </div>
</details>
{%- endif -%}
```
(`_tp_label`은 `{{ _tp_b.title }} 톡톡 상담`을 capture한 원문이고 출력할 때 한 번만 `escape`한다. `_tp_b.slug`는 Jekyll이 파일 이름에서 채우는 슬러그 — 규칙 2가 주소 `/<슬러그>/`를 보장. Liquid의 `assign`은 include 밖으로 새므로 include마다 접두어가 다른 변수 이름을 쓴다.)

예시 — `_includes/talktalk-float.html` (2026-12-11부터 `float-buttons.html`이 전화 버튼 아래에 넣음 — §6 "플로팅 버튼 묶음"):
```liquid
{%- capture tt_icon_info -%}{%- include talktalk-icon.html -%}{%- endcapture -%}
{%- assign tt_icon = tt_icon_info | strip | split: "|" -%}   {%- comment -%} [경로, 가로, 세로] — 경로가 ""면 임시 버튼 {%- endcomment -%}
{%- capture tt_float_inner -%}
  {%- if tt_icon[0] != "" %}
  <img class="talktalk-float__icon" src="{{ tt_icon[0] | relative_url | escape }}" alt="" width="{{ tt_icon[1] | escape }}" height="{{ tt_icon[2] | escape }}">
  {%- else %}
  <span class="talktalk-float__fallback" aria-hidden="true">톡톡</span>
  {%- endif %}
  <span class="talktalk-float__label" aria-hidden="true">톡톡 상담</span>
{% endcapture -%}
{%- if page.collection == "branches" -%}
{%- capture tt_url -%}{%- include talktalk-url.html branch=page -%}{%- endcapture -%}
{%- assign tt_url = tt_url | strip -%}
{%- if tt_url != "" -%}
<a class="talktalk-float" {% include talktalk-link.html url=tt_url location="float" branch=page.slug label="톡톡 상담" %}>{{ tt_float_inner }}</a>
{%- endif -%}
{%- else -%}
{%- include talktalk-picker.html label="톡톡 상담" location="float" class="talktalk-float" variant="float" inner=tt_float_inner -%}
{%- endif -%}
```
예시 — `_includes/talktalk-icon.html` (아이콘 판정 단일 출처):
```liquid
{%- assign _p = site.data.site.talktalk_icon | default: "" | strip -%}
{%- assign _f = _p | slice: 0 -%}
{%- if _p != "" and _f != "/" -%}{%- assign _p = _p | prepend: "/" -%}{%- endif -%}
{%- assign _sf = site.static_files | where: "path", _p | first -%}
{%- assign _s = site.data.site.talktalk_icon_size -%}
{%- if _p != "" and _sf and _s and _s.size == 2 -%}{{- _sf.path -}}|{{- _s[0] -}}|{{- _s[1] -}}{%- else -%}|56|56{%- endif -%}
```
(Liquid의 `static_file.path`는 사이트 기준 경로 `/assets/...`다(T7에서 Jekyll 4.4.1로 실측). Ruby 플러그인의 `StaticFile#path`와 다르다. 마지막 조건의 `_p != ""`는 아이콘 값이 비었을 때 정적 파일 검색 결과와 상관없이 곧바로 임시 버튼으로 가도록 의도를 드러내는 방어 조건이다(빈 경로는 어떤 정적 파일과도 맞지 않으므로 결과는 같다). 아이콘이 있는데 크기가 없으면 검증 규칙 8이 빌드를 실패시키므로 임시 버튼 분기는 개발 중에만 쓰인다.)

```css
/* 2026-12-11: 화면 고정은 묶음(.float-stack)이 맡는다. 처음(2026-12-08)에는 .talktalk-float에 position: fixed가 있었다 */
.float-stack {
  position: fixed;
  right: 16px;
  bottom: calc(16px + env(safe-area-inset-bottom));
  z-index: 100;
  display: flex; flex-direction: column; align-items: flex-end; gap: 12px;
  pointer-events: none;            /* 빈 자리는 누름이 페이지로 지나감 */
}
.float-stack > * { pointer-events: auto; }
.talktalk-float,
.phone-float {
  display: inline-flex;
  align-items: center;
  gap: 8px;
}
.talktalk-float__icon { display: block; max-width: none; height: var(--tt-size, 56px); object-fit: contain; flex: none; }  /* 크기는 width·height 속성, 변형 없음. 전역 img의 height: auto를 되돌려 세로를 --tt-size(속성 세로와 같은 값)로 고정(T7 검토) */
.talktalk-float__fallback {
  width: 56px; height: 56px; border-radius: 50%; flex: none;
  display: grid; place-items: center;
  background: var(--color-talktalk); color: #0b1f13; font-weight: 700;
  box-shadow: 0 6px 20px rgb(0 0 0 / 0.2);
}
.talktalk-float__label { display: none; }
.talktalk-float:focus-visible { outline: 3px solid var(--color-primary-dark); outline-offset: 4px; border-radius: 32px; }
@media (min-width: 1024px) {
  .talktalk-float__label {
    display: inline-block; order: -1;
    padding: 8px 14px; border-radius: 999px;
    background: #fff; color: var(--color-text); font-weight: 600;
    box-shadow: 0 4px 14px rgb(0 0 0 / 0.15);
  }
}
.media-4x3 { width: 100%; height: auto; aspect-ratio: 4 / 3; object-fit: cover; }
/* 히어로: 글자 양에 따라 높이가 늘어나고 사진은 배경으로 꽉 채움 (모바일 16:9 고정 시 글자가 넘치는 문제 방지) */
.hero { position: relative; isolation: isolate; min-height: clamp(360px, 56.25vw, 640px); display: grid; align-content: center; padding: 48px 20px; }
.hero__bg { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; z-index: -2; }
.hero::before { content: ""; position: absolute; inset: 0; background: var(--overlay-hero); z-index: -1; }
.prose img { max-width: 100%; height: auto; }
```
지점 선택 상자(2026-12-08)의 CSS는 `main.css` 16절(`.tt-picker*`, `.talktalk-float__trigger`)에 있다. 목록 폭은 `max-width: min(20rem, 100%)`로 글자에 맞춘다 — 고정 폭 `width: 20rem`은 320px 화면에서 히어로(grid + `overflow: hidden`)의 내용 폭을 320px로 밀어내 목록 오른쪽 20px가 잘렸다(실측, 페이지 `scrollWidth`에는 드러나지 않음). `.hero__actions`·`.cta__actions`는 `align-items: flex-start` — 기본값 `stretch`에서는 하단 상자를 열면 같은 줄의 전화 버튼이 56px → 298px로 늘어났다(640px 이상, 실측).

---

## 8. 테스트 전략 (Testing Strategy)

정적 콘텐츠 사이트이므로 단위 테스트는 두지 않는다. "production 빌드" = `JEKYLL_ENV=production`, `_config.dev.yml` 미포함.

| 수준 | 무엇을 | 도구·방법 | 언제 |
|---|---|---|---|
| 빌드·콘텐츠 | production 빌드 성공 = 콘텐츠 검증 통과 | 로컬 + CI | 매 작업 끝 / 매 push |
| 검증 플러그인 | 규칙별 위반 → 빌드 실패·한국어 메시지(규칙 번호 포함) | 규칙별 임시 위반 → 실패 확인(메시지의 규칙 번호까지) → 원복 | T3(0~10), T4(home), T5(12), T8(11), T9(규칙 9 표 칸 수: 10칸 → 메시지 없음, 11칸 → 경고·빌드 성공, 12칸 → 빌드 실패(exit 1, `[규칙 9]`·12칸 메시지), 코드 블록 안 12칸 → 메시지 없음 — 2026-12-08 사용자 결정 반영) |
| 링크 | 깨짐 0 + 모든 페이지 도달 + CSS 검사 | `scripts/check-links.mjs` | 매 작업 끝, 매 push |
| 링크 검사기 자체 | 깨진 HTML 링크·깨진 CSS `url()`·고립 페이지(어디서도 링크되지 않는 HTML)를 각각 실패로 잡는지 | 임시로 넣은 빌드 → 종료 코드 1 확인 → 원복 | T1(HTML·고립), T2(CSS), T11 |
| 출력 이스케이프 | 데이터의 HTML이 그대로 출력되지 않음 | 임시 지점 `title: '테스트<img src=x onerror=alert(1)>점'`, 고유 `description: '따옴표" onmouseover="x 테스트'` → `_site`에 `<img src=x` 0건, `&lt;img` 있음, 속성 경계 유지 → 원복. (jekyll-seo-tag는 `<title>`에서 태그를 지우므로 텍스트가 남는 값을 쓴다) (T5 실측: jekyll-seo-tag 2.9.1은 이 `title`을 `<title>`·`og:title`에 `&lt;img …&gt;`로 **이스케이프해** 출력했고 태그를 지우지는 않았다 — 어느 쪽이든 `<img src=x` 0건 조건은 같음. `description`의 `"`는 seo-tag가 둥근 따옴표 `”`로 바꿔 출력) (2026-12-08: 지점 선택 상자의 항목 글자·`aria-label`에도 지점명이 들어가므로 같은 검사 대상. `require_talktalk: true`라 임시 지점에도 `talktalk_url`을 넣어야 빌드된다) | T5, T9, 2026-12-08 |
| 본문 규칙 | 검증 규칙 9·12 | 본문에 각각 임시 추가 → 빌드 실패 → 원복: `<script>`, `<b>`, `*x*{: onclick="y"}`, 문단 바로 다음 줄의 `{: onclick="y"}`(블록 IAL), `{::nomarkdown}<b>x</b>{:/}`, `{::comment}`(내용 `--><script>…</script><!--`), `&#106;`, `[a](javascript:alert(1))`, `[a](jav&#x09;ascript:x)`. 본문의 `{{ site.title }}`은 실행되지 않고 글자 그대로 출력됨 | T5 |
| 페이지 안 지도 | 빈 Client ID면 HTML 변화 없음·지도 요청 0, 가짜 ID면 상자 출력·스크롤 전 요청 0·스크롤 후 1번, 가짜 `maps.js`로 `Map`·`Marker` 호출값, 실패 3가지·JS 끔·`IntersectionObserver` 없음, axe, 넘침, Lighthouse | 저장소 복사본 + puppeteer-core(외부 요청 차단, `oapi.map.naver.com`만 가짜 응답) — 아래 "페이지 안 지도 기록" | 2026-12-09, 지도 변경 시 |
| 톡톡 분기 | URL(지점별·공통 예비)·아이콘·preview·분석 ID 변형 | 설정 변형별 빌드 HTML grep (계획 T7 표, 2026-12-08 지점별 톡톡 표 — 계획 "지점별 톡톡") | T7, 2026-12-08 |
| 톡톡 지점 선택 | 메인·404·지점 페이지, 320/375/639/640/768/1023/1024/1280/1920px에서 상자를 닫았을 때와 각 상자를 열었을 때 `scrollWidth <= clientWidth`, 열린 목록이 화면 안(320px 포함)·잘리는 조상 없음·항목이 눌림, 페이지 끝 푸터 마지막 줄 안 가림(닫힌 상태, 플로팅 상자를 연 상태 — JS 켬·끔 모두), 모바일 메뉴와 `Escape`(플로팅 상자를 열면 메뉴가 닫힘, 상자 안 포커스면 상자만 닫고 포커스는 여는 버튼, 메뉴만 열려 있으면 메뉴가 닫히고 포커스는 토글, 상자 밖에 포커스가 있으면 상자는 닫히고 포커스는 그대로), 키보드(Tab으로 여는 버튼 → Enter로 열림·`aria-expanded="true"` → Tab으로 항목마다 → Escape로 닫힘·포커스 복귀, Space로 열고 닫기), 바깥 클릭·항목 선택 시 닫힘, JS 끔에서 클릭·Enter로 열리고 링크가 눌림, axe(wcag2a·2aa·21aa) 열림·닫힘 0건, 분석 ID 빌드에서 여는 클릭은 미집계·항목 클릭은 `talktalk_click`(location·branch) | puppeteer-core + 설치된 Chrome, 자체 정적 서버, 외부 요청 차단 | 2026-12-08, 상자 변경 시 |
| 반응형 | 320/375/639/640/768/1023/1024/1280/1920px(기준점 경계 포함)에서 `document.documentElement.scrollWidth <= document.documentElement.clientWidth` | Chrome JS 측정 + 스크린샷 | 레이아웃 변경 시 |
| 메뉴 접근성 | §6 키보드 시나리오(열기·포커스·Escape·선택 후 닫힘), `aria-expanded` | Chrome 키보드 조작 | T3, T9 |
| 긴 콘텐츠·4번째 지점 | 성공 기준 3·7 | 임시 4번째 지점 추가 → 확인 → **삭제** (T9 결정: 지점 본문의 코드 블록 `<pre>`는 가로 스크롤 대신 줄바꿈(`white-space: pre-wrap`) — 스크롤 영역이 되면 키보드 포커스를 받을 수 없어 axe `scrollable-region-focusable` 위반이었고, 순수 Markdown 본문에는 `tabindex`를 붙일 수 없음. 본문 표는 `display: table` 유지(칸 안에서 `overflow-wrap: anywhere`로 줄바꿈)라 칸마다 글자 1개 + 여백보다 좁아질 수 없어 칸이 많으면 가로 스크롤이 생김 — 640px 미만에서 칸 여백 `4px 6px`·글자 `0.875rem`으로 줄인 뒤 실측: 320px에서 한글 표 11칸까지 넘치지 않고 12칸부터 넘침(줄이기 전에는 8칸부터 넘침). 영문·넓은 글자는 11칸이면 페이지 가로 스크롤은 없지만 본문 폭(280px)을 넘어 좌우 여백으로 삐져나옴 → 한도는 10칸. 수정 가이드에 "본문 표는 10칸 이하"로 적고, 검증 규칙 9가 11칸 표는 **경고**, 12칸 이상 표는 **빌드 실패**로 처리한다(**사용자 결정 2026-12-08** — 처음 T9에서는 10칸 초과를 경고만 하고 12칸 이상도 빌드가 통과하는 것을 알려진 예외로 두었으나, 320px에서 §6의 "가로 스크롤 없음"이 깨지므로 실패로 바꿈)) | T9 |
| 품질 | Lighthouse (아래 판정) | `/`·`/gunpo/` 각 3회 | T9(로컬 기록), CP4(판정) |
| 도메인 독립성 | ① `url: https://example.test` production 빌드의 `_site`에서 `cakel.github.io` 0건 ② 배포 소스(`_layouts _includes assets _data _branches index.html 404.html`)에서 `cakel.github.io` 0건 (`docs/`, `.github/`, `_config.yml`은 제외) | `grep -r` | T8 |
| 메타 | title 형식, og:image·canonical이 `url` 기준 HTTPS 절대 URL이고 파일이 있음, 404 noindex. 중복은 검증 규칙 11이 강제 | `_site` grep | T8 |
| 콘텐츠 수정성 | 성공 기준 6 | 수동 | T4, T5 |

### Lighthouse 판정 (`scripts/lh-median.mjs`)
- 입력: 페이지별 3회 JSON. 출력: 페이지·카테고리별 점수 중앙값, 실행 환경(Chrome·Lighthouse 버전, `formFactor`·`throttlingMethod`) 표.
- 설정 고정: Lighthouse 13.7.0 기본(모바일, simulated throttling), 같은 PC, 측정 중 다른 무거운 작업 없음.
- **점수 합격 기준은 성공 기준 4(카테고리 점수 중앙값)다.** 개별 감사는 진단용으로 기록한다: 페이지마다 **성능 점수가 중앙값인 실행 1회**를 골라 그 실행에서 `typeof score === "number" && score < 1`인 감사 목록(ID·제목)을 출력한다(`score: null`인 정보성 감사 제외). `unsized-images`는 `details.items[].node.selector`도 출력한다.
- `--local`(T9 기록): 같은 표를 출력하되 `canonical`(로컬 도메인이라 당연히 불일치), `document-latency-insight`(압축 포함), `cache-insight`는 "로컬 제외"로 표시한다(Lighthouse 13.7.0 기본 설정의 감사 ID, cycle 6 확인). 렌더링 차단(`render-blocking-insight`)은 정보로만 기록한다. 로컬 결과로 합격·불합격을 정하지 않는다.
- `--prod`(CP4 판정): 성공 기준 4를 판정한다. 추가 조건으로 `unsized-images` 대상 중 `.prose` 밖(템플릿 이미지)은 0건이어야 한다(§5 이미지 정책 위반이므로).
- 배포본 성능이 기준 미달이면 원인을 진단 표로 보고하고 사용자와 대응을 정한다(기준을 임의로 낮추지 않음).
- **T9 로컬 기록 (2026-12-07, Lighthouse 13.7.0, HeadlessChrome 158, mobile·simulate, `python -m http.server 4001`, 톡톡 URL·분석 ID 빈 값인 production `_site`):** 같은 PC에서 두 번 측정했고 성능 점수는 실행마다 조금씩 달라진다(`/gunpo/` 97~100). ① 1차(640px 미만 본문 표 칸 여백·글자 크기 규칙을 넣기 **전** `main.css` — `<pre>` 줄바꿈은 이미 반영): 중앙값(3회) `/` 성능 100·접근성 100·SEO 100·권장사항 100(성능 100/100/100), `/gunpo/` 100·100·100·100(성능 100/100/98). ② 2차(최종 `main.css`, `_site`의 것과 같은 파일): `/` 100·100·100·100(성능 100/100/100), `/gunpo/` **99**·100·100·100(성능 99/97/100). 측정한 두 페이지에는 본문 표·`<pre>`가 없어(`_site/index.html`·`_site/gunpo/index.html`에 `<table`·`<pre` 0건) 표 CSS 변경은 이 수치에 영향이 없다. `unsized-images` 0건. 중앙값 실행의 점수 1 미만 감사 중 "로컬 제외"(`cache-insight`, `document-latency-insight`)와 "정보"(`render-blocking-insight`, 약 0.4~0.8초 — Pretendard CDN CSS와 `main.css`) 외 항목과 사유:
  - `network-dependency-tree-insight`: HTML → Pretendard CDN CSS → woff2 서브셋 9개의 연쇄. jsDelivr `preconnect`는 이미 있고 Lighthouse도 "추가 preconnect 후보 없음". dynamic-subset CDN 구조(§2 선택)에서 오는 것이라 고치지 않음(셀프 호스팅은 폰트 추가·변경이라 "먼저 묻기").
  - `unminified-css`(약 9KiB), `unused-css-rules`(약 13~15KiB): `main.css` 한 파일을 모든 페이지가 공유하고 최소화하지 않는 구성(§2 "순수 CSS 1개 파일, 빌드 단순")의 결과. 전송은 Pages의 gzip으로 줄고 성능 점수에 영향 없음 → 유지.
  - `mainthread-work-breakdown`(`/` 2.1초·2차 `/gunpo/` 2.3초 — 대부분 Style & Layout, 4배 CPU 감속 시뮬레이션), `max-potential-fid`(80~170ms), `total-blocking-time`(2차 `/gunpo/` 중앙값 실행 130ms, 점수 0.96), `first-contentful-paint`(1.4초, 점수 0.97): 위 폰트·CSS 연쇄와 같은 원인의 시뮬레이션 수치. 성능 점수 97~100이라(성공 기준 4는 90) 수정하지 않음.
- **T9 최종 HTML 이스케이프·본문 안전 재실행 (2026-12-07, 최종 템플릿·`main.css`·검증 플러그인, production 빌드):** ① 출력 이스케이프: 위 표의 임시 지점(`title`·`description` 공격 문자열) + 톡톡 URL·GA4·네이버 분석 ID를 채운 설정으로 빌드 → 모든 HTML에서 `<img src=x` 0건(`&lt;img` 있음), `on*` 속성 0건, `<title>`·`<meta>`·JSON-LD(파싱 성공) 모두 이스케이프, 톡톡 `href` 페이지마다 하나로 일치. `xml`·`json`에도 `<img src=x` 0건. ② 본문 규칙: 위 표의 9가지 입력이 모두 빌드 실패(`<script>`·`<b>`·`*x*{: …}`·블록 IAL·`{::nomarkdown}`·`{::comment}`·`&#106;` → `[규칙 9]`, `javascript:`·`jav&#x09;ascript:` 링크 → `[규칙 12]`), 본문의 `{{ site.title }}`은 글자 그대로 출력.
- **지점별 톡톡 기록 (2026-12-08 사용자 결정, Jekyll production 빌드, Chrome 158.0.8127.108 headless, puppeteer-core 24.43.1, axe-core 4.14.1):** ① 실제 트리(세 지점에 각자 URL, 공통 URL 빈 값, `require_talktalk: true`): 빌드 통과(경고는 아이콘 없음 1건), `check-links.mjs --self-test` 통과, `--site _site` 10회 모두 통과(정상 37·깨짐 0). `/gunpo/`·`/pyeongtaek/`·`/hwaseong-byeongjeom/`의 `data-track` 링크는 각 2개(float·branch-hero)이고 모두 자기 지점 URL, `target="_blank" rel="noopener"`, `data-branch`가 자기 슬러그. `/`는 상자 3개(hero·cta·float)에 링크 9개, `/404.html`은 상자 1개(float)에 링크 3개 — 상자마다 군포·평택·화성병점 순서로 세 URL. 여는 버튼(`<summary>`)·`<details>`에 `data-track` 0개. ② 변형(저장소 복사본): 한 지점 URL 삭제 + `true` → 빌드 실패 `[규칙 8] _branches/pyeongtaek.md: 평택점의 톡톡 상담 주소(talktalk_url)가 없습니다 — …`; 같은 삭제 + `false` → 그 지점 페이지 `data-track` 0개, 상자 항목 2개; 한 지점만 URL + `false` → 메인 히어로·하단·플로팅과 404 플로팅이 그 지점으로 바로 가는 링크(상자 없음); URL 전혀 없음 + `false` → 사이트 전체 `data-track` 0개, 하단 CTA 섹션 없음; 공통 URL(`?frm=a&x=1`) + 한 지점 URL 없음 + `true` → 빌드 통과, 그 지점은 공통 URL을 씀(`&amp;`로 출력), 앞뒤 공백이 있는 지점 URL은 `strip`되어 출력; 지점 URL `http://…`·다른 호스트·공백·작은따옴표·큰따옴표·경로 `/`뿐·따옴표 없는 숫자 → 모두 `[규칙 8] _branches/gunpo.md:` 실패, 키 오타 `talktalk_ur` → `[규칙 2]`(+ `true`면 `[규칙 8]` 주소 없음); dev 빌드(`_config.dev.yml`, URL 없음) → 모든 링크 `#talktalk-preview`, `target` 없음, "(네이버 톡톡, 새 창)" 없음, 상자는 그대로 동작; 같은 설정 + production → `data-track` 0개. ③ 브라우저(위 표 "톡톡 지점 선택"): 1차 실행: 가로 넘침 63회·화면 안 36회·푸터(닫힌 상태) 30회·키보드 12회·닫힘 2회·JS 끔 8회 모두 통과, axe 21회 0건. Chrome 접근성 트리에서 여는 버튼은 `DisclosureTriangle`, 이름 "톡톡 상담 (지점 선택)", 펼침 상태 false/true. 320px에서 플로팅 목록 x 80~304·y 487~716, 히어로 목록 x 20~246, 하단 목록 x 44~276(모두 화면·내용 폭 안). **열린 플로팅 목록과 푸터(2차 수정, 같은 날 재측정):** 처음 구현은 열린 플로팅 목록이 320·375px 페이지 끝에서 저작권 줄을 덮었다(메인·404, `elementFromPoint`가 목록에 맞음). 요구사항에 열린 상태 예외가 없으므로 위 §6 가림 방지처럼 상자가 열린 동안 푸터 아래 여백을 늘렸다. 재측정: 푸터 41회 모두 통과 — 닫힌 상태 21회(3페이지 × 320/375/639/768/1024/1280/1920px), 플로팅 상자를 연 상태 14회(메인·404 × 같은 7개 폭, 연 뒤 페이지 끝까지 내림), JS 끔 + 연 상태 6회(메인·404 × 320/375/1280px). 푸터 아래 여백은 닫힘 96px, 연 상태 338px(목록 높이 230px, 320·375px), JS 끔 788px(높이 800px 화면). T9 긴 문자열 임시 4번째 지점을 넣은 변형도 같은 41회 통과(연 상태 471px, JS 끔 788px). Chrome 158은 상자를 연 직후 같은 작업 안에서 읽은 `getComputedStyle`에 `:has([open])` 규칙이 아직 반영되지 않았고 다음 프레임에 반영됐다(화면에는 영향 없음, 검사는 연 뒤 기다렸다가 잼). 모바일 메뉴와 `Escape` 4회 통과(375px: 메뉴를 연 채 플로팅 상자를 열면 메뉴 닫힘 → `Escape`로 상자만 닫히고 포커스는 여는 버튼 → 메뉴를 다시 열고 `Escape` → 메뉴 닫힘·포커스 토글. 1280px: 상자를 연 채 메뉴 링크에 포커스 → `Escape`로 상자 닫힘·포커스는 메뉴 링크 그대로). 같은 재실행에서 가로 넘침 63회·화면 안 36회·키보드 12회·닫힘 2회·JS 끔 8회 통과, axe 21회 0건, 분석 6회 통과, 빌드 변형·출력 이스케이프·본문 규칙도 아래와 같이 다시 통과. 분석(`G-TEST123`): 상자를 여는 클릭은 `dataLayer` 이벤트 0건, 항목 클릭은 `talktalk_click` `{location: float|hero|cta, branch: pyeongtaek}`, 지점 페이지 링크는 `{location: branch-hero|float, branch: gunpo}`. 전화번호(`031-123-4567`)가 있는 변형: 하단 상자를 열어도 전화 버튼 높이 56px 그대로(9개 폭, 위 `align-items` 수정 후), 같은 브라우저 검사 모두 통과, axe 0건. 전화만 있고 URL이 없으면(`false`) 하단 CTA에 전화 링크만, `data-track` 0개. T9의 긴 문자열 임시 4번째 지점(`talktalk_url` 포함)을 넣은 변형: 상자 항목 4개, 같은 브라우저 검사 모두 통과(320px 히어로 목록 x 20~300, 플로팅 목록 x 16~304). ④ 출력 이스케이프 재실행: 공격 문자열 임시 지점(`talktalk_url` 포함) + 분석 ID → 모든 HTML·XML에서 `<img src=x` 0건, `on*` 속성 0건, JSON-LD 파싱 성공, 상자 항목 글자·`aria-label`은 `&lt;img …&gt;`로 출력. 본문 규칙 9가지 입력은 이전과 같이 모두 실패(`[규칙 9]` 7건, `[규칙 12]` 2건), `{{ site.title }}`은 글자 그대로.
- **페이지 안 지도 기록 (2026-12-09 사용자 결정, Jekyll production 빌드, Chrome headless, puppeteer-core 24.43.1, axe-core 4.14.1 wcag2a·2aa·21aa, Lighthouse 13.7.0):** ① 실제 트리(Client ID 빈 값, 군포점 `map_latlng` 있음): 5개 페이지 HTML이 지도 기능 전 빌드와 바이트 단위로 같음(`cmp`, 다른 파일은 `main.css`·`main.js`와 `sitemap.xml`의 `lastmod`뿐), 끝까지 스크롤해도 `oapi.map.naver.com` 요청 0, axe 0건, 320·375·768·1280·1920px 가로 넘침 0. ② 저장소 복사본에 가짜 ID `fakeId_123-x`: `/gunpo/`에만 상자(다른 4페이지 0개·요청 0), 화면 폭 320·375·412·768·1280·1920(높이 800)에서 load 뒤 1.5초 동안 요청 0, 상자까지 스크롤하면 `maps.js?ncpKeyId=fakeId_123-x` 1번(끝까지 스크롤해도 스크립트 1개), 10px만 스크롤해도(상자가 200px 안쪽) 1번, 맨 아래로 갔다가 돌아오면 그때 1번. 1920×1200(상자 1/4 이상 보임)은 스크롤 없이 load 뒤 1번, 1920×1080·1350×940·412×823은 0. 가짜 `maps.js`(요청 가로채기로 `naver.maps.Map/LatLng/Marker` 기록용 구현을 돌려줌): `Map`이 상자에 `center` 37.3636107, 126.9405996·`zoom: 16`·`scrollWheel: false`·`zoomControl: true`로 1번, `Marker`가 같은 위치·`map` 있음·title "군포점"으로 1번, 상자 `data-state="ready"`. 인증 실패(`navermap_authFailure` 호출, 만든 지도의 `destroy` 1번)·스크립트 받기 실패·`naver` 전역 없음 → 모두 실패 문구, 버튼 남음, 페이지 오류 0. `map_url`을 지운 변형에서는 실패·JS 끔 문구에 버튼 안내 문장이 없음. **실제 네이버 `maps.js` + 가짜 ID**(`http://localhost:4000`, 네이버 요청만 허용): 스크롤 전 네이버 요청 0, 스크롤 뒤 29개(인증 요청 401), `navermap_authFailure` 1번 호출 → 상자가 실패 문구 하나로 바뀜, 화면 폭을 바꾸고 스크롤해도 그대로·페이지 오류 0. JS 끔 → JS 없음 문구만 보임·요청 0. `IntersectionObserver` 없음 → 스크롤 없이 load 뒤 지도. 상자 크기는 스크립트 전후 같음(320px 280×210, 375px 335×251, 768px 728×410, 1280·1920px 880×495), 넘침 0. axe 0건(처음·지도 뒤·실패 뒤). 출력 이스케이프: 지점명에 `"<img src=x onerror=alert(1)>'&`을 넣은 변형 → `aria-label`·`data-title`이 `&quot;&lt;img …&gt;&#39;&amp;`로 출력, HTML을 파싱해 `on*` 속성 0·`<img src=x>` 0·JSON-LD 파싱 성공. 검증 규칙 음성 테스트(복사본, 각각 빌드 → 원복): `naver_maps_client_id` `"bad id!"`·65자 → `[규칙 8]` 형식, 따옴표 없는 `12345` → `[규칙 8]` 따옴표 안내, 64자·공백만 → 통과; `map_latlng` `"37.36,126.94"`·`[37.36]`·원소 3개 → `[규칙 6]` 숫자 2개, `["37.36", "126.94"]`·`[.nan, …]`·`[true, …]` → `[규칙 6]` 따옴표 없는 숫자, `[126.94, 37.36]` → `[규칙 6]` 한국 밖·순서 확인, 값 없음·`[37, 127]` → 통과, 키 오타 `map_lating` → `[규칙 2]`. ③ Lighthouse 로컬 `/gunpo/`(모바일 기본값, 이 PC는 "CPU가 느림" 경고와 함께 TBT가 65~1289ms로 크게 흔들림): **처음 구현(200px 안쪽이면 바로 받음)**은 스크롤 없이 네이버 요청 27개가 측정 중에 일어나 성능 83/84/92(같은 때 지도 없는 빌드 94/96/98), 권장사항 77(가짜 ID의 401 콘솔 오류, `http://` 페이지에서의 http 요청) → "스크롤했거나 1/4 이상 보일 때"로 고침. 고친 뒤 8회씩 번갈아 측정: 지도 없는 빌드 성능 93·88·88·90·95·98·83·85(중앙값 89), 가짜 ID 빌드 75·89·90·93·94·79·73·92(중앙값 89.5), 두 빌드 모두 네이버 요청 0, 접근성·SEO·권장사항 100, CLS 0~0.020(지도 없는 빌드에도 있던 값). preconnect 변형(`/gunpo/`에 `oapi.map.naver.com` preconnect)은 82·91·94에 "Unused preconnect" 경고 → 넣지 않음.

- **배포본 성능 진단·수정 (2026-12-08, CP4 이후):** 배포본 `/gunpo/` 성능이 3회 중앙값 84~91로 흔들렸다(9회 중 6회 90 미만, `/`는 92~97). 점수를 깎은 것은 TBT(418~680ms)였고, 원인은 `main.js`의 사진 목록 넘침 판정이었다. 스크립트가 실행되자마자 `scrollWidth`를 읽어 페이지 첫 전체 레이아웃(약 227개 객체, 4배 CPU 감속에서 약 1.1초)을 스크립트 안에서 강제로 하게 했고, Lighthouse는 이 긴 작업을 첫 페인트 뒤로 보고 TBT에 넣었다. 사진 목록이 없는 메인은 영향이 없었다. 확인 방법: 실사이트 트레이스에서 `main.js` 실행 1155ms 안에 `Layout` 1121ms. 웹 폰트를 막아도 레이아웃 비용은 남았으므로 폰트 문제는 아니다. 수정: 처음 실행 때 판정하지 않고 `ResizeObserver`(목록과 첫 사진 칸)가 레이아웃 뒤에 부를 때 판정한다. `ResizeObserver`가 없는 브라우저는 이전처럼 `resize`·`load` 때 판정한다. 수정 후 로컬 트레이스에서 `main.js` 실행은 8~13ms. `tabindex` 동작(640px 미만에서만 넘침 → `tabindex="0"`, 폭을 바꾸면 다시 판정, JS 없으면 HTML의 `tabindex="0"` 유지)은 그대로다. 배포(`69d6a02`) 후 실사이트 3회씩 두 번: `/gunpo/` 93(85/93/99)·91(91/92/87), `/` 91·93, 접근성·SEO·권장사항 모두 100 → 두 번 다 합격. 남은 TBT(200~460ms)는 웹 폰트가 도착해 글자를 다시 배치하는 레이아웃 작업이다(트레이스에 `main.js` 코드 실행 없음). Pretendard dynamic-subset(CDN, 파일 11개)이 시차를 두고 도착하는 구조라 점수 여유가 작다. 줄이려면 폰트 구성 변경(셀프 호스팅·서브셋 축소 등)이 필요하며, 이는 §2 폰트 결정을 바꾸는 일이라 사용자와 정한다.
- **폰트 변경 기록 (2026-12-10):** 실사이트 Lighthouse(모바일, 중앙값)가 `/gunpo/` 81~85, 다른 지점 78~88로 90 아래였다. CPU 4배 느림 추적에서 `/gunpo/`의 첫 배치(Layout)가 1.16s, 2.2s 무렵 다시 배치가 0.72s였고, jsDelivr dynamic-subset이 글자 묶음 woff2 14개를 따로 받으며 받을 때마다 다시 배치하는 것이 가장 큰 원인이었다(웹 폰트를 막으면 TBT 2.8s → 1.6~1.9s). 사용자 결정(1안)으로 본문 폰트를 셀프 호스팅 "OV Body"로 바꿨다. 같은 PC 같은 조건 3회 비교: 배치 합계 1.2~1.6s → 0.46~0.58s, TBT 추정 2.0~2.3s → 1.2~1.6s. 기본 파일 69KB(사이트 글자 553자, 한글 403자), 추가 파일 244KB(한글 1,947자)는 기본 파일에 없는 글자를 쓰는 페이지에서만 받는 것을 확인했다(기본 페이지 5곳 요청 없음, 드문 글자를 넣은 시험 페이지만 요청). **배포 후 실사이트 판정(61ae0a2, Lighthouse 13.7.0 모바일):** `lh-median.mjs --prod` 합격. 3회 중앙값 성능 / 94, /gunpo/ 94, /pyeongtaek/ 91, /hwaseong-byeongjeom/ 97, /hwaseong-byeongjeom-studyroom/ 97, 접근성·SEO·권장사항 모두 100. /와 /gunpo/는 5회 중앙값도 98·94. 바꾸기 전(902a4ff) /gunpo/ 81, 지점 78~83.

---

## 9. 경계 (Boundaries)

- **항상 (Always)**
  - 내부 경로에 `relative_url`/`absolute_url`, 데이터 문자열 출력에 `escape`
  - 템플릿 이미지에 `alt`·`width`·`height`, 업로드 이미지는 가로 1600px 이하·300KB 이하 권장
  - 개발자 변경은 push 전 로컬 production 빌드 + 링크 검사 + 화면 확인
  - 검증 산출물은 저장소 밖(`mktemp -d`)에 저장
  - 테스트용 임시 데이터(긴 문자열, 임시 지점, 설정 변형, 깨진 링크)는 확인 후 즉시 원복
- **먼저 묻기 (Ask first)**
  - 모든 push (`master`는 PR 머지로만 바뀌고 머지 즉시 공개 배포, 다른 브랜치도 public 저장소에 공개)
  - 새 플러그인·외부 스크립트·폰트 추가, 분석 도구 활성화
  - 배포 워크플로의 검사 항목 완화·제거, 저장소·Pages 설정 변경
  - URL 구조(슬러그) 변경
- **하지 않음 (Never)**
  - 미리캔버스 원본 이미지·디자인 복제
  - 비밀 값을 저장소에 커밋
  - 문의 폼·개인정보 수집·결제 기능 (범위 밖)
  - 톡톡 URL 없이 첫 배포 (§11 Q7)
  - `master`에 직접 push (T12 전에는 동결, 2026-12-10부터는 PR로만 — HANDOFF §4)

---

## 10. 성공 기준 (Success Criteria)

1. 첫 배포 시 `/`, `/gunpo/`, `/pyeongtaek/`, `/hwaseong-byeongjeom/`(운영 중에는 `_branches/`에 있는 모든 지점 URL)이 `https://cakel.github.io`에서 열리고, `http://` 요청은 301과 `Location: https://cakel.github.io/…`로 넘어간다.
2. **(실제 톡톡 URL 확보 후 = 첫 배포 조건)** 404를 포함한 모든 페이지에 플로팅 버튼이 있다. 톡톡 계정은 지점마다 따로 있다(2026-12-08 사용자 결정). **지점 페이지**에서는 플로팅 버튼과 지점 히어로 버튼이 같은 `href`(그 지점의 유효 URL — 지점 `talktalk_url`, 없으면 공통 `talktalk_url`)이고 새 탭으로 열린다. **메인**에서는 플로팅·히어로·하단 CTA 버튼이, **404**에서는 플로팅 버튼이 지점 선택 상자를 열고, 상자에는 유효 URL이 있는 모든 지점이 `order` 순으로 나오며 각 항목이 그 지점 URL을 새 탭으로 연다(유효 URL이 있는 지점이 1개면 상자 없이 그 지점으로 바로 가는 링크). `require_talktalk: false`인 production 빌드에서 한 지점의 유효 URL을 없애면(지점 값과 공통 값을 빈 값·공백·키 삭제로) 그 지점 페이지의 `data-track="talktalk_click"` 요소가 0개이고 상자에서 그 지점이 빠진다. 모든 지점의 유효 URL이 없으면 사이트 전체 `data-track="talktalk_click"` 요소가 0개이고(플로팅 전화 버튼과 지점 히어로 "전화 문의"의 `data-track="phone_click"` 링크는 지점 전화번호가 있으면 남는다. 2026-12-11), `_data/site.yml`의 `phone`도 비어 있으면 하단 CTA 섹션이 없다(지점 전화번호는 하단 CTA에 쓰지 않음). `require_talktalk: true`면 유효 URL이 없는 지점이 하나라도 있을 때 빌드 실패(메시지에 그 지점 파일·이름).
3. §8 반응형 측정 폭(320~1920px, 기준점 경계 포함)에서 `scrollWidth <= clientWidth`(긴 문자열 임시 지점 포함)이고, 페이지 맨 끝에서 플로팅 버튼이 푸터 마지막 줄을 가리지 않는다(플로팅 지점 선택 상자를 연 상태 포함). 모바일 메뉴가 §6 키보드 시나리오를 만족한다.
4. Lighthouse 모바일(배포본, `/`와 `/gunpo/` 각 3회의 카테고리 점수 중앙값): 성능 ≥ 90, 접근성 ≥ 95, SEO ≥ 95, 권장사항 ≥ 90. **첫 배포(CP4)** 에 판정한다. 성능에 영향을 주는 개발자 변경은 push 전 로컬 측정(§3)으로 악화가 없는지 보고, 배포 후 배포본이 기준 미달이면 해당 변경을 `git revert`하는 것이 기본 대응이다. 소유자의 콘텐츠 변경은 이미지 경로·용량 규칙(검증 규칙 5·10)으로 **위험을 줄일 뿐 보장하지는 않는다**(픽셀 크기는 검사하지 않음 — 수정 가이드에 가로 1600px 이하 권장).
5. `scripts/check-links.mjs`(내부 링크·이미지·CSS `url()`, 외부 링크 제외)가 통과한다: 깨짐 0, 모든 페이지(404 포함) 도달, CSS 검사됨. 일부러 깨뜨린 HTML 링크·CSS `url()`·고립 페이지는 각각 실패로 잡힌다.
6. `_branches/gunpo.md`만 수정했을 때: 예약 안내(`plans`·`booking`) 변경은 `/gunpo/`에만, `thumbnail` 변경은 메인과 다른 지점 페이지의 군포 카드에 반영된다.
7. 4번째 지점은 `_branches/<새슬러그>.md`(검증 규칙의 필수 필드)와 이미지 추가만으로 생성되고, 메인 카드·헤더 메뉴·푸터·히어로 부제·다른 지점 페이지의 "다른 지점 보기"에 자동으로 나타난다. 규칙 위반(필드 누락, 슬러그 형식, front matter 없음, 없는 이미지 경로, 잘못된 타입, description 중복 등)은 빌드 실패와 한국어 메시지로 알려 준다.
8. 도메인 독립성(§8의 두 grep 0건). 전용 도메인 이전 절차(GitHub 계정에서 도메인 확인 → DNS 설정 → 저장소 Pages 설정 Custom domain 등록 → HTTPS 강제 → `url` 변경 → 네이버 클라우드 콘솔 Maps Application의 Web 서비스 URL에 새 도메인 추가 → 새 도메인의 지점 페이지에서 지도가 나오는지 확인)가 수정 가이드에 있다. Client ID `d5y5el52b0`은 `https://cakel.github.io`·`http://localhost:4000`에만 등록되어 있어, 이 단계를 빠뜨리면 새 도메인의 모든 지도가 인증 실패 문구로 바뀐다. ※ Actions 배포에서는 `CNAME` 파일로 도메인을 설정할 수 없다(무시됨).
9. 메인 `<title>` "오피스 밸리 | 경기 남부 공유오피스", 지점 "군포점 | 오피스 밸리" 형식, 404 "페이지를 찾을 수 없습니다 | 오피스 밸리". 모든 페이지의 title·description이 서로 다르다(검증 규칙 11). og:image·canonical은 `url` 기준 HTTPS 절대 URL이고 og:image 파일이 실제로 있다. `<html lang="ko-KR">`. `sitemap.xml`에 메인과 지점 페이지 전부(지금 5개), 404 없음. 404에 `noindex`. 데이터에 넣은 HTML은 이스케이프되어 출력된다.

---

## 11. 결정 사항 (2026-12-06)

| # | 질문 | 결정 |
|---|---|---|
| Q1 | 로컬 미리보기 방식 | Jekyll + Ruby 로컬 설치. Python 빌드 대안 기각. |
| Q2 | 제목 폰트 | 무료 폰트: Gmarket Sans Bold(제목, 셀프 호스팅) + Pretendard(본문 — 처음엔 CDN, 2026-12-10부터 셀프 호스팅 "OV Body"). 라이선스는 R4·assets/fonts/OFL-Pretendard.txt. |
| Q3 | 방문 분석 | 구조만 준비, 기본 꺼짐. 클릭 이벤트는 GA4만. |
| Q4 | 톡톡 아이콘 | 네이버 공식 아이콘(소유자 제공). 없으면 임시 버튼. **2026-12-08 사용자 결정:** 공식 상담 버튼 이미지 대신 talk.naver.com이 쓰는 아이콘 `https://talk.naver.com/nstatic/icons/android-chrome-192x192.png`(192×192, 투명 배경 PNG)를 `assets/images/common/talktalk.png`로 사용(`talktalk_icon_size: [56, 56]` 그대로, 표시 크기의 3배 이상 해상도). 공식 버튼 이미지를 받으면 같은 경로의 파일만 바꾼다(R3). **2026-12-11 확인:** 운영자가 "실제 톡톡 아이콘으로 바꾸기"를 정했으나, 조사 결과 초록 말풍선 안의 흰 N이 지금의(리브랜딩된) 네이버 톡톡 마크였다 — talk.naver.com의 파비콘·웹 앱 manifest 아이콘, 공유 이미지(`…/rebrand/img/naver_talktalk.png`), App Store "네이버 톡톡 파트너센터" 아이콘이 모두 같은 마크이고, 저장소 파일은 `android-chrome-192x192.png`와 SHA-256이 같다. 더 공식적인 상담 버튼용 이미지 파일은 공개된 것이 없다(파트너센터는 로그인 뒤 스크립트 배너만 제공). **2026-12-11 사장님 요청으로 교체:** 눈 두 개가 있는 예전 톡톡 말풍선(블로그 appcomo/221405376853의 `naver_talktalk_color.png`, 비공식 배포본)을 192px로 만들고 안쪽을 흰색으로 채워 `talktalk.png`에 넣었다. 이전 N 아이콘은 `talktalk-n-backup.png`로 남겼다. |
| Q5 | 실제 콘텐츠 | 임시 정보로 제작("(임시)", "OO만원" 표기). |
| Q6 | CI/CD | GitHub Actions 배포 승인. |
| Q7 | 첫 배포 시점 | 톡톡 URL을 받은 뒤 첫 배포(T12). |
| Q8 | 빌드 구성 | Jekyll 4.4 + linkinator. `github-pages` gem·html-proofer 사용 안 함. |
| Q9 | 톡톡 계정 (2026-12-08 사용자 결정) | 지점마다 따로(군포 `wcst7v`, 평택 `wcea5e`, 화성병점 `wgm3vua`). 지점 front matter `talktalk_url`, 공통 `talktalk_url`은 예비 주소. 메인·404는 **지점 선택**, 지점 페이지는 그 지점으로 바로. `require_talktalk: true`(첫 배포 조건, 지점마다 유효 URL). 2026-12-09 화성병점 스터디룸 `w4og0o` 추가(화성병점을 두 페이지로 나눈 임시 결정). **2026-12-11 직원 답변:** 두 계정을 계속 따로 운영 — `/hwaseong-byeongjeom/`(화성 병점점: 회의실·스터디룸·사무실)은 `wgm3vua`, `/hwaseong-byeongjeom-reading-room/`(화성 병점점 독서실, 옛 `/hwaseong-byeongjeom-studyroom/`에서 옮김)은 `w4og0o`. |

## 12. 남은 확인 사항

| # | 내용 | 처리 |
|---|---|---|
| R1 | Pages 배포 전환 | **처리 완료(T12, 2026-12-08):** `build_type: workflow`, `https_enforced: true`(2026-12-10 `gh api` 확인, 사용자 지정 도메인 없음). 전환 전에는 legacy(`master` `/`), `https_enforced: false`(실측: `http://`가 200)였다. T12에서 `gh api -X PUT repos/cakel/cakel.github.io/pages -f build_type=workflow`로 전환, 배포 후 `-F https_enforced=true`. |
| R2 | 톡톡 URL·공식 아이콘 | **URL: 2026-12-08 소유자 제공 — 지점마다 하나씩**(군포 `https://talk.naver.com/ct/wcst7v`, 평택 `https://talk.naver.com/ct/wcea5e`, 화성병점 `https://talk.naver.com/ct/wgm3vua`, 2026-12-09 화성병점 스터디룸 `https://talk.naver.com/ct/w4og0o` 추가 — 2026-12-11부터 각각 화성 병점점·화성 병점점 독서실 페이지). 지점 front matter에 넣었고 검증 규칙 8을 그대로 통과했다(production 빌드, 규칙 수정 불필요). **T12 ①에서 할 일: 네 URL을 브라우저에서 하나씩 열어 각각 상담 대화 화면이 뜨는지 확인**(링크 검사는 외부 URL을 검사하지 않음). URL을 새로 받거나 바꿀 때도 검증 규칙 8을 통과하는지 먼저 보고, 통과하지 못하면 URL을 자르지 말고 규칙을 실제 형식에 맞게 고친다. 아이콘은 나중에 넣어도 됨(임시 버튼). |
| R3 | 네이버 톡톡 아이콘 사용 가이드 | **2026-12-11: 지금 파일이 네이버 톡톡의 현재 공식 마크임을 확인(Q4), 교체 없음.** 공개된 톡톡 전용 사용 조건은 찾지 못했다. 가장 가까운 네이버 규칙(파트너센터 알림받기 버튼 가이드: 네이버 아이콘의 모양·색·비율을 바꾸지 않음)에 맞춰 색·자르기·찌그러뜨리기를 하지 않는다. 가이드·버튼 이미지가 필요하면 파트너센터 → 설정 → 톡 배너/QR코드 다운(로그인 필요). **2026-12-08: 사용자가 talk.naver.com 파비콘 사용을 결정(Q4).** 이 파일은 네이버의 "상담 버튼용" 배포 이미지가 아니므로, 네이버 톡톡 파트너센터에서 공식 버튼 이미지·사용 가이드를 받게 되면 아래 기준으로 교체를 검토한다. 파일을 받을 때 함께 확인. §6 플로팅 버튼 규칙보다 우선. 결과로 `talktalk_icon_size`와 라벨 결합 여부 확정. 원본은 표시 크기의 2배 이상 해상도로 받는다(Lighthouse `image-size-responsive`). |
| R4 | Gmarket Sans 라이선스 | T2에서 제작사 원문으로 **셀프 호스팅·woff2 변환·서브셋** 허용 여부 확인, 라이선스 파일은 `.txt`로 저장(`.html`이면 링크 검사 도달성에 걸림). ① 셀프 호스팅 또는 변환 불허 → Pretendard 단일 폰트. ② 서브셋 허용 → **KS X 1001 한글 2,350자 + ASCII·문장부호**로 서브셋 후 preload. ③ 서브셋 불허 → 전체 woff2를 preload 없이 `font-display: swap`으로만, 성능 기준 미달 시 Pretendard 단일로 전환.<br>**T2 결정 (2026-12-07): 분기 ②.** 근거: 제작사 페이지(https://corp.gmarket.com/fonts/)가 "SIL Open Font License에 따라 개인 또는 기업이 영리적, 비영리적 목적으로 자유롭게 사용"이라고 밝히고, 배포 TTF(`GmarketSansTTF.zip`)의 name 테이블 라이선스 원문이 OFL 1.1 + **예약 폰트 이름(RFN) "Gmarket Sans Font"** 다. OFL은 수정(서브셋·형식 변환 포함 — OFL FAQ 2.2·2.6)과 재배포·셀프 호스팅(FAQ 2.1)을 허용하지만, 조건 3에 따라 **수정본은 예약 이름을 쓸 수 없다**(한국어 요약도 "수정 시 'G마켓산스 폰트'라는 명칭은 사용할 수 없습니다"). 그래서 서브셋 woff2의 name 테이블과 CSS `font-family`를 **`"OV Heading"`** 으로 바꿨다(계획의 `"GmarketSans"`에서 변경 — 예약 이름과 겹치는 이름을 피함). 결과물: `assets/fonts/OVHeading-Bold.woff2`(GmarketSansTTFBold.ttf → KS X 1001 한글 2,350자 + ASCII + 문장부호 일부, hinting 제거, 약 111KB), `assets/fonts/OFL-GmarketSans.txt`(수정 내역 + 원 저작권 표시 + OFL 원문). 만드는 방법: `uv run --with fonttools --with brotli`로 fontTools `subset`(flavor woff2, name ID 전체 유지 후 1·3·4·6 교체(3은 `1.000;OVHeading-Bold`로 원본 이름 없이), 10은 수정 고지 문구로 교체, 원본에서 RFN이 들어간 16·17·7 제거, 원본에 있던 ko-KR(1042) ID 2 `Regular`는 영문 `Bold`와 어긋나 제거, OS/2 fsSelection·head macStyle을 Bold로 맞춤 — 렌더링에는 영향 없음). `head.html`에서 preload, `@font-face`는 `font-weight: 700`, `font-display: swap`. 검증 규칙 10의 "R4 결과에 따른 폰트 파일" = 위 두 파일. |
| R5 | 롤백 2종 | ① **개별 변경**: `git revert <커밋>`(merge 커밋이면 `-m 1`) → push. ② **전환 자체(To-Do 사이트 복귀)**: 아래 절차. |

### R5 ② 전환 롤백 절차
```bash
bash scripts/rollback-todo.sh      # 중간에 실패하면 원인을 고친 뒤 같은 명령을 다시 실행 (끝난 git 단계는 건너뜀)
```
`scripts/rollback-todo.sh` 내용(계약). 두 단계로 나뉘고, 어느 지점에서 실패해도 원인을 고친 뒤 다시 실행하면 이어서 진행된다(예외: 1단계 `git commit` 실패 — 손으로 정리한 뒤 재실행, 아래 "사전 조건·예외"):
```bash
#!/usr/bin/env bash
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
```
- 리허설: T11에서 임시 저장소(원격은 로컬 bare 저장소)에 `SKIP_PAGES=1`로 실행한다. 2단계 중 읽기 전용 부분(`builds/latest` 대기 루프·`curl` 판정)은 현재 legacy 상태의 실제 사이트를 대상으로 따로 실행해 본다. Pages 설정 PUT은 리허설하지 않는다(§13).
- 실행 위치: `master`를 체크아웃할 수 있는 곳, 즉 **`master`가 체크아웃된 원본 작업 폴더나 새 clone**에서 실행한다. `master`가 다른 워크트리(`git worktree`로 만든 추가 작업 폴더)에 이미 체크아웃되어 있으면, 그 밖의 워크트리에서는 `git switch master`가 `fatal: 'master' is already used by worktree at ...`로 실패한다(T11 실측 2026-12-07, git 2.55: 종료 코드 128, 원격·현재 브랜치 변화 없음 — 실패해도 손상은 없고 올바른 위치에서 다시 실행하면 된다). `git worktree list`에서 `[master]`가 붙은 경로가 실행 위치다. 스크립트는 계약대로 두고 별도 확인을 넣지 않는다.
- 사전 조건·예외(이어서 진행되지 않는 지점): 실행 전에 `git config user.name`과 `git config user.email`이 둘 다 값을 출력하는지 확인한다(git 사용자 이름·이메일 = 커밋 작성자 정보). `git commit`에서 실패하면 위의 "다시 실행하면 이어서 진행" 약속이 지켜지지 않는다. 이때 이미 `rollback/todo-site-*` 브랜치로 옮겨 가 파일 삭제·복원이 스테이징된(커밋 대기 목록에 올라간) 상태라, 다시 실행하면 "작업 트리에 변경이 있음"으로 멈춘다. T11 실측(2026-12-07, git 2.55, 임시 bare 원격): ⓐ 사용자 이름·이메일 미설정 → `Author identity unknown`, 종료 코드 128 ⓑ 실패하는 pre-commit hook → 종료 코드 1. 두 경우 모두 원격은 변하지 않았다. 복구: 원인(이름·이메일 설정, hook 문제)을 고친 뒤 그 작업 폴더에서 `git reset --hard; git switch master; git branch -D rollback/todo-site-<시각>`(브랜치 이름은 `git branch`로 확인) → 다시 `bash scripts/rollback-todo.sh`. 실측에서 이 복구 뒤 재실행은 정상 완료(`SKIP_PAGES=1`)됐다. 스크립트는 계약대로 둔다(남은 `rollback/*` 브랜치를 자동으로 처리하도록 바꾸는 것은 계약 변경이라 하지 않음).
- 순서 이유: To-Do 소스를 먼저 push한 뒤 legacy로 바꿔야 legacy 빌더가 Jekyll 4 소스를 빌드하는 순간이 없다.
- **새 사이트로 재전환:** 순서를 반대로 한다. (legacy 상태에서 Jekyll 4 소스를 push하면 legacy 빌더가 빌드하게 되므로)
  1. 계획 T12 ③과 같이 `build_type=workflow`로 전환(422 대비 `source` 병기)하고 배포 브랜치 정책 확인
  2. `git log --grep '^롤백: To-Do 사이트 복원' --format=%H -n 1`로 롤백 커밋을 찾아 `git revert --no-edit <커밋>` → master push
  3. `bash scripts/ci-status.sh`로 deploy 성공 확인, 계획 T12 ⑤와 같이 `https_enforced` 확인
- `.nojekyll` 때문에 `docs/*.md`가 원문 파일로 사이트에서 열릴 수 있다(저장소가 public이라 내용은 이미 공개 상태). 롤백 직후 사용자에게 이 점을 알린다.

## 13. 검토에서 받아들인 절충 (trade-off)

| 내용 | 받아들인 이유 |
|---|---|
| 세 지점의 존재를 강제하지 않음(최소 1개만) | 폐점 등 의도적 삭제를 막지 않기 위해 |
| Actions `uses:`를 커밋 SHA가 아닌 major 태그로 고정 | GitHub 공식 권장 방식, 1인 운영에서 SHA 갱신 부담이 더 큼 |
| 배포본 Lighthouse는 네트워크·CDN 변동이 있음 | 같은 환경·버전 기록, 미달 시 진단 후 사용자와 결정(§8) |
| 검증기·링크 검사기 음성 테스트는 CI가 아닌 작업 단위 수동 실행 | 소유자 push마다 수십 번 빌드하는 비용 대비 이득이 작음. 검증기를 고치는 개발자 변경 시 계획의 해당 음성 테스트를 다시 실행 |
| Windows 로컬 링크 검사는 대소문자 오류를 못 잡음 | Linux CI가 보장(§3 한계) |
| Markdown 본문 이미지는 크기 속성 없음 | 소유자 편의 우선, 레이아웃 이동은 감수(§5) |
| 페이지 안 네이버 지도(2026-12-09 사용자 결정): 페이지를 다 연 뒤 방문자가 지도 근처까지 스크롤하거나 지도가 처음부터 화면에 1/4 이상 보이면(태블릿·큰 모니터) 브라우저가 네이버 서버(`oapi.map.naver.com`, 지도 타일 서버)에 직접 요청한다. 이때 방문자의 IP·브라우저 정보·이 페이지 주소(Referer)가 네이버에 전달되고 네이버가 쿠키를 둘 수 있다. Client ID는 페이지 소스에 보이는 공개 값이다(콘솔에 등록한 Web 서비스 URL에서만 동작) | 지도를 보러 온 방문자에게 필요한 동작이다. 페이지를 여는 동안에는 요청하지 않지만, 지도가 처음부터 보이는 화면에서는 스크롤하지 않아도 요청한다(§6 "불러오는 시점" ②, 2026-12-09 실측: 768×1024·2560×1440에서 4개 지점 페이지 모두, 1920×1080에서 `/hwaseong-byeongjeom/`). 사용량 한도·요금은 네이버 클라우드 콘솔에서 확인한다. 장애·인증 실패 때도 "네이버 지도에서 보기" 버튼은 남는다 |
| 롤백 스크립트의 Pages 설정 PUT은 사전 리허설하지 않음 | 실제 저장소 설정을 바꾸는 작업이라 리허설 자체가 위험. git 단계·읽기 전용 확인 단계는 T11에서 실행해 보고, PUT 형식은 T12 ③의 같은 엔드포인트 사용으로 확인됨 |
