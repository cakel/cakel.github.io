# 핸드오프: 오피스 밸리 사이트 구현 (T6부터 이어서)

- 작성: 2026-12-07, 이전 PC에서 T0~T5 완료 후
- 브랜치: `feature/officevalley` (이 PR의 브랜치). **master는 T12 전까지 건드리지 않는다.**
- 근거 문서: [의도](intent/officevalley.md) · [스펙 v12](spec/officevalley-site.md) · [계획 v12](spec/officevalley-plan.md)

## 1. 새 PC의 Claude Code에 붙여 넣을 프롬프트

```text
docs/HANDOFF.md를 끝까지 읽고 그대로 이어서 진행해 주세요.
오피스 밸리 사이트 구현을 계획(docs/spec/officevalley-plan.md)의 T6부터 T11까지 무인으로 완주합니다.
- 먼저 HANDOFF.md §2의 환경 준비와 §3의 상태 확인을 하고, 결과가 문서와 다르면 멈추고 알려 주세요.
- 작업마다 HANDOFF.md §4의 워크플로(구현 → 독립 검증 → 적대적 리뷰 → 수정, 최대 3라운드)로 진행하고,
  통과하면 직접 다시 빌드·링크 검사(10회)를 한 뒤 작업당 커밋 하나를 feature/officevalley에 만듭니다.
- ultracode 및 서브에이전트(검증 포함) 사용을 승인합니다. 리뷰는 Claude 서브에이전트만 씁니다(Codex·agy 사용 안 함).
- push·PR 갱신은 제가 따로 말할 때만, master는 T12 전까지 금지, T12(배포)는 진행하지 않습니다.
```

## 2. 환경 준비 (새 PC에서 한 번)

```powershell
# 저장소와 브랜치
git clone https://github.com/cakel/cakel.github.io.git
cd cakel.github.io
git switch feature/officevalley
git tag todo-site-final 8ef7c51      # 롤백 기준점(원격에 아직 없음 — T12 ②에서 push). 8ef7c51 = 기존 To-Do 사이트 마지막 커밋

# Ruby 3.3 + DevKit (계획 T0, 스펙 §3)
winget install --id RubyInstallerTeam.RubyWithDevKit.3.3 --exact --silent --accept-package-agreements --accept-source-agreements
$env:Path = [Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [Environment]::GetEnvironmentVariable("Path","User")
ridk install 3
bundle install
npm ci
```
- Node 24, npm 11, `uv`(Python 보조 스크립트용), `gh`(로그인됨)가 필요하다.
- Ruby는 기본 위치 `C:\Ruby33-x64\bin`을 가정한다. Git Bash에서는 `export PATH="/c/Ruby33-x64/bin:$PATH"`가 필요할 수 있다.

## 3. 현재 상태 확인

```bash
git log --oneline -7          # c7906db T5 … 723580f T1, c40f32a docs 가 보여야 함 (이 핸드오프 커밋이 맨 위)
JEKYLL_ENV=production bundle exec jekyll build
node scripts/check-links.mjs --self-test && node scripts/check-links.mjs --site _site   # 둘 다 종료 코드 0
```
- 빌드 경고 1건(톡톡 아이콘 파일 없음)은 정상이다(R2: 아이콘은 나중에 받음).

### 완료된 작업
| 작업 | 커밋 | 요약 |
|---|---|---|
| T0 | — | Ruby 3.3.13, bundler 2.5.22, DevKit (PC마다 다시 설치) |
| T1 | 723580f | Jekyll 4.4.1 뼈대, `check-links.mjs`(linkinator 8.1.0 라이브러리), To-Do 사이트 제거 |
| T2 | d2ee9dd | 디자인 토큰, Pretendard v1.3.9, Gmarket Sans 서브셋(**"OV Heading"**으로 개명 — OFL 예약 이름), 링크 검사 결정성 수정 |
| T3 | b56db66 | 지점 3곳, `_plugins/validate_content.rb` 규칙 0~10, 헤더·푸터·모바일 메뉴, 임시 이미지 |
| T4 | 9bf389f | 메인 페이지, `talktalk-url/button` include |
| T5 | c7906db | 지점 상세 페이지, 검증 규칙 12 |

