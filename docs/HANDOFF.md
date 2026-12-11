# 핸드오프: 오피스 밸리 사이트 (공개 운영 중, 변경은 PR로 반영)

- 갱신: 2026-12-11(직원 답변 반영 작업, 아직 master 반영(배포) 전 — 아래 "2026-12-11 작업"). 그 전 갱신 2026-12-10: T0~T12가 모두 끝났고 사이트는 공개 운영 중이다. 첫 배포(T12)는 2026-12-08(`2b44c75`, PR #1 merge)에 했고, 지금 master는 `25060dd`(PR #5 merge)이며 deploy가 성공했다. Pages는 Actions 방식(`build_type: workflow`)이고, 사용자 지정 도메인은 없으며(`cname: null`), HTTPS 강제(`https_enforced: true`)가 켜져 있다(2026-12-10 `gh api`로 확인). `https://cakel.github.io/`에 오피스 밸리 사이트가 나온다.
- 2026-12-10에 공개한 것: 군포·평택·화성병점(회의실·스터디룸) 실제 정보와 사진, 페이지 안 네이버 지도, 메인 CC0 사진, 공간 사진 크게 보기(팝업), 휴대폰용 작은 사진, 본문 폰트 셀프 호스팅. 소유자 확인이 필요한 내용은 [docs/owner-check.md](owner-check.md)에 모았고, 답이 오면 고쳐서 PR로 다시 배포한다. 사진은 요청이 오면 새 사진을 검수(안내문 속 비밀번호·연락처, 얼굴, 상표)한 뒤 바꾼다.
- **2026-12-11 작업(아직 master 반영(배포) 전):** 직원 답변 반영([계획](plan-staff-reply.md)). 예약 안내·전화 버튼·주소 여러 곳·옮긴 주소 안내(규칙 13·14), 화성병점 재구성(독서실 새 주소 `/hwaseong-byeongjeom-reading-room/`, 옛 주소는 넘겨 줌), 요금·방 번호 삭제, 휴대폰 지도 고정. `feature/officevalley`에서 작업했고 PR로 master에 반영하기 전이다. 남은 질문은 [owner-check.md](owner-check.md).
- **2026-12-10부터 master 반영은 PR로만 한다**(feature/officevalley → master, AI 리뷰가 돈 뒤 사용자가 GitHub에서 merge commit으로 머지). 자세한 순서는 §4.
- **새 clone 전에:** 모든 변경이 `feature/officevalley`에 커밋·push되어 있어야 한다. 원래 PC에서 `git ls-remote origin refs/heads/feature/officevalley`가 `git rev-parse HEAD`와 같은지 확인한다. 다르면 새 clone에 최신 상태가 빠져 있다
- 롤백 태그 `todo-site-final`(8ef7c51, 예전 To-Do 사이트)은 원격에 있다. PR #1은 2026-12-08, PR #4·#5는 2026-12-10에 merge됨(PR #3은 사후 리뷰용이라 머지하지 않고 닫음)
- 근거 문서: [의도](intent/officevalley.md) · [스펙 v13](spec/officevalley-site.md) · [계획 v13](spec/officevalley-plan.md) · [콘텐츠 수정 가이드](EDITING.md)

이 문서는 다른 PC나 새 세션에서 작업을 이어받는 데 필요한 내용을 다룬다. CP는 계획 §4의 검증 체크포인트(CP2: T6 후, CP3: T9 후, CP4: 배포 후), R번호는 스펙의 위험 항목(R2: 톡톡 아이콘, R5: 롤백)이다. §1 프롬프트를 붙여 넣고, §2 환경 준비 → §3 상태 확인 → §4 변경을 배포하는 순서로 읽는다. §6은 이전 작업에서 실제로 겪은 함정이다.

## 목차
1. [새 PC의 Claude Code에 붙여 넣을 프롬프트](#1-새-pc의-claude-code에-붙여-넣을-프롬프트)
2. [환경 준비](#2-환경-준비-새-pc에서-한-번)
3. [현재 상태 확인](#3-현재-상태-확인)
4. [변경을 배포하는 순서](#4-변경을-배포하는-순서)
5. [지켜야 할 제약](#5-지켜야-할-제약-사용자-결정)
6. [겪은 함정](#6-겪은-함정-다시-겪지-않도록)
7. [작업 방식(워크플로 스크립트)](#7-작업-방식-워크플로-스크립트)

## 1. 새 PC의 Claude Code에 붙여 넣을 프롬프트

```text
docs/HANDOFF.md를 끝까지 읽고 그대로 이어서 진행해 주세요.
오피스 밸리 사이트는 공개 운영 중입니다(https://cakel.github.io/). 변경은 feature/officevalley에서 하고 PR로 master에 반영합니다.
- 먼저 HANDOFF.md §2의 환경 준비와 §3의 상태 확인을 하고, 결과가 문서와 다르면 멈추고 알려 주세요.
- 배포는 §4 순서대로 PR(feature/officevalley → master)을 열어서 합니다. master에 직접 push하지 않고, 머지는 제가 GitHub에서 합니다. Pages 설정은 바꾸지 않습니다.
- 각 단계 결과를 확인한 뒤 다음 단계로 넘어갑니다. 실패하면 멈추고 보고합니다.
- 리뷰는 Claude 서브에이전트만 씁니다(Codex·agy 사용 안 함).
```

## 2. 환경 준비 (새 PC에서 한 번)

```powershell
# 저장소와 브랜치 (배포는 PR로 하므로 git worktree에서도 된다. 롤백 스크립트만 master를 체크아웃할 수 있는 폴더가 필요하다 — §6-9)
git clone https://github.com/cakel/cakel.github.io.git
cd cakel.github.io
git switch feature/officevalley
git log -1 --format=%h                     # 바로 아래 명령과 같은 값이어야 함(이 문서를 고친 커밋이 맨 위 = 최신 상태를 받음)
git log -1 --format=%h -- docs/HANDOFF.md
git merge-base --is-ancestor origin/master HEAD; if ($LASTEXITCODE -eq 0) { 'ok' }   # ok가 나와야 함(배포된 master가 이 브랜치 안에 있음). 안 나오면 PR 머지 뒤 동기화가 빠진 것: git merge --ff-only origin/master 후 push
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
- 필요한 도구: Node 24, npm 11 이상(12.0.2에서도 `npm ci` 결과 같음), `uv`(Python 보조 스크립트용), `gh`(로그인됨). 본문 폰트를 다시 만들 때만 Python `fonttools`·`brotli`(`python -m pip install fonttools brotli`, 사용법은 `scripts/build-body-font.py` 맨 위). CI 워크플로 문법 검사가 필요하면 `winget install --id rhysd.actionlint --exact`.
- Ruby는 기본 위치 `C:\Ruby33-x64\bin`을 가정한다. Git Bash에서는 `export PATH="/c/Ruby33-x64/bin:$PATH"`가 필요할 수 있다.

## 3. 현재 상태 확인

```bash
git fetch origin
git log -1 --format=%h        # git log -1 --format=%h -- docs/HANDOFF.md 값과 같아야 함(이 문서를 고친 커밋이 맨 위)
git status -sb                # feature/officevalley가 origin과 같아야 함(ahead·behind 표시 없음)
git ls-remote origin refs/heads/master           # 25060dd… 또는 그보다 새 커밋(배포된 사이트). 8ef7c51이면 문서와 다름 → 멈춤
git merge-base --is-ancestor origin/master HEAD && echo ok   # ok: master에 없는 커밋은 이 브랜치에만 있음
git log --oneline origin/master..HEAD            # 다음 PR로 올라갈 커밋 목록(없으면 master와 같음)
git ls-remote origin refs/tags/todo-site-final   # 8ef7c51… (롤백 태그, 원격에 있음)
gh api repos/cakel/cakel.github.io/pages --jq '{build_type,https_enforced,cname}'   # {"build_type":"workflow","https_enforced":true,"cname":null}
rm -rf _site .jekyll-cache
JEKYLL_ENV=production bundle exec jekyll build
node scripts/check-links.mjs --self-test && node scripts/check-links.mjs --site _site   # 둘 다 종료 코드 0
```
- 사진 이력 정리(2026-12-09, §4) 전 feature 커밋 해시는 지금 없다. 그래서 위 확인은 특정 해시 대신 "origin/master가 HEAD의 조상인지"로 본다.
- 빌드 경고는 없어야 한다. 톡톡 아이콘은 2026-12-08부터 talk.naver.com 파비콘(`assets/images/common/talktalk.png`)을 쓴다(스펙 Q4·R3). 2026-12-11에 이 파일이 지금의 네이버 톡톡 공식 마크(talk.naver.com `android-chrome-192x192.png`와 같은 파일)임을 확인해 바꾸지 않았다. 그 전에는 아이콘 파일이 없어 `[규칙 8]` 경고 1건이 정상이었다. 지점 파일에 `phone`이 없으면 `[규칙 8]` 경고가 나온다(지금은 4개 모두 있음).
- 링크 검사는 옮긴 주소 안내 페이지(`redirects/`)를 시작 경로로 더한다는 줄("옮긴 주소 안내 페이지 1개를 시작 경로로 더합니다")을 출력한다. 정상이다.
- 링크 검사는 한 번 통과로 믿지 말고 여러 번(예: 10회) 돌려 매번 통과하는지 본다.

### 완료된 작업
| 작업 | 커밋 | 요약 |
|---|---|---|
| T0 | — | Ruby 3.3.13, bundler 2.5.22, DevKit (PC마다 다시 설치) |
| T1 | 723580f | Jekyll 4.4.1 뼈대, `check-links.mjs`(linkinator 8.1.0 라이브러리), To-Do 사이트 제거 |
| T2 | d2ee9dd | 디자인 토큰, Pretendard v1.3.9(이때는 CDN, 2026-12-10 셀프 호스팅으로 바꿈), Gmarket Sans 서브셋(**"OV Heading"**으로 개명 — OFL 예약 이름), 링크 검사 결정성 수정 |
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
| T12 배포 | 2b44c75 … f7bca70 | 2026-12-08. Pages를 Actions 방식으로 전환, master fast-forward, deploy 성공, HTTPS 강제. 배포 후 톡톡 아이콘(1a23e79)·성능 수정(69d6a02)·AI PR 리뷰 워크플로(PR #2) 반영 |
| 실제 지점 정보 | edef83a | 2026-12-10 공개. 군포·평택·화성병점 실제 정보와 사진(.webp), 페이지 안 네이버 지도(Client ID `d5y5el52b0`, 지점 페이지 4개 모두 좌표 있음), 화성병점을 회의실·스터디룸 두 페이지로 나눔(임시 결정, 스터디룸 톡톡 `w4og0o`). 사진 이력 정리 전 해시는 1aa2120, 652b1d6, 0949bb6 |
| 첫 공개 준비 | 1e693b9 | 메인 배경을 CC0 사진(`hero.webp`)으로, 평택점 미확인 내용은 빼서 보수적으로. [사장님 확인 목록](owner-check.md) 작성 |
| 공간 사진 크게 보기 | db5fbe2 | 공간 사진을 누르면 화면 위 `<dialog>` 팝업으로 큰 사진(이전·다음·닫기, 키보드·스와이프) |
| 휴대폰용 작은 사진 | 902a4ff | 공간 사진 `-600.webp`, 지점·메인 배경 `-800.webp`를 `srcset`으로(`_plugins/responsive_variant.rb`) |
| 본문 폰트 셀프 호스팅 | 61ae0a2 | jsDelivr Pretendard를 빼고 "OV Body"(`assets/fonts/OVBody-Variable.woff2`·`-ext.woff2`, `scripts/build-body-font.py`). 실사이트 Lighthouse 합격(a19462d에 기록) |
| PR 규칙 | PR #3·#4·#5 | PR #1 뒤 직접 push한 커밋 14개를 사후 리뷰(PR #3, 지적 0건, 머지 안 함). 이후 master 반영은 PR로만(#4 `52742dd`, #5 `25060dd`) |
| 직원 답변 반영 | — | 2026-12-11. [계획](plan-staff-reply.md). 스키마 `phone`·`booking`·`plans[].booking_url`(price 선택)·`address_label`·`addresses`·`gallery[].label`, 검증 규칙 13(네이버 예약 주소)·14(`redirects/` 옮긴 주소 안내), "요금 안내" → "예약 안내"(`booking-menu.html`), 플로팅 묶음(전화 위 + 톡톡 아래, `float-buttons.html`·`phone-float.html`, `phone_click`), 휴대폰 지도 고정, 화성 병점점(회의실·스터디룸·사무실, 주소 두 곳)과 독서실 새 주소, 요금·방 번호·0507 번호 삭제, 문서(EDITING·스펙 v13 보충·owner-check) |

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
- **CI:** `pages` 워크플로는 `feature/officevalley`에서는 build만 하고(deploy는 master 전용이라 skip — 의도된 동작), master push(PR 머지 포함)에서는 build와 deploy를 한다. master의 deploy는 2026-12-08 `2b44c75`부터 2026-12-10 `25060dd`까지 모두 성공했다. PR에는 `ai-review`(AI 코드 리뷰, `.github/workflows/ai-review.yml`)도 돈다. 리뷰를 맡는 self-hosted 러너가 바쁘면 20분쯤 기다릴 수 있다.
- **배포 방식과 별도 deploy job이 있는 이유 (2026-12-10 정리):**
  - GitHub Pages의 사이트 게시 방식은 두 가지다. 이 저장소는 ②를 쓴다(`gh api repos/cakel/cakel.github.io/pages`의 `build_type=workflow`, T12에서 바꿈).

    | | ① 브랜치에서 게시(GitHub 기본값) | ② GitHub Actions(이 저장소) |
    |---|---|---|
    | 게시하는 주체 | GitHub 내장 `pages-build-deployment`가 브랜치를 직접 Jekyll로 빌드 | 우리 워크플로(`.github/workflows/pages.yml`)가 빌드하고 `actions/deploy-pages`로 게시 |
    | deploy job | 필요 없음 | **필요**(`pages.yml`의 `deploy`) |
    | Jekyll 버전 | GitHub가 정한 3.x | `Gemfile`의 `jekyll ~> 4.4` |
    | `_plugins/` 코드 | 실행 안 됨(허용 목록 플러그인만) | 실행됨 |
    | 게시 전 검사 | 없음 | 빌드·내용 검사·링크 검사가 실패하면 게시 안 함 |

  - ②를 쓰는 이유: ①이면 `_plugins/`의 `validate_content.rb`(빌드 때 내용 검사), `responsive_variant.rb`(휴대폰용 작은 사진 고르기), `seo_undated.rb`가 돌지 않고 Jekyll 4.4도 쓸 수 없다. 검사를 통과한 결과만 게시되게 하는 것도 ②에서만 된다.
  - **deploy가 도는 때:** master에 커밋이 들어올 때만이다(PR 머지, 또는 Actions → pages → Run workflow에서 master를 골라 수동 실행). PR 화면에 보이는 `deploy skipping`은 feature 브랜치 push로 돈 `pages` 실행이 같은 커밋이라 PR에 함께 표시된 것이다. `if: github.ref == 'refs/heads/master'` 조건 때문에 master가 아니면 건너뛰며, 정상이다. 배포 확인은 PR 화면이 아니라 Actions 탭의 master 실행에서 한다.
  - ①로 되돌리려면 사용자 플러그인과 그 기능을 버리고 Jekyll 3.x에 맞춰야 하므로, 지금 구조에서는 ②를 유지한다.
- **CP4(첫 배포 확인):** 배포본 Lighthouse와 성능 수정 기록은 스펙 §8 "배포본 성능 진단·수정"에 있다(`69d6a02` 배포 후 `/gunpo/`·`/` 모두 합격).
- **실사이트 Lighthouse (2026-12-10, `61ae0a2` 배포 후):** `lh-median.mjs --prod` 합격. 3회 중앙값 성능 `/` 94, `/gunpo/` 94, `/pyeongtaek/` 91, `/hwaseong-byeongjeom/` 97, `/hwaseong-byeongjeom-studyroom/` 97, 접근성·SEO·권장사항 모두 100. 기록은 스펙 §8 "폰트 변경 기록".

## 4. 변경을 배포하는 순서

T12(첫 배포)는 끝났으므로 Pages 설정 전환(`build_type`)·HTTPS 강제·롤백 태그 push는 다시 하지 않는다. 변경은 `feature/officevalley`에서 커밋하고 PR로 master에 올린다.

### 사진 이력 정리 (2026-12-09 끝남)
- 공개하지 않기로 한 정보(화성병점 Wi-Fi 비밀번호, 군포 입구 안내문의 직원 휴대전화 번호, 평택 대회의실 벽의 Wi-Fi·화장실 안내문)가 보이던 사진 6장을 가렸다.
- 가리기 전 원본이 들어 있던 feature 커밋 4개(1aa2120·652b1d6·0949bb6·dce3334)는 사용자 승인(2026-12-09)을 받아 가린 사진만 들어간 커밋 하나로 다시 쓰고 `--force-with-lease`로 push했다. origin/master에는 원본이 들어간 적이 없다.
- 2026-12-11 직원 답변: 비밀번호는 바꾸지 않고 네이버 사진도 그대로 둔다. 이 사이트는 글·사진 어디에도 비밀번호를 보이지 않는다(가린 사진 유지). 예전 커밋은 해시를 아는 사람에게 GitHub에서 한동안 열릴 수 있으므로, 완전히 지우려면 GitHub 지원에 예전 커밋·캐시 삭제를 요청한다.
- 사진을 새로 넣을 때는 안내문·게시물·문 번호판에 비밀번호나 개인 연락처가 보이지 않는지 먼저 확인한다.

### 배포 순서
1. **톡톡 확인(톡톡 주소를 바꿨을 때):** 지점 페이지별 URL 4개(군포 `https://talk.naver.com/ct/wcst7v`, 평택 `https://talk.naver.com/ct/wcea5e`, 화성 병점점 `https://talk.naver.com/ct/wgm3vua`, 화성 병점점 독서실 `https://talk.naver.com/ct/w4og0o`)를 브라우저에서 하나씩 열어 각각 상담 화면이 뜨는지 본다(링크 검사는 외부 URL을 검사하지 않는다).
2. **feature 브랜치 확인:** `git fetch origin` → `git merge-base --is-ancestor origin/master HEAD`. 조상이 아니면(누가 master에 따로 커밋했으면) `git merge origin/master`로 먼저 합친다. 그다음 `rm -rf _site .jekyll-cache` → production 빌드 → `check-links.mjs --self-test` → `--site _site` 10회 모두 종료 코드 0 → feature 브랜치 push → `bash scripts/ci-status.sh`로 build 통과 확인.
3. **PR로 master에 반영 (2026-12-10부터 규칙):** master에 직접 push하지 않는다. `gh pr create --base master --head feature/officevalley`로 PR을 열면 AI 리뷰(`.github/workflows/ai-review.yml`)가 돈다. 리뷰 지적은 feature 브랜치에서 고쳐 같은 PR에 push하고, 머지는 사용자가 GitHub에서 한다(머지 방식은 **Create a merge commit**, 그래야 feature와 master 이력이 어긋나지 않는다). 머지 뒤 `gh run list --branch master --workflow pages.yml --limit 1`로 머지 커밋의 실행이 **`completed success`**인지 확인한다(`scripts/ci-status.sh`는 지금 체크아웃한 브랜치의 실행을 찾으므로 feature에서 돌리면 master deploy를 보지 않는다). 마지막으로 `git fetch origin && git merge --ff-only origin/master && git push origin feature/officevalley`로 feature를 master와 맞춘다. 2026-12-08~10에는 PR #1 뒤 커밋 14개를 직접 fast-forward push했고, 이를 사후 리뷰 PR #3(머지하지 않음, 지적 0건)으로 리뷰했다.
4. **배포본 확인(CP4와 같은 방법):** `curl -sI http://cakel.github.io/`(301 → `https://`), `node scripts/check-links.mjs --base https://cakel.github.io/`, Lighthouse `--prod` 판정(스펙 §3의 반복문 주소를 `https://cakel.github.io/`로 바꿔 `/`와 `/gunpo/`를 각 **정확히 3회** 측정해 JSON을 만든 뒤 `node scripts/lh-median.mjs --prod <폴더>/lh-*.json` — 3회가 아니면 점수와 상관없이 불합격으로 나온다), 6개 페이지(메인, 404, 지점 페이지 4개 `/gunpo/` `/pyeongtaek/` `/hwaseong-byeongjeom/` `/hwaseong-byeongjeom-reading-room/`)에서 톡톡 버튼 클릭(메인·404는 지점 선택 상자의 네 항목)과 전화 버튼(지점 페이지는 그 지점 번호, 메인·404는 지점 선택 세 항목 — 화성 두 페이지는 번호가 같아 하나), 지점 페이지 4개의 지도(아래 "페이지 안 네이버 지도"), 옛 주소 `/hwaseong-byeongjeom-studyroom/`이 독서실 페이지로 넘어가는지, 휴대폰에서 지도 위를 밀면 페이지가 스크롤되는지(실기기).
- **실행 위치:** PR 방식은 master를 체크아웃할 필요가 없어 worktree에서도 된다.
- **화성병점 두 페이지 (2026-12-11 정리):** 직원 답변대로 톡톡 계정(`wgm3vua` 회의실, `w4og0o` 스터디룸)을 따로 둔다. `/hwaseong-byeongjeom/`은 "화성 병점점"(회의실·스터디룸 2인실·3인실·사무실, 주소 1지점·2지점, 예약 버튼 두 개), 독서실은 `_branches/hwaseong-byeongjeom-reading-room.md`(`/hwaseong-byeongjeom-reading-room/`)로 옮겼고 옛 주소는 `redirects/hwaseong-byeongjeom-studyroom.html`이 넘겨 준다. 메인 전화 지점 선택은 같은 번호를 `order`가 앞선 지점 하나로 묶으므로 화성 병점점(`order: 3`)이 독서실(`order: 4`)보다 앞이어야 한다. 슬러그를 바꾸는 방법은 [가이드 8절 "지점 주소(슬러그) 바꾸기"](EDITING.md#지점-주소슬러그-바꾸기).
- **메인 첫 화면 배경 사진:** 2026-12-10에 임시 그림 `hero.svg`를 지우고 자유 이용 사진 `assets/images/common/hero.webp`(Wikimedia Commons "LOOM office seating", Loominade, CC0, https://commons.wikimedia.org/wiki/File:LOOM_office_seating.jpg)로 바꿨다. Unsplash 사이트는 자동 접근을 막아서 Commons에 올라온 CC0 사진을 썼다. 소유자가 실제 사진을 주면 검수(안내문 속 비밀번호·연락처, 얼굴, 상표) 후 바꾼다.
- **메인 "모든 지점 공통 혜택"·FAQ (2026-12-11 갱신):** 특징 4개는 직원 답변대로 "365일 24시간 출입", "회의실·사무실 시간 단위 대여", "관리비 0원", "편의시설(공용 OA존, 정수기 등)"이다. FAQ는 확인된 2개를 그대로 두고, 직원이 준 새 질문 10개는 답을 받은 뒤 넣는다([owner-check.md](owner-check.md) 2절). 아래는 2026-12-09 기록이다. 2026-12-09에 `_data/home.yml`의 "(임시)" 문구 7개를 지웠다. 그때는 지점 페이지 4개에 모두 있는 내용(Wi-Fi, 시간 단위 대여, 복합기, 주차)과 확인된 FAQ 2개(회의실 당일 취소·환불 불가, 사업자 등록 주소는 문의)만 남겼다. "24시간 이용"(화성병점 회의실 페이지에 이용 시간이 없음), "라운지·음료"(평택·화성병점 회의실에 없음), FAQ "계약 기간은 최소 얼마인가요?"(1개월 단위 미확인)·"방문 상담이 가능한가요?"는 뺐다. 소유자가 확인하면 다시 넣는다.
- **문제가 생기면:** 개별 변경은 `git revert`, 사이트 전체는 `bash scripts/rollback-todo.sh`(스펙 R5, 가이드 §15). 흐름은 [롤백 다이어그램](images/rollback.svg)에 있다.

### 페이지 안 네이버 지도 (2026-12-09 사용자 결정)
- 지점 페이지에 네이버 지도가 켜져 있다. `_data/site.yml`의 `naver_maps_client_id`에 실제 Client ID `d5y5el52b0`이 들어 있고, 이 ID는 네이버 클라우드 콘솔에 `https://cakel.github.io`와 `http://localhost:4000` 두 주소로만 등록돼 있다(도메인을 바꾸면 새 주소를 콘솔에 먼저 추가해야 지도가 뜬다). 지점 파일 4개(`gunpo`, `pyeongtaek`, `hwaseong-byeongjeom`, `hwaseong-byeongjeom-reading-room`) 모두에 `map_latlng`가 있다. 2026-12-11부터 손가락이 주 입력인 기기(`pointer: coarse`)에서는 지도 끌기·핀치 확대를 끄고 페이지 스크롤을 우선한다(스펙 §6). headless Chrome 터치 흉내로만 확인했으므로 실기기 확인이 남았다. 받는 방법·좌표 넣는 방법은 [가이드 2절 "페이지 안 지도"](EDITING.md#페이지-안-지도-naver_maps_client_id-map_latlng), 동작 규칙은 스펙 §6 "페이지 안 지도".
- 로컬에서 실제 지도를 보려면 production 빌드를 **정확히 `http://localhost:4000`**에서 연다. 다른 포트나 `127.0.0.1`에서는 인증 실패 문구("지도를 불러오지 못했습니다…")가 나오는 것이 정상이다.
- 지도에 관계된 것을 바꾼 뒤 확인할 것: 배포본 지점 페이지 4개(`/gunpo/`, `/pyeongtaek/`, `/hwaseong-byeongjeom/`, `/hwaseong-byeongjeom-reading-room/`)에서 각각 지도까지 스크롤해 지도·마커가 그 지점 건물에 보이는지, 인증 실패 문구가 나오지 않는지 확인하고, Lighthouse `--prod`로 `/gunpo/` 성능이 떨어지지 않았는지 본다(Lighthouse는 스크롤하지 않으므로 지도 스크립트가 측정에 들어가지 않는 것이 정상).

### 사용자 지정 도메인 (2026-12-10 시도 후 되돌림)
- 사용자가 `officevalley.mooo.com`(FreeDNS)을 Pages 사용자 지정 도메인으로 넣었다가, DNS가 아직 FreeDNS 기본 A 레코드를 가리켜 사이트가 FreeDNS 안내 페이지로 열렸다. Pages 설정에서 도메인을 지워(`cname: null`) `cakel.github.io`로 되돌렸다.
- **함정:** 사용자 지정 도메인을 넣으면 `cakel.github.io`가 그 도메인으로 301(영구 이동)하고, 브라우저가 이 301을 기억한다. 도메인을 지운 뒤에도 브라우저 캐시를 비워야 원래 주소로 열린다. 도메인을 바꾸면 HTTPS 강제가 꺼지고 인증서가 다시 발급될 때까지("certificate does not exist yet") 켤 수 없다.
- 다시 시도할 때 순서(사용자가 요청할 때만): ① FreeDNS에 CNAME `officevalley` → `cakel.github.io`를 저장하고 `nslookup officevalley.mooo.com ns1.afraid.org`로 CNAME이 나오는지 확인 → ② Pages 사용자 지정 도메인 설정 → ③ `_config.yml`의 `url` 변경(PR) → ④ 네이버 클라우드 콘솔에 새 주소 추가 → ⑤ 인증서가 나오면 Enforce HTTPS 켜기.

### 남은 minor 지적 (배포를 막지 않음)
- `og.png`(메인 공유 미리보기)에 지점 목록이 그림으로 들어 있어 지점을 추가·삭제하면 `scripts/build-og-image.py`로 다시 만들어야 한다(2026-12-10에 "(임시)" 배지를 뺌).
- master 브랜치 보호는 켜져 있지 않다. "PR로만"은 작업 규칙이고 GitHub가 직접 push를 막지는 않는다. 켜려면 비상 롤백 스크립트(`rollback-todo.sh`, master에 직접 push)를 예외로 둘 방법을 함께 정한다.

2026-12-10에 정리한 것: 규칙 10에 본문 폰트 파일 3개 추가(지우면 빌드 실패), 선택 목록(`transport`·`facilities`)에 빈 값·공백만 넣으면 규칙 4로 실패(전에는 빈 항목이 화면에 보였음), 롤백 예외 범위 문서화(가이드 15.2절, 스크립트는 그대로), 규칙 11·12의 `--incremental` 동작을 스펙 §5에 기록, `scripts/*.sh` 실행 권한(100755).

## 5. 지켜야 할 제약 (사용자 결정)

- **push:** 사용자가 승인한 범위에서만 한다. `feature/officevalley` push는 승인됨(2026-12-08). 롤백 태그 `todo-site-final`(8ef7c51)은 원격에 있다. master에는 직접 push하지 않고 PR로만 반영하며 머지는 사용자가 한다(2026-12-10 결정). force-push(§4 사진 이력 정리)는 그때마다 사용자 승인을 받는다.
- **master:** master에 커밋이 들어가면 곧 공개 배포다(Pages가 Actions 방식으로 master를 배포). PR을 merge commit으로 머지해서만 바꾸고, master 이력을 다시 쓰지 않는다. 공개하면 안 되는 내용이 든 커밋은 PR을 열기 전에 feature 브랜치에서 정리한다(§4).
- **공개하지 않는 정보:** 출입문·방·화장실 비밀번호, Wi-Fi 비밀번호, 직원 휴대전화 번호, 스터디룸 입금 계좌는 페이지에도 사진에도 넣지 않는다(2026-12-09 사용자 결정). 사진에 보이면 그 부분을 가린 뒤 커밋한다.
- **싣지 않는 내용 (2026-12-11 운영자 결정):** 시간 단위·월 요금(카드·본문·`description`·`alt` 모두)과 방 번호는 어디에도 쓰지 않는다(주소의 건물 층은 허용). 문의 안내는 "톡톡 또는 전화로 문의". 빌드 검사가 잡지 않으므로 `rg -n '[0-9]+원|[0-9]+호' _branches/ _data/`로 확인한다("관리비 0원"·"1호선"과 화성 병점 주차 요금 "10분당 500원"은 정상. 주차 요금은 owner-check 1절의 답이 올 때까지 둔다).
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
9. **git worktree에서는 master로 전환할 수 없다:** master가 다른 폴더에 체크아웃되어 있으면 `git switch master`가 `fatal: 'master' is already used by worktree at …`로 실패한다(종료 코드 128, 손상은 없음). 배포는 PR로 하므로 상관없지만, 롤백 스크립트는 `[master]`가 붙은 폴더나 새 clone에서 실행한다.
10. **git 사용자 정보가 없는 PC:** 커밋이 `Author identity unknown`으로 실패한다. 특히 `rollback-todo.sh`가 커밋 단계에서 실패하면 다시 실행해도 이어서 진행되지 않고 손으로 정리해야 한다(스펙 R5 ② "사전 조건·예외"). 작업 전에 `git config user.name`·`user.email`을 확인한다.
11. **스크린샷 검사와 지연 로딩:** 카드·갤러리 이미지는 `loading="lazy"`라서 페이지를 끝까지 스크롤하지 않고 검사하면 "깨진 이미지"로 잘못 나온다. 스크롤한 뒤 검사한다. 또 명령줄 headless Chrome(`--screenshot --window-size=375,…`)은 375px 레이아웃을 제대로 만들지 않으므로 puppeteer·Playwright로 viewport를 지정한다.
12. **favicon.ico 404:** 브라우저가 기본으로 `/favicon.ico`를 요청한다. 사이트는 `favicon.svg`를 `<link rel="icon">`으로 알리므로 이 404는 무시해도 된다.
13. **사용자 지정 도메인과 브라우저 캐시:** 위 §4 "사용자 지정 도메인". 도메인을 지운 뒤에도 브라우저가 예전 301을 기억해 다른 주소로 열린다. 이 PC의 headless Chrome도 같은 이유로 `ERR_NAME_NOT_RESOLVED`를 낼 수 있으니, Lighthouse가 실패하면 먼저 `curl -sI`로 리다이렉트를 본다.
14. **폰트 때문에 느려진 성능:** jsDelivr Pretendard dynamic-subset은 글자 묶음 파일 14개를 따로 받으며 그때마다 페이지를 다시 배치해 실사이트 성능을 78~85로 떨어뜨렸다. 지금은 셀프 호스팅 "OV Body"다. 사이트에 새 글자를 많이 넣었으면 `scripts/build-body-font.py`로 폰트를 다시 만든다(안 만들어도 깨지지 않고 그 글자만 기기 기본 글꼴로 보임).
15. **PageSpeed Insights API:** 키 없이 부르면 하루 한도가 금방 차서 429가 난다. 실사이트 측정은 로컬 Lighthouse로 하고, 사람이 직접 볼 때만 pagespeed.web.dev를 쓴다.

## 7. 작업 방식 (워크플로 스크립트)

T6~T11은 작업마다 아래 워크플로 스크립트를 Workflow 도구로 실행했다(ultracode 승인 상태). T12(첫 배포, 끝남)와 그 뒤 배포는 원격을 바꾸는 단계라 순서대로 직접 진행하고, 코드 수정이 생기면 이 스크립트로 검증한다.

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
