# 핸드오프: 오피스 밸리 사이트 구현 (T12 배포만 남음)

- 갱신: 2026-12-08. T0~T11, T9 후속, 지점별 톡톡(bcb935b), PR #1 리뷰 반영(6fbd685)까지 끝난 상태. 롤백 태그 `todo-site-final`은 이미 원격에 있다
- **새 clone 전에:** 이 문서를 고친 커밋까지 `feature/officevalley`가 원격에 push되어 있어야 한다. 원래 PC에서 `git ls-remote origin refs/heads/feature/officevalley`가 `git rev-parse HEAD`와 같은지 확인한다. 다르면 새 clone에 리뷰 반영 수정이 빠져 있어서, T12가 그 이전 상태를 배포하게 된다
- 브랜치: `feature/officevalley` (PR #1, draft). **master는 T12 전까지 건드리지 않는다. PR #1도 T12 전에는 merge하지 않는다.**
- 근거 문서: [의도](intent/officevalley.md) · [스펙 v13](spec/officevalley-site.md) · [계획 v13](spec/officevalley-plan.md) · [콘텐츠 수정 가이드](EDITING.md)

이 문서는 다른 PC나 새 세션에서 T12(배포)를 이어받는 데 필요한 내용을 다룬다. CP는 계획 §4의 검증 체크포인트(CP2: T6 후, CP3: T9 후, CP4: 배포 후), R번호는 스펙의 위험 항목(R2: 톡톡 아이콘, R5: 롤백)이다. "legacy 방식"은 GitHub Pages가 Actions 없이 master 브랜치를 직접 빌드하는 예전 설정을 말한다. §1 프롬프트를 붙여 넣고, §2 환경 준비 → §3 상태 확인 → §4 T12 순서로 읽는다. §6은 이전 작업에서 실제로 겪은 함정이다.

## 목차
1. [새 PC의 Claude Code에 붙여 넣을 프롬프트](#1-새-pc의-claude-code에-붙여-넣을-프롬프트)
2. [환경 준비](#2-환경-준비-새-pc에서-한-번)
3. [현재 상태 확인](#3-현재-상태-확인)
4. [남은 작업: T12 배포](#4-남은-작업-t12-배포)
5. [지켜야 할 제약](#5-지켜야-할-제약-사용자-결정)
6. [겪은 함정](#6-겪은-함정-다시-겪지-않도록)
7. [작업 방식(워크플로 스크립트)](#7-작업-방식-워크플로-스크립트)

## 1. 새 PC의 Claude Code에 붙여 넣을 프롬프트

```text
docs/HANDOFF.md를 끝까지 읽고 그대로 이어서 진행해 주세요.
오피스 밸리 사이트의 T12(배포)를 진행합니다. 지점별 네이버 톡톡 URL 3개는 이미 지점 파일에 들어 있습니다(2026-12-08). T12 진행을 승인합니다.
- 먼저 HANDOFF.md §2의 환경 준비와 §3의 상태 확인을 하고, 결과가 문서와 다르면 멈추고 알려 주세요.
- T12는 계획(docs/spec/officevalley-plan.md) T12의 진입 체크리스트와 순서 ①~⑤를 그대로 따릅니다. master를 체크아웃할 수 있는 폴더(§2의 새 clone, 또는 `git worktree list`에서 [master]가 붙은 폴더)에서 진행하고, ①의 커밋은 feature/officevalley에 만듭니다.
- Pages 설정 변경(PUT)과 master push는 순서대로 하되, 각 단계 결과를 확인한 뒤 다음 단계로 넘어갑니다. 실패하면 멈추고 보고합니다.
- 리뷰는 Claude 서브에이전트만 씁니다(Codex·agy 사용 안 함).
```

## 2. 환경 준비 (새 PC에서 한 번)

```powershell
# 저장소와 브랜치 (T12는 master로 전환해야 하므로 git worktree가 아닌 일반 clone 폴더에서 한다)
git clone https://github.com/cakel/cakel.github.io.git
cd cakel.github.io
git switch feature/officevalley
git log -1 --format=%h                     # 바로 아래 명령과 같은 값이어야 함(이 문서를 고친 커밋이 맨 위 = 최신 상태를 받음)
git log -1 --format=%h -- docs/HANDOFF.md
git merge-base --is-ancestor 6fbd685 HEAD; if ($LASTEXITCODE -eq 0) { 'ok' }   # ok가 나와야 함(PR #1 리뷰 반영 포함)
git rev-parse todo-site-final              # 8ef7c51…이 나와야 함. 롤백 기준점(기존 To-Do 사이트 마지막 커밋)이며 이미 원격에 push됨
# 태그가 없다고 나오면 git fetch origin --tags 후 다시 확인한다. 태그를 새로 만들지 않는다(이미 있으면 git tag가 "already exists"로 실패)

# git 사용자 정보 (없으면 커밋과 rollback-todo.sh가 실패한다)
git config --global user.name                 # 값이 나오는지 확인
git config --global user.email
# 없으면 사용자에게 받은 값으로: git config --global user.name "<이름>"; git config --global user.email "<이메일>"

# Ruby 3.3 + DevKit (계획 T0, 스펙 §3)
winget install --id RubyInstallerTeam.RubyWithDevKit.3.3 --exact --silent --accept-package-agreements --accept-source-agreements
$env:Path = [Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [Environment]::GetEnvironmentVariable("Path","User")
ridk install 3
bundle install
npm ci
```
- 필요한 도구: Node 24, npm 11 이상(12.0.2에서도 `npm ci` 결과 같음), `uv`(Python 보조 스크립트용), `gh`(로그인됨). CI 워크플로 문법 검사가 필요하면 `winget install --id rhysd.actionlint --exact`.
- Ruby는 기본 위치 `C:\Ruby33-x64\bin`을 가정한다. Git Bash에서는 `export PATH="/c/Ruby33-x64/bin:$PATH"`가 필요할 수 있다.

## 3. 현재 상태 확인

```bash
git log --oneline -13         # 맨 위는 이 문서를 고친 커밋(git log -1 --format=%h -- docs/HANDOFF.md 값)이고,
                              # 그 아래로 6fbd685(PR #1 리뷰 반영), bcb935b(지점별 톡톡), b62827d, 6d4f903 … dab6619(T6), 87d488e 순서가 보여야 함
                              # (이 문서를 고친 커밋이 6fbd685 자신이면 6fbd685가 맨 위이고 나머지는 같다)
git status -sb                # feature/officevalley가 origin과 같아야 함(ahead·behind 표시 없음)
git ls-remote origin refs/tags/todo-site-final   # 8ef7c51… (롤백 태그, 이미 원격에 있음)
rm -rf _site .jekyll-cache
JEKYLL_ENV=production bundle exec jekyll build
node scripts/check-links.mjs --self-test && node scripts/check-links.mjs --site _site   # 둘 다 종료 코드 0
git ls-remote origin refs/heads/master    # 8ef7c51… (To-Do 사이트 그대로)
```
- 빌드 경고는 없어야 한다. 톡톡 아이콘은 2026-12-08부터 talk.naver.com 파비콘(`assets/images/common/talktalk.png`)을 쓴다(스펙 Q4·R3). 그 전에는 아이콘 파일이 없어 `[규칙 8]` 경고 1건이 정상이었다.
- 링크 검사는 한 번 통과로 믿지 말고 여러 번(예: 10회) 돌려 매번 통과하는지 본다.

### 완료된 작업
| 작업 | 커밋 | 요약 |
|---|---|---|
| T0 | — | Ruby 3.3.13, bundler 2.5.22, DevKit (PC마다 다시 설치) |
| T1 | 723580f | Jekyll 4.4.1 뼈대, `check-links.mjs`(linkinator 8.1.0 라이브러리), To-Do 사이트 제거 |
| T2 | d2ee9dd | 디자인 토큰, Pretendard v1.3.9, Gmarket Sans 서브셋(**"OV Heading"**으로 개명 — OFL 예약 이름), 링크 검사 결정성 수정 |
| T3 | b56db66 | 지점 3곳, `_plugins/validate_content.rb` 규칙 0~10, 헤더·푸터·모바일 메뉴, 임시 이미지 |
| T4 | 9bf389f | 메인 페이지, `talktalk-url/button` include |
| T5 | c7906db | 지점 상세 페이지, 검증 규칙 12 |
| T6 | dab6619 | OG 이미지(1200×630) 마감, 임시 히어로 이미지 4개에 "(임시)" 워터마크 격자 → CP2 |
| T7 | f17f152 | 톡톡 플로팅 버튼, 분석 스크립트(GA4·네이버, production + ID 있을 때만), 상담 클릭 이벤트 |
| T8 | 23f9021 | favicon 링크, 검증 규칙 11(title·description 누락·중복) |
| T9 | 0e0528a | 반응형·접근성 수정(본문 `<pre>` 줄바꿈, 좁은 화면 표), `scripts/lh-median.mjs` → CP3 |
| T11 | 2cce5cf | `.github/workflows/pages.yml`, `scripts/ci-status.sh`, `scripts/rollback-todo.sh`, 롤백 리허설 5개 시나리오 |
| T10 | b54307a | `docs/EDITING.md`, `docs/images/editing-flow.svg`·`rollback.svg` |
| T9 후속 | 6d4f903 | 본문 표 12칸 이상은 빌드 실패(11칸 경고) — 2026-12-08 사용자 결정 |
| (문서) | b62827d | 이 핸드오프 문서를 T12만 남은 상태로 갱신 |
| 지점별 톡톡 | bcb935b | 지점 페이지는 자기 지점 톡톡, 메인·404는 지점 선택 상자. URL 3개 입력, `require_talktalk: true` |
| PR #1 리뷰 반영 | 6fbd685 | `_plugins/seo_undated.rb`(지점 페이지 SEO 타입), `main.js`가 실패해도 메뉴가 보이게 대비, 링크 검사 포트 재시도, 규칙 9 `{::options}` 정밀화 |

### 확인된 결과
- **CP2:** 4개 페이지 × 375·1280px에서 이미지 정상, 가로 넘침 0.
- **CP3:**
  - 320~1920px 9가지 폭 × 6페이지에서 가로 넘침 0.
  - 메뉴 키보드 시나리오 통과, axe 위반 0건, 텍스트 대비 최소 5.31.
  - 최종 HTML 기준 이스케이프·본문 안전 테스트 재실행 통과.
  - Lighthouse 로컬 측정(13.7.0, 모바일, 3회 중앙값)은 아래 표와 같다. 기록 전문은 스펙 §8 "T9 로컬 기록"에 있다.

    | 페이지 | 성능 | 접근성 | SEO | 권장사항 |
    |---|---|---|---|---|
    | `/` | 100 | 100 | 100 | 100 |
    | `/gunpo/` | 99 | 100 | 100 | 100 |
- **CI:** `pages` 워크플로가 `feature/officevalley`에서 통과했다(build 성공, deploy는 master 전용이라 skip — 의도된 동작). T12 ②의 "CI 실증"은 사실상 끝난 상태지만, T12 ①의 커밋을 push한 뒤 다시 확인한다.

## 4. 남은 작업: T12 배포

- **진입 조건:** 실제 네이버 톡톡 URL 확보 + 사용자 승인. 둘 다 없으면 시작하지 않는다. URL은 2026-12-08 지점별로 받아 `_branches/*.md`의 `talktalk_url`에 넣었고 `require_talktalk: true`도 켰다(스펙 §11 Q9, 계획 "지점별 톡톡").
- **순서:** 계획 T12의 진입 체크리스트와 ①~⑤를 그대로 따른다. 요약하면 다음과 같다.
  1. 지점별 URL 3개(군포 `wcst7v`, 평택 `wcea5e`, 화성병점 `wgm3vua` — 전체 주소는 계획 T12 ①)를 브라우저에서 하나씩 열어 각각 상담 화면이 뜨는지 확인 → production 빌드·링크 검사 → (바뀐 것이 있으면) 커밋
  2. `git push origin todo-site-final`(태그는 이미 원격에 있어 `Everything up-to-date`가 정상이다. 다시 확인하는 의미) → feature 브랜치 push → `bash scripts/ci-status.sh`로 build 통과 확인
  3. Pages를 Actions 방식으로 전환(`build_type=workflow`)하고 배포 브랜치 정책 확인
  4. `git switch master && git merge --ff-only feature/officevalley && git push origin master` → deploy 성공 확인
  5. `gh api -X PUT …/pages -F https_enforced=true`로 HTTPS 강제를 켜고 `true`인지 확인. 인증서 발급 전이라 거절되면 몇 분 간격으로 재시도하고 30분 넘게 실패하면 보고
- ③의 422 대비 옵션과 배포 브랜치 정책 확인 방법은 계획 T12 ③에 있다.
- **실행 위치:** ④의 `git switch master`는 master를 체크아웃할 수 있는 폴더에서만 된다. `git worktree list`에서 `[master]`가 붙은 폴더나 새 clone에서 진행한다(§6-9).
- **확인(CP4):** `curl -sI http://cakel.github.io/`, `node scripts/check-links.mjs --base https://cakel.github.io/`, Lighthouse `--prod` 판정(스펙 §3의 반복문 주소를 `https://cakel.github.io/`로 바꿔 `/`와 `/gunpo/`를 각 3회 측정해 JSON을 만든 뒤 `node scripts/lh-median.mjs --prod <폴더>/lh-*.json`), 5개 페이지에서 톡톡 버튼 클릭.
- **문제가 생기면:** 개별 변경은 `git revert`, 사이트 전체는 `bash scripts/rollback-todo.sh`(스펙 R5, 가이드 §15). 흐름은 [롤백 다이어그램](images/rollback.svg)에 있다.

### 남은 minor 지적 (배포를 막지 않음)
- `og.png`에 지점 목록이 그림으로 들어 있어 지점을 추가하면 다시 만들어야 한다.
- `transport`·`facilities`에 공백만 넣으면 빈 항목이 보인다(가이드에 안내, 템플릿은 그대로).
- 롤백 스크립트의 "다시 실행하면 이어서 진행"이 안 되는 예외는 브랜치 전환과 커밋 사이 어디서 실패해도 생기는데, 문서에는 `git commit` 단계로만 적혀 있다.
- 규칙 11·12의 `--incremental` 빌드 동작이 스펙에 적혀 있지 않다.
- `scripts/*.sh`는 실행 권한 없이(100644) 커밋되어 있다. 문서는 모두 `bash scripts/…`로 실행한다.

## 5. 지켜야 할 제약 (사용자 결정)

- **push:** 사용자가 승인한 범위에서만 한다. `feature/officevalley` push는 승인됨(2026-12-08). 롤백 태그 `todo-site-final`(8ef7c51)은 이미 원격에 push되어 있다. master push는 T12 승인과 함께 한다.
- **master:** T12까지 건드리지 않는다. PR #1도 **T12 전에는 merge 금지**다. Pages가 지금 legacy 방식으로 master를 빌드하고 있어서, merge하면 기존 사이트가 깨진다.
- **첫 배포:** 실제 톡톡 URL을 받은 뒤에만 한다.
- **디자인:** 미리캔버스 템플릿은 분위기만 참고하고 복제하지 않는다.
- **리뷰어:** Claude 서브에이전트만 쓴다(Codex·agy 사용 안 함).
- **리뷰 수렴 기준:** 설계·보안·순서·내부 모순만 blocker·major로 센다. 실행하면 드러나는 도구 동작 세부 사항은 "구현 시 확인" 항목으로 분리한다.
- **개인정보:** 사용자의 이메일 등 개인 정보를 외부 요청에 넣지 않는다.
- **본문 표:** 12칸 이상은 빌드 실패, 11칸은 경고(2026-12-08 결정).

## 6. 겪은 함정 (다시 겪지 않도록)

1. **링크 검사 결정성**
   - linkinator에 시작 경로 2개를 한 번에 주면 크롤링 순서에 따라 CSS 검사가 빠진다(약 10%).
   - 무작위 포트가 fetch 금지 포트에 걸리는 경우도 있다.
   - 둘 다 `check-links.mjs`에 수정돼 있다(`checkEach`, `safePort`). **한 번 통과로 믿지 말고 반복 실행으로 확인한다.**
2. **Windows Node 24에서 `process.exit()`가 비정상 종료**(종료 코드 127)했다. `process.exitCode`를 쓴다.
3. **Git Bash 경로 변환**
   - `rev:path` 형식(`origin/master:.nojekyll`)이나 `/docs` 같은 인자는 다른 경로로 바뀐다. `/` 하나만 준 인자도 `C:/Program Files/Git/`로 바뀐다(스크린샷 스크립트에 페이지 경로 `/`를 넘길 때 겪음).
   - `git ls-tree`를 쓰거나 `MSYS_NO_PATHCONV=1`을 둔다.
   - 반대로 쉼표로 이은 `--config "_config.yml,/c/…"` 안의 `/c/…`는 바뀌지 않으므로 `C:/…` 형식으로 쓴다.
4. **남은 `jekyll serve` 프로세스**
   - 테스트 에이전트가 띄운 서버가 남아 `_site`를 dev 설정으로 계속 다시 써서 검증을 오염시켰다.
   - 서버는 반드시 타임아웃을 걸고, 자기 PID로만 종료한다.
   - 임시 빌드는 `-d <scratch>/site --disable-disk-cache`로 한다.
5. **명령이 멈춰 7시간 정지**
   - T5 검증 에이전트가 끝나지 않는 명령에서 멈췄다.
   - 오래 걸릴 수 있는 명령에는 모두 타임아웃을 건다. `python -`처럼 표준 입력을 기다리는 형태는 쓰지 않는다.
6. **폰트 이름:** 수정본(서브셋)에는 "Gmarket Sans" 이름을 쓸 수 없다(OFL 예약 이름). 이름은 "OV Heading", 파일은 `assets/fonts/OVHeading-Bold.woff2`, 라이선스 고지는 `OFL-GmarketSans.txt`다.
7. **CSS 검사 증명 자원:** preload한 폰트로는 증명할 수 없다(HTML에서 먼저 발견됨). CSS에서만 참조하는 `assets/images/common/pattern-grid.svg`를 쓴다.
8. **kramdown 설정:**
   - `auto_id_prefix: "c-"`, `header_offset: 1`이다. 본문의 `##`은 `<h3>`으로 출력된다.
   - 검증 규칙 9는 이 설정 그대로 AST를 만든다.
9. **git worktree에서는 master로 전환할 수 없다:** master가 다른 폴더에 체크아웃되어 있으면 `git switch master`가 `fatal: 'master' is already used by worktree at …`로 실패한다(종료 코드 128, 손상은 없음). T12 ④와 롤백 스크립트는 `[master]`가 붙은 폴더나 새 clone에서 실행한다.
10. **git 사용자 정보가 없는 PC:** 커밋이 `Author identity unknown`으로 실패한다. 특히 `rollback-todo.sh`가 커밋 단계에서 실패하면 다시 실행해도 이어서 진행되지 않고 손으로 정리해야 한다(스펙 R5 ② "사전 조건·예외"). 작업 전에 `git config user.name`·`user.email`을 확인한다.
11. **스크린샷 검사와 지연 로딩:** 카드·갤러리 이미지는 `loading="lazy"`라서 페이지를 끝까지 스크롤하지 않고 검사하면 "깨진 이미지"로 잘못 나온다. 스크롤한 뒤 검사한다. 또 명령줄 headless Chrome(`--screenshot --window-size=375,…`)은 375px 레이아웃을 제대로 만들지 않으므로 puppeteer·Playwright로 viewport를 지정한다.
12. **favicon.ico 404:** 브라우저가 기본으로 `/favicon.ico`를 요청한다. 사이트는 `favicon.svg`를 `<link rel="icon">`으로 알리므로 이 404는 무시해도 된다.

## 7. 작업 방식 (워크플로 스크립트)

T6~T11은 작업마다 아래 워크플로 스크립트를 Workflow 도구로 실행했다(ultracode 승인 상태). T12는 원격 설정을 바꾸는 단계가 많아 순서대로 직접 진행하고, 코드 수정이 생기면 이 스크립트로 검증한다.

- `docs/handoff/workflows/officevalley-task.js`
  - 진행 순서: 구현 → 독립 검증(계획 Verify를 전부 다시 실행하고, 링크 검사를 20회 반복) → 적대적 리뷰 → 수정. 최대 3라운드.
  - args 예: `{ "task": "T9", "repo": "<저장소 절대경로>", "scratch": "<세션 scratchpad 절대경로>" }`
- `docs/handoff/workflows/officevalley-fix.js`
  - 특정 지적을 고친 뒤 검증과 리뷰를 병렬로 돌린다.
  - args: 위 키 + `issues`(배열), 선택 `extra`(수정 에이전트에 덧붙일 지시)·`verifyExtra`(검증 에이전트에 덧붙일 지시).
  - 검증과 리뷰가 같은 작업 트리를 동시에 보므로, `verifyExtra`로 "임시 수정은 scratch 복사본에서만"이라고 지시한다.

**스크립트 사용법**
- 저장소의 파일 경로를 `scriptPath`로 넘겨 실행한다.
- 두 스크립트 모두 HARD RULES로 push·커밋·master 변경·GitHub 설정 변경을 막는다. 로컬 코드 수정과 검증에만 쓰고, 커밋·push·Pages 설정은 오케스트레이터가 직접 한다.
- 안의 Ruby 경로(`C:\Ruby33-x64`)가 새 PC와 다르면 고친다.

**워크플로가 끝난 뒤 오케스트레이터가 할 일**
1. 마지막 라운드의 verifier·reviewer가 둘 다 pass이고 blocker·major가 없는지 확인한다. 결과가 `null`이면 실패로 보고 다시 돌린다. 남으면 `officevalley-fix.js`로 고친다.
2. 커밋 전 확인:
   - `rm -rf _site .jekyll-cache` → production 빌드 → 링크 검사 10회 모두 통과.
   - 남은 `jekyll serve`·`http.server`·headless Chrome 프로세스가 없는지 확인한다(명령줄에 `--headless`가 있는 Chrome만 대상).
   - `git status`로 임시 수정이 남지 않았는지 보고, 파일은 이름을 지정해 스테이징한다.
3. 에이전트가 계획·스펙을 고쳤다면 diff를 읽고 타당한지 판단한다. 실측한 사실이나 작업에 필요한 결정은 유지한다.
4. 작업당 커밋 하나. 메시지는 한국어로, 예: `T12: 톡톡 URL 입력`. 끝에 `Co-Authored-By` 줄을 붙인다.