### 남은 작업
- **T6~T11:** 계획 §5 그대로. 의존 순서는 T6 → T7 → T8 → T9이고, T11 → T10 순서다(T10은 T11 이후).
- **T6이 끝나면 CP2:** 375px·1280px × 4개 페이지 스크린샷을 찍어 저장하고 보고한다. 무인 진행 중이면 멈추지 말고 다음 작업으로 넘어간다.
- **T11:**
  - 선택 항목인 "CI 실증"(feature 브랜치 push)은 사용자 승인이 없으면 건너뛴다.
  - 롤백 리허설(`SKIP_PAGES=1`, 5개 시나리오)은 한다.
- **T12(배포):** 진행하지 않는다. 진입 조건은 실제 톡톡 URL 확보와 사용자 승인이다.

## 4. 작업 방식 (워크플로)

이전 PC에서는 작업마다 아래 워크플로 스크립트를 Workflow 도구로 실행했다(ultracode 승인 상태).

- `docs/handoff/workflows/officevalley-task.js`
  - 진행 순서: 구현 → 독립 검증(계획 Verify를 전부 다시 실행하고, 링크 검사를 20회 반복) → 적대적 리뷰 → 수정. 최대 3라운드.
  - args 예: `{ "task": "T6", "repo": "<저장소 절대경로>", "scratch": "<세션 scratchpad 절대경로>" }`
- `docs/handoff/workflows/officevalley-fix.js`
  - 특정 지적을 고친 뒤 검증과 리뷰를 병렬로 돌린다.
  - args: 위 키 + `issues`(배열), 선택 `verifyExtra`.

**스크립트 사용법**
- 스크립트를 저장소에서 읽어 `script`로 넘기거나, 세션 폴더에 복사해 `scriptPath`로 실행한다.
- 안의 Ruby 경로(`C:\Ruby33-x64`)가 새 PC와 다르면 고친다.

**워크플로가 끝난 뒤 오케스트레이터가 할 일**
1. 결과의 `last.verifier` / `last.reviewer`가 둘 다 pass이고 blocker·major가 없는지 확인한다. 남으면 `officevalley-fix.js`로 다시 돌린다.
2. 커밋 전 확인:
   - `rm -rf _site .jekyll-cache` → production 빌드 → 링크 검사 10회 모두 통과.
   - 남은 `jekyll serve`·`http.server`·Chrome 프로세스가 없는지 확인한다(아래 함정 참조).
3. 구현 에이전트가 계획·스펙을 고쳤다면 diff를 읽고 타당한지 판단한다. 실측한 사실이나 작업에 필요한 결정은 유지한다.
4. 작업당 커밋 하나. 메시지는 한국어로, 예: `T6: OG 이미지·이미지 마감`. 끝에 `Co-Authored-By` 줄을 붙인다.

## 5. 지켜야 할 제약 (사용자 결정)

- **push:** 모든 push는 사용자가 승인해야 한다.
- **master:** T12까지 건드리지 않는다. 이 PR도 **T12 전에는 merge 금지**다. Pages가 지금 legacy 방식으로 master를 빌드하고 있어서, merge하면 기존 사이트가 깨진다.
- **첫 배포:** 실제 톡톡 URL을 받은 뒤에만 한다.
- **디자인:** 미리캔버스 템플릿은 분위기만 참고하고 복제하지 않는다.
- **리뷰어:** Claude 서브에이전트만 쓴다(Codex·agy 중단).
- **리뷰 수렴 기준:** 설계·보안·순서·내부 모순만 blocker·major로 센다. 실행하면 드러나는 도구 동작 세부 사항은 "구현 시 확인" 항목으로 분리한다.
- **개인정보:** 사용자의 이메일 등 개인 정보를 외부 요청에 넣지 않는다.

## 6. 이전 PC에서 겪은 함정 (다시 겪지 않도록)

1. **링크 검사 결정성**
   - linkinator에 시작 경로 2개를 한 번에 주면 크롤링 순서에 따라 CSS 검사가 빠진다(약 10%).
   - 무작위 포트가 fetch 금지 포트에 걸리는 경우도 있다.
   - 둘 다 `check-links.mjs`에 수정돼 있다(`checkEach`, `safePort`). **한 번 통과로 믿지 말고 반복 실행으로 확인한다.**
2. **Windows Node 24에서 `process.exit()`가 비정상 종료**(종료 코드 127)했다. `process.exitCode`를 쓴다.
3. **Git Bash 경로 변환**
   - `rev:path` 형식(`origin/master:.nojekyll`)이나 `/docs` 같은 인자는 다른 경로로 바뀐다.
   - `git ls-tree`를 쓰거나 `MSYS_NO_PATHCONV=1`을 둔다.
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
