# Plan & Tasks: 오피스 밸리 지점 소개 사이트

- 상태: **v13 — v12(적대적 검토 10회 완료) + 2026-12-08 사용자 결정(지점별 톡톡 계정) 반영, 구현 기준판**
- 변경 이력: v13(2026-12-08) — 지점별 톡톡 작업 추가(아래 "지점별 톡톡"), T12 ①을 "지점별 URL 3개를 각각 열어 상담 화면 확인"으로, §1 접근 방식 5·위험 표에 URL 입력·규칙 8 통과 기록
- v13 보충(2026-12-09~10): 페이지 안 네이버 지도 작업(NAVER-MAP), 화성병점을 회의실·스터디룸 두 페이지로(톡톡 URL 4개), T12 완료 표시, 2026-12-10부터 master 반영은 PR로만(HANDOFF §4)
- 작성일: 2026-12-06
- 근거: [스펙](officevalley-site.md) · [의도](../intent/officevalley.md)

---

## 1. 접근 방식

1. **환경부터 증명:** Ruby와 `bundle install`이 실제로 성공해야 다음 단계로 간다.
2. **검사기부터 증명:** 링크 검사(`scripts/check-links.mjs`)와 콘텐츠 검증 플러그인은 "깨진 입력을 실제로 실패시키는지"(음성 테스트)를 먼저 확인한 뒤에야 녹색 결과를 믿는다.
3. **매 작업 끝 = 녹색:** 각 작업이 끝날 때마다 production 빌드와 링크 검사가 통과해야 한다. 그래서 검사·참조 대상이 되는 파일(`404.html`, 레이아웃, `home.yml`, 임시 이미지)은 그것을 쓰는 작업보다 먼저 최소 형태로 만든다.
4. **브랜치 작업, master 동결:** 모든 작업은 `feature/officevalley`에서 한다. T12 전까지 `master`는 건드리지 않는다. (T12는 2026-12-08 끝남. 2026-12-10부터 master에는 직접 push하지 않고 `feature/officevalley` → `master` PR로만 반영한다 — HANDOFF §4)
5. **배포는 한 번:** T12는 **톡톡 URL 확보 + 사용자 승인** 후에만 한다(톡톡 URL은 2026-12-08 지점별로 받아 입력함 — 아래 "지점별 톡톡"). 그전에 같은 브랜치를 push해 CI build job을 먼저 통과시킨다.

## 2. 의존 관계

```
T0 Ruby 환경
 └─ T1 뼈대 (브랜치·태그, 기존 파일 삭제, Gemfile+lock, _config, default 레이아웃, index·404 최소본, check-links + 음성 테스트)
     └─ T2 디자인 토큰·폰트·head (+ CSS url 음성 테스트)
         └─ T3 지점 컬렉션 + 콘텐츠 검증 + 최소 home·branch 레이아웃·home.yml + 임시 이미지 + 헤더·푸터·메뉴
             └─ T4 메인 페이지 (+ 상담 버튼 include)
                 └─ T5 지점 상세 페이지 (+ 이스케이프 테스트)
                     └─ T6 OG 이미지·이미지 마감  → CP2
                         └─ T7 플로팅 버튼 + 분석 구조 + 상담 버튼 검증
                             └─ T8 SEO·404 마감·도메인 독립성·메타 중복 검사
                                 └─ T9 반응형·접근성·성능 점검 및 수정  → CP3
 T10 수정 가이드 (T11 이후 — CI·롤백 절차가 확정된 뒤)
 T11 CI/CD 워크플로 (T3 이후 작성 가능)
 T12 배포 (전부 완료 + 톡톡 URL + 승인)  → CP4
```

## 3. 위험과 대응

| 위험 | 대응 |
|---|---|
| Windows에서 Ruby·네이티브 gem 설치 실패 | DevKit 포함 버전 + `ridk install 3`. 실패하면 멈추고 보고(임의로 구성을 바꾸지 않음) |
| 설치 직후 에이전트 셸이 `ruby`를 못 찾음 | 스펙 §3대로 현재 셸에서 PATH를 레지스트리에서 다시 읽음 |
| Windows에서 만든 `Gemfile.lock`이 Linux CI에서 실패 | T1에서 `bundle lock --add-platform x86_64-linux x86_64-linux-gnu`, lock의 `sass-embedded`·`google-protobuf` Linux 변형 확인. 최종 확인은 T12 ②의 브랜치 CI |
| 검사기가 아무것도 검사하지 않거나 정상 사이트를 실패시킴 (cycle 3·4에서 linkinator 실측으로 확인된 두 문제) | `check-links.mjs`의 도달성 조건 + `serverRoot`(라이브러리 옵션). T1·T2·T11 음성 테스트 |
| 소유자 편집 실수(YAML 오류, 필드 누락, 타입, 슬러그·경로·대소문자, front matter 누락, 메타 중복)가 배포됨 | `strict_front_matter` + 콘텐츠 검증 플러그인 → 빌드 실패 → 배포 안 됨 |
| Jekyll이 빠진 `title`을 파일명으로 채워 검증을 통과 | 검증 규칙 2: 원본 front matter를 다시 읽어 검사, T3 음성 테스트 |
| 데이터 값으로 HTML·JS 주입 | 검증 규칙 6·8(URL·ID 형식) + 모든 데이터 출력 `escape`/`jsonify` + T5 이스케이프 테스트 |
| T12 전에 `master`에 push되어 legacy 빌더가 공개 | `master` 동결 규칙. T1 시작 시 사용자에게 한 번 알림 |
| 연속 push 시 배포 순서 역전, 브랜치 push가 master 배포 취소 | 워크플로 단위 `concurrency: pages-${{ github.ref }}`, `cancel-in-progress: false` |
| 첫 배포가 기존 사이트를 교체 | T12에서만, 승인 후. 브랜치 CI 통과 → 설정 전환 → master push |
| 배포 후 문제 | 개별 변경은 `git revert`. 전환 자체는 스펙 R5 ②(To-Do 복원 + `.nojekyll` push → legacy 전환 → 빌드 요청 → 상태 확인) |
| 한글 웹폰트로 모바일 성능 < 90 | 스펙 R4 분기 |
| 임시 정보·테스트 데이터가 공개됨 | "(임시)" 표기. 테스트 데이터는 즉시 원복, T12 진입 체크리스트에 포함 |
| 실제 톡톡 URL이 검증 규칙과 맞지 않음 | 스펙 R2: URL을 받으면 먼저 검증, 맞지 않으면 규칙을 고침 (2026-12-08: 세 지점 URL 모두 규칙 8 통과) |

## 4. 검증 체크포인트

- **CP1 (T1 후):** production 빌드 성공, `check-links.mjs` 음성 테스트(깨진 링크·고립 페이지) 실패 확인 + 정상 상태 통과, `_site/docs`·`_site/Gemfile` 없음
- **CP2 (T6 후):** 4개 페이지가 로컬에서 이미지까지 정상 → **화면 스크린샷 공유**
- **CP3 (T9 후):** 배포 전 확인 가능한 성공 기준(2의 빌드 부분, 3, 5, 6, 7, 8, 9) 통과 + 로컬 Lighthouse 기록
- **CP4 (T12 후):** 실사이트에서 성공 기준 1, 2(실사이트 부분: 버튼 존재·href·새 탭), 4, 5(양성 부분: 깨짐 0·도달성) 확인. 빌드 변형·음성 테스트 부분은 CP3에서 완료

**매 작업 공통 완료 조건:** production 빌드 성공 + `node scripts/check-links.mjs --site _site` 통과 + 커밋.

---

## 5. 작업 목록

- [ ] **T0: Ruby 환경 준비**
  - Acceptance: `ruby -v` 3.3.x, `ridk install 3` 완료, `bundle -v` 동작(Ruby 3.3 포함 bundler). 스펙 §3의 winget 옵션·PATH 재로딩 사용
  - Verify: 버전 출력
  - Files: 없음 (시스템 설치)

- [ ] **T1: 뼈대**
  - Acceptance:
    - `git tag todo-site-final 8ef7c51`, `feature/officevalley` 브랜치 생성. 사용자에게 "T12 전까지 master 동결" 알림
    - `git ls-files`로 확인한 To-Do 사이트 파일 삭제
    - `Gemfile`: `jekyll ~> 4.4`, `group :jekyll_plugins`(jekyll-seo-tag, jekyll-sitemap), `webrick`, `platforms :windows`에 `tzinfo`·`tzinfo-data`
    - `bundle install` → `bundle lock --add-platform x86_64-linux x86_64-linux-gnu`. lock에 Linux 변형 존재 확인
    - `_config.yml`(스펙 §5 발췌), `_config.dev.yml`, `.gitignore`, `.gitattributes`, 최소 `_layouts/default.html`(`<html lang="{{ site.lang | escape }}">`, `/assets/css/main.css` 링크), 빈 `assets/css/main.css`, 최소 `index.html`(`layout: default`, title 없음, `/404.html`로 가는 링크 없음), 최소 `404.html`(`title`, `description`, `permalink: /404.html`, `sitemap: false`, `noindex: true`, 홈 링크)
    - `package.json`(devDependencies: `linkinator` 8.1.0 정확한 버전) + `npm install`로 만든 `package-lock.json`, `scripts/check-links.mjs`(스펙 §3 계약: 라이브러리 호출, URL 정규화, `--self-test`)
  - Verify:
    - production 빌드 성공, `_site/docs`·`_site/Gemfile`·`_site/package.json` 없음
    - `node scripts/check-links.mjs --self-test` 통과(Windows `.\`·Linux `./` 표기 정규화 예시, 스펙 §5 `unlinked_html` 테스트 벡터)
    - T1 시점에는 CSS 전용 자원이 없으므로 통과 조건 3은 T2부터 적용(스크립트 옵션 `--no-css-proof`는 T1에서만 사용, T2에서 제거)
    - **음성 테스트** (각각 종료 코드 1 확인 후 원복): ① `index.html`에 `/missing/` 링크와 없는 이미지 ② `_site`에 아무 데서도 링크되지 않은 `orphan.html`이 생기도록 임시 페이지 추가(도달성 실패)
    - **양성 테스트:** 링크되지 않은 `google123.html`·`admin/index.html`(front matter 없음)을 임시 추가 → 링크 검사 통과(예외 적용) → 원복
    - 정상 상태 통과(깨짐 0, `index.html`·`404.html` 도달, `main.css` 검사됨) → **CP1**
  - Files: `Gemfile`, `Gemfile.lock`, `_config.yml`, `_config.dev.yml`, `.gitignore`, `.gitattributes`, `_layouts/default.html`, `index.html`, `404.html`, `assets/css/main.css`, `scripts/check-links.mjs`, `package.json`, `package-lock.json` (뼈대라 5개 초과 허용)

- [ ] **T2: 디자인 토큰·폰트·head**
  - Acceptance: R4 라이선스 확인 후 분기(①②③) 결정을 스펙 R4에 기록. 허용 시 woff2 변환(`uv run --with fonttools --with brotli`)·`@font-face`(`font-family: "OV Heading"`, `font-display: swap` — 원래 `"GmarketSans"`였으나 OFL 예약 폰트 이름 "Gmarket Sans Font" 때문에 변경, 스펙 R4 결정이 우선)·(분기 ②일 때만) `<link rel="preload" as="font" type="font/woff2" crossorigin>`. 불허 시 `--font-heading`을 본문 폰트로. Pretendard dynamic-subset CDN. viewport `viewport-fit=cover`. 디자인 토큰. 사용하지 않는 폰트는 preload하지 않음. CSS에서만 참조하는 자원 1개 이상(셀프 호스팅 폰트, 또는 R4 ①이면 히어로 장식 패턴 SVG) — 링크 검사 통과 조건 3의 근거. `check-links.mjs`의 `--no-css-proof` 제거. `head.html`에 `document.documentElement.classList.add('js')` 인라인 한 줄. Pretendard CDN URL은 정확한 릴리스 태그로 고정해 스펙 §2에 기록 (본문 폰트는 2026-12-10 셀프 호스팅 "OV Body"로 바뀜 — 스펙 §2, §8 "폰트 변경 기록")
  - Verify: DevTools Computed에서 제목·본문 폰트 확인. **CSS 음성 테스트:** ① `main.css`에 `url(/assets/missing.woff2)` 임시 추가 → `check-links.mjs` 종료 코드 1 → 원복 ② 스크립트의 `checkCss`를 임시로 끔 → 통과 조건 3으로 종료 코드 1 → 원복 → 통과
  - Files: `_includes/head.html`, `assets/css/main.css`, `assets/fonts/*`(R4 ② 결과: `OVHeading-Bold.woff2`, `OFL-GmarketSans.txt`), `assets/images/common/pattern-grid.svg`(CSS에서만 참조하는 장식 패턴), `_layouts/default.html`, `scripts/check-links.mjs`

- [ ] **T3: 지점 컬렉션 + 콘텐츠 검증 + 최소 레이아웃·home.yml + 임시 이미지 + 헤더·푸터·메뉴**
  - Acceptance:
    - `_branches/` 3개(정상 길이 임시 문구, 필수 목록 필드 포함), 각 지점 임시 이미지 `thumb.svg`·`hero.svg`·갤러리 4장, 메인 `hero.svg`, 임시 `og.png`(T6에서 마감), `favicon.svg`
    - 최소 `_layouts/branch.html`(`layout: default` + 지점명·`{{ content }}`), 최소 `_layouts/home.html`(`layout: default` + `{{ content }}`), `index.html`을 `layout: home`으로 변경
    - 최소 `_data/home.yml`, `_data/site.yml`(스펙 스키마의 필수 항목)
    - `_plugins/validate_content.rb`가 스펙 §5 검증 규칙 0~10 구현(규칙 11은 T8)
    - 헤더 메뉴·푸터 지점 링크가 `sort: "order"`로 자동 생성(→ 지점 페이지가 도달 가능해짐), 푸터 빈 항목 생략, 모바일 메뉴(스펙 §6 접근성 규칙)
  - Verify:
    - 규칙별 임시 위반 → 빌드 실패 + 한국어 메시지 → 원복: 대문자 파일명, `index.md`, 하위 폴더, front matter 없는 `.md`, **`title` 키 삭제**(Jekyll 자동 채움에도 실패해야 함), `short` 누락, `order: "1"`, `order` 중복, `plans: "abc"`, `gallery: []`, 없는 이미지 경로, 대소문자만 다른 이미지 경로, `image: ""`, 빈 `alt`, `map_url: "javascript:alert(1)"`, `talktalk_url: "https://example.com"`, `ga4_id: "x'"`, `analytics: []`, `business: "없음"`, `home.yml`의 `hero: []`, `hero.title` 누락, **`_branches/` 폴더 삭제**(git은 빈 폴더를 추적하지 않으므로 CI와 같은 상태), 지점에 `published: false`·`permalink: /x/`·`layout: default`, 지점 `image:`(값만 지움), `talktalk_icon_size: [56, "auto"]`(아이콘 없어도 실패), 지점에 모르는 키 `hour:`·`plans[].prise`, `home.yml`·`site.yml`에 모르는 최상위 키, 지점 이미지 경로 `/img/x.jpg`(`/assets/images/` 밖)·`.gif`, production에서 `url: https://cakel.github.io/`·`url: http://cakel.github.io`·`url: https://cakel.github.io/x`, **UTF-8 BOM이 붙은 지점 파일**(BOM 전용 메시지로 실패), 아이콘 파일은 있는데 `talktalk_icon_size` 키 없음, `phone: "---"`, `phone: 0311234567`(따옴표 없음 → 8진수 정수, "따옴표로 감싸세요"), 지점 `title: 2024`(정수), 지점 `image: /assets/images/x.svg`(공유 이미지는 jpg/png만), `naver_wcs_id: "a-b"`, `map_url`에 한글·`userinfo`(`https://x@map.naver.com/p`), `_config.yml` `description: ""`·`baseurl: "/x"`, `og.png` 삭제, 600KB 이미지 추가, front matter 없는 `event.html` 추가, `site.yml`의 `require_talktalk: true` + production + URL 빈 값. 각 실패 메시지에 해당 규칙 번호가 있는지 확인
    - **통과해야 하는 값:** `talktalk_url: "  "`, `talktalk_url: "https://talk.naver.com/ct/w4abcd?frm=mnmb#nafullscreen"`, `naver_wcs_id: "s_1a2b3c4d"`, `_branches/.DS_Store`·`gunpo.md~`·`desktop.ini` 존재, 루트에 front matter 없는 `google123.html`(빌드 통과·`sitemap.xml`에 없음), front matter 있는 `admin-x.html`(`sitemap.xml`에 **포함** — defaults `admin/`이 접두어로 오매칭되지 않음), `talktalk_icon: ""`(아이콘 없음, 경고만), 지점 본문에 `<https://x.com>`·`<http://x.com>` 자동 링크와 코드 스팬 `` `<div>` ``, CRLF 줄바꿈 지점 파일, `require_talktalk: true` + URL 있음 + 아이콘 없음(경고만)
    - `bundle exec jekyll serve --config _config.yml,_config.dev.yml`이 규칙 0에 걸리지 않고 기동(개발 모드 url 덮어쓰기 대응), `home.yml`의 `faq:`(값만 지움)·`faq` 키 삭제는 통과
    - YAML 문법 오류(따옴표 없는 콜론 등) → `strict_front_matter`가 빌드 중단(영문 메시지) 확인 → 원복
    - 메뉴 키보드 시나리오(열기·첫 항목 포커스·Escape·선택 후 닫힘)
    - 정상 상태 production 빌드 + 링크 검사 통과(지점 3개 페이지 도달 포함)
  - Files: `_branches/*.md`(3), `_plugins/validate_content.rb`, `_data/home.yml`, `_data/site.yml`, `_layouts/default.html`(헤더·푸터 include), `_layouts/branch.html`, `_layouts/home.html`, `index.html`, `_includes/header.html`, `_includes/footer.html`, `assets/js/main.js`, `assets/images/**`

- [ ] **T4: 메인 페이지**
  - Acceptance: 히어로(오버레이, 자동 부제, `hero.cta_label`), 공통 장점(`icon.html`), 지점 카드(전체 지점, 링크 문구 "{지점명} 안내 보기", 4:3 고정 비율), FAQ(없으면 숨김), 하단 CTA(`bottom_cta.cta_label`, 전화 링크, 빈 경우 섹션 숨김). 상담 버튼은 `talktalk-button.html` — 이 작업에서 `talktalk-url.html`·`talktalk-button.html`을 **스펙 §7 그대로**(capture 방식) 만든다. 모든 데이터 출력 `escape`
  - Verify: `home.yml` 문구 변경 반영, `gunpo.md`의 `thumbnail` 변경이 메인 군포 카드에 반영. `home.yml` 규칙(`features` 7개, `bottom_cta.cta_label` 누락) 임시 위반 → 빌드 실패 → 원복. `phone: "031 123 4567"` → `href="tel:0311234567"` 확인 후 원복
  - Files: `_data/home.yml`, `_layouts/home.html`, `_includes/branch-card.html`, `_includes/faq.html`, `_includes/icon.html`, `_includes/talktalk-url.html`, `_includes/talktalk-button.html`

- [ ] **T5: 지점 상세 페이지**
  - Acceptance: 지점 히어로(배경 사진 `.hero__bg`, 상담 버튼), 기본 정보 + 지도 버튼(`map_url` 있을 때만), 갤러리(4:3, lazy), 요금표, 시설, 본문(`.prose`), 다른 지점(현재 지점 제외 전체, 없으면 섹션 숨김), `aria-current`. 선택 필드가 비거나 공백만 있으면 해당 섹션 숨김. 모든 데이터 출력 `escape`. 검증 규칙 12(`:post_render` 렌더링된 본문 링크 스킴 + 엔티티 처리 함수 자체 검사) 구현
  - Verify:
    - `gunpo.md` 요금 변경이 `/gunpo/`에만 반영, `thumbnail` 변경이 다른 지점 페이지의 군포 카드에 반영
    - `map_url`·`hours`·`transport`·`facilities` 삭제, `hours: "  "` → 해당 요소 사라지고 빌드 통과
    - **이스케이프 테스트**(스펙 §8): 임시 지점에 `title: '테스트<img src=x onerror=alert(1)>점'`, `description: '따옴표" onmouseover="x 테스트'` → `_site`에 `<img src=x` 0건, `&lt;img` 있음, 속성이 깨지지 않음 → 임시 지점 삭제
    - **본문 규칙**(검증 규칙 9·12, 스펙 §8 표의 사례 전부): 원시 HTML, IAL, 엔티티, `javascript:` 링크 → 각각 빌드 실패 → 원복. 본문의 `{{ site.title }}`이 글자 그대로 출력됨(Liquid 꺼짐)
    - 지점을 1개만 남긴 빌드에서 "다른 지점 보기" 섹션 없음 → 원복
  - Files: `_layouts/branch.html`, `_includes/gallery.html`, `_includes/price-table.html`, `assets/css/main.css`, `_plugins/validate_content.rb`(규칙 12)

- [ ] **T6: OG 이미지·이미지 마감**
  - Acceptance: 공통 `og.png`(1200×630, "(임시)" 표기) 확정. 모든 임시 이미지에 "(임시)" 표기
  - Verify: production 빌드 + 링크 검사, 4:3 카드·히어로 배경으로 잘린 상태에서도 "(임시)" 표기가 보임 → **CP2 스크린샷 공유**(375px, 1280px × 4개 페이지)
  - Files: `assets/images/common/og.png` (생성 스크립트는 scratchpad에서 `uv run --with pillow`)

- [ ] **T7: 플로팅 버튼 + 분석 구조 + 상담 버튼 검증**
  - Acceptance: `talktalk-float.html`, `analytics.html`, `main.js` 클릭 이벤트. 스펙 §6·§7대로
  - Verify — 설정 변형별 빌드 후 `_site`의 **5개 HTML(4개 페이지 + 404)** 을 grep:

    | # | 설정 | 기대 결과 |
    |---|---|---|
    | ① | URL `""` (production) | `data-track` 0개(전 페이지), 전화 없음 → 하단 CTA 섹션 없음 |
    | ② | URL `"  "` | ①과 같음 (검증 통과) |
    | ③ | `talktalk_url` 키 삭제 | ①과 같음 |
    | ④ | 임시 URL `https://talk.naver.com/ct/test?frm=x`, 아이콘 없음 | 페이지별 `data-track` 수 = 메인 3(float·hero·cta), 지점 2(float·branch-hero), 404 1(float). 모든 `href`가 `https://talk.naver.com/ct/test?frm=x`로 동일, `target="_blank"`, aria-label에 "(새 창)", 임시 버튼 |
    | ⑤ | ④ + 아이콘(임시 PNG) + `talktalk_icon_size: [56, 56]` | ④ + `<img class="talktalk-float__icon" … width="56" height="56">` |
    | ⑥ | ⑤ + 아이콘 경로 앞 `/` 생략 | ⑤와 같음 |
    | ⑦ | URL 없음 + `_config.dev.yml` (dev 빌드) | `href="#talktalk-preview"`, `target` 없음, aria-label에 "(새 창)" 없음, 하단 CTA 섹션 표시됨 |
    | ⑧ | ⑦ 설정 + `JEKYLL_ENV=production` | ①과 같음 (preview 무시) |
    | ⑨ | ④ + `ga4_id: G-TEST123`, production | gtag 스니펫 있음, wcs 없음 |
    | ⑩ | `naver_wcs_id: s_1a2b3c4d`만, production | wcs 스니펫(`wcs_add["wa"]`, `wcs_do()`) 있음, gtag 없음 |
    | ⑪ | 두 ID 모두, dev 빌드 | 분석 스크립트 0건 |
    | ⑫ | 두 ID `" "`, production | 분석 스크립트 0건 (검증 통과) |
    | ⑬ | ⑤ + 아이콘 파일 삭제 | 빌드 통과 + 한국어 경고, 임시 버튼 표시 |
    | ⑭ | ⑬ + `require_talktalk: true`, production | 빌드 통과 + 아이콘 경고(아이콘은 강제하지 않음) |
    | ⑮ | ⑤ + `require_talktalk: true`, production, URL `""` | 빌드 실패(URL 누락) |
    | ⑯ | ⑤ + `talktalk_icon_size: [80, 80]` | 푸터 `--tt-size: 80px`, 페이지 끝에서 버튼이 푸터 마지막 줄을 가리지 않음 |

    - 브라우저: ⑨ 빌드를 정적 서버로 열고 상담 버튼 클릭 시 `dataLayer`에 `talktalk_click`(location 포함) 기록 확인
    - 변형 실험 후 `site.yml` 원복(URL `""`, ID `""`, 임시 아이콘 삭제)
    - ※ **2026-12-08 이후(지점별 톡톡, 아래 "지점별 톡톡")** 이 표의 "URL"은 `site.yml`의 공통 예비 주소다. 같은 결과를 보려면 지점 `talktalk_url`도 함께 비운다. ④처럼 모든 지점이 같은 공통 URL을 쓰면 페이지별 `data-track` 수는 메인 9(상자 3개 × 지점 3), 지점 2, 404 3이고 모든 `href`가 같다. ⑮의 실패 메시지는 지점마다 `[규칙 8] _branches/<슬러그>.md: …톡톡 상담 주소(talktalk_url)가 없습니다`로 바뀌었다. ⑨의 클릭은 상자 항목(여는 클릭은 집계 안 함).
  - Files: `_includes/talktalk-float.html`, `_includes/talktalk-icon.html`, `_includes/analytics.html`, `_layouts/default.html`, `assets/js/main.js`, `assets/css/main.css`

- [ ] **T8: SEO·404 마감·도메인 독립성·메타 중복 검사**
  - Acceptance: `{% seo %}`, `head.html`의 `noindex` 메타, favicon 링크. 검증 규칙 11(`:post_render` 메타 중복). `index.html`에 `title` 없음 확인. 메인 `<title>`이 성공 기준 9와 다르면 스펙 §5의 대안(`{% seo title=false %}` + 직접 출력) 적용
  - Verify: `_site`에서 성공 기준 9의 title 3종 형식, og:image·canonical이 `https://cakel.github.io/`로 시작, og:image 파일 실재, `sitemap.xml`(메인과 지점 페이지 전부, 404 없음. T8 때는 4개, 화성병점점을 두 페이지로 나눈 지금은 5개), 404 `noindex`, `<html lang="ko-KR">`. 두 지점의 `description`을 같게 바꾼 빌드 → 실패 + 한국어 메시지 → 원복. 스펙 §8 도메인 독립성 grep 2종 0건
  - Files: `_layouts/default.html`, `_includes/head.html`, `404.html`, `_plugins/validate_content.rb`

- [ ] **T9: 반응형·접근성·성능 점검 및 수정**
  - Acceptance:
    - 긴 문자열을 가진 **임시 4번째 지점** 추가 → 스펙 §8 반응형 측정 폭(기준점 경계 포함)에서 `scrollWidth <= clientWidth`, 성공 기준 7의 모든 노출 위치 확인 → **임시 지점 삭제**
    - 페이지 끝에서 푸터 마지막 줄이 버튼에 가려지지 않음, 메뉴 키보드 시나리오 재확인
    - 텍스트 대비 AA (DevTools)
    - 비율이 다른 실사진 크기 이미지(세로형, 검증 규칙 10에 맞게 500KB 이하로 압축)로 임시 교체 → 왜곡 없이 잘려 표시 → 원복
    - `scripts/lh-median.mjs` 작성(스펙 §8). 로컬 `/`·`/gunpo/` 각 3회 → `--local` 결과표 **기록**. 진단 목록의 "로컬 제외" 외 항목은 원인 확인 후 수정하거나 사유 기록
  - Verify: 측정 결과표, 스크린샷, **이스케이프·본문 안전 테스트 재실행**(T7 플로팅·분석, T8 `{% seo %}`의 `<title>`·`<meta>`·JSON-LD까지 포함한 최종 HTML 기준) → **CP3**
  - Files: 발견된 문제에 따라 (주로 `assets/css/main.css`), `scripts/lh-median.mjs`

- [ ] **T10: 콘텐츠 수정 가이드**
  - Acceptance: 문구·요금·사진(확장자·대소문자·잘림 비율)·본문 이미지 주의·본문 표는 10칸 이하(스펙 §8 T9 결정, 11칸이면 검증 규칙 9 경고, 12칸 이상이면 빌드 실패 — 2026-12-08 사용자 결정, 실제 빌드의 오류 메시지 인용)·톡톡 URL(쿼리 포함 그대로)·아이콘(R3, `talktalk_icon_size`)·전화·지점 추가(필수 필드·슬러그·`order` 정수·description 고유)·지점 삭제(최소 1개)·고정 UI 문구 위치·검증 오류 메시지 읽는 법(YAML 문법 오류 영문 메시지 예시 포함)·분석 켜기(개인정보 고지 결정, ID 형식 재확인, GA4 DebugView/네이버 실시간으로 수신 확인)·`description`·`tagline` 갱신·전용 도메인 이전(계정 도메인 확인 → DNS → Custom domain → HTTPS → `url`)·롤백 2종(R5, 도메인 이전 후에도 확인 URL이 Pages API에서 오는지 점검, 전환 롤백은 `master`가 체크아웃된 원본 작업 폴더나 새 clone에서 실행 — 다른 워크트리에서는 `git switch master`가 실패함, 스펙 R5 ② "실행 위치". 실행 전 git 사용자 이름·이메일 설정 확인(`git config user.name`·`user.email`), `git commit` 단계에서 실패하면 재실행이 "작업 트리에 변경이 있음"으로 멈추므로 복구 절차 `git reset --hard; git switch master; git branch -D rollback/todo-site-<시각>` 후 재실행, 스펙 R5 ② "사전 조건·예외")·CI 실패 확인 방법(`bash scripts/ci-status.sh` 또는 Actions 탭, `cancelled`는 실패 아님)·`baseurl` 빈 값 전제·본문은 순수 Markdown만(HTML·`{:`·`&#` 금지, 이유)·이미지 500KB 제한·`unlinked_html`(검색 엔진 확인 파일 추가 방법)·`site.yml`의 `require_talktalk` 의미(URL만 강제)·톡톡 URL이 비고 전화만 있을 때 하단 CTA 제목(`bottom_cta.title`)이 톡톡을 권하지 않게 바꿀 것·알 수 없는 키 오류(오타)·BOM 오류와 저장 방법·이미지는 `/assets/images/`에 jpg/png/webp/svg로·성능 미달 시 revert
  - Verify: 가이드만 보고 성공 기준 6 시나리오 수행 가능
  - Verify 추가: EDITING.md의 CI·롤백 절이 최종 `pages.yml`·스펙 R5와 일치
  - Files: `docs/EDITING.md`

- [ ] **T11: CI/CD 워크플로**
  - Acceptance: `.github/workflows/pages.yml`
    - 워크플로 `name: pages`(스펙 §3 `ci-status.sh`가 이 이름으로 실행을 찾음 — 바꾸면 함께 수정)
    - 트리거: `on: { push: { branches: ['**'] }, workflow_dispatch: {} }` (태그 push 제외)
    - 워크플로 수준: `permissions: { contents: read }`, `concurrency: { group: "pages-${{ github.ref }}", cancel-in-progress: false }` (같은 브랜치에서 진행 중인 실행은 취소하지 않고, 대기 중인 중간 실행은 최신 것으로 대체될 수 있음 — 최종 배포는 항상 최신 커밋. 브랜치끼리는 서로 영향 없음)
    - 모든 `uses:`는 **작성 시점의 최신 major 태그**로 고정(예: `actions/checkout@v<N>`). 태그는 `gh api repos/<owner>/<action>/releases/latest --jq .tag_name`으로 확인해 기록
    - **build job** (`runs-on: ubuntu-latest`): checkout → `ruby/setup-ruby`(3.3, `bundler-cache: true`) → `JEKYLL_ENV=production bundle exec jekyll build` → `actions/setup-node`(24, `cache: npm`) → `npm ci` → `node scripts/check-links.mjs --self-test` → `node scripts/check-links.mjs --site _site` → `actions/upload-pages-artifact`(**`if: github.ref == 'refs/heads/master'`**). `actions/configure-pages`는 **쓰지 않는다**(`baseurl`이 고정이라 출력이 필요 없고, `pages` 권한 문제를 피함)
    - **deploy job** (`runs-on: ubuntu-latest`): `needs: build`, `if: github.ref == 'refs/heads/master'`, `permissions: { pages: write, id-token: write }`, `environment: { name: github-pages, url: ${{ steps.deployment.outputs.page_url }} }`, `actions/deploy-pages`(id: deployment)
  - (선택, 승인 시) **CI 실증:** `feature/officevalley`를 push해 `bash scripts/ci-status.sh`로 build job 통과 확인. Linux 전용 문제(lockfile 플랫폼, 경로 대소문자)를 T12 전에 드러내기 위함. `master` 동결과 무관(feature 브랜치는 배포되지 않음)
  - Verify: actionlint로 문법 검사(설치: `winget search actionlint`로 패키지 확인 후 설치, 없으면 GitHub Releases의 Windows 바이너리를 scratchpad에 받아 실행). build job 명령을 로컬에서 순서대로 실행해 통과. **음성 테스트:** 깨진 링크를 넣은 상태로 같은 명령 → 링크 단계 종료 코드 1 → 원복. 실제 실행은 T12 ②. **롤백 리허설**(scratchpad에 로컬 bare 저장소를 원격으로 둔 새 임시 clone, `todo-site-final` 태그 포함, 모두 `SKIP_PAGES=1`, 이 순서로): ① 작업 트리를 더럽힌 상태로 실행 → 종료 코드 1·원격 변화 없음 → 원복 ② bare 저장소에 push 거부 hook을 넣고 실행 → 종료 코드 1 → hook 제거 후 다시 실행 → 커밋 없이 push만 되어 완료 ③ 원격 master가 롤백 커밋·`.nojekyll`·`docs/`·`.gitignore`·스크립트 보존 확인 ④ 한 번 더 실행 → git 단계 건너뜀 ⑤ 태그를 지운 clone에서 실행 → 종료 코드 1. 2단계의 읽기 전용 부분(`builds/latest` 대기·`curl -sL` 판정)은 현재 legacy 사이트를 대상으로 따로 실행
  - Files: `.github/workflows/pages.yml`, `scripts/ci-status.sh`, `scripts/rollback-todo.sh`(스펙 §3·§12 계약)

- [ ] **지점별 톡톡 (2026-12-08 사용자 결정, T12 전 추가 작업)**
  - 결정: 지점마다 네이버 톡톡 계정이 따로 있다. 사용자는 "지점 선택" 방식을 골랐다. 군포 `https://talk.naver.com/ct/wcst7v`, 평택 `https://talk.naver.com/ct/wcea5e`, 화성병점 `https://talk.naver.com/ct/wgm3vua`
  - Acceptance: 스펙 §5(지점 `talktalk_url`, 공통 예비 주소, 규칙 2·8), §6 "상담 버튼 공통 규칙"(지점 페이지는 바로, 메인·404는 지점 선택 상자), §7 예시, §10 성공 기준 2. `_data/site.yml`의 `require_talktalk: true`
  - Verify — 저장소 복사본에서 변형 빌드 후 `_site` grep (결과 기록: 스펙 §8 "지점별 톡톡 기록"):

    | # | 설정 | 기대 결과 |
    |---|---|---|
    | ⓐ | 실제 트리(세 지점 URL, 공통 `""`, `true`), production | 빌드 통과(아이콘 경고만). 지점 페이지마다 `data-track` 2개(float·branch-hero)가 모두 자기 URL, `target="_blank" rel="noopener"`, `data-branch`=자기 슬러그. `/`는 상자 3개·링크 9개, `/404.html`은 상자 1개·링크 3개, 상자마다 order 순 세 URL. `<summary>`·`<details>`에 `data-track` 없음. 링크 검사 10회 통과 |
    | ⓑ | 한 지점 `talktalk_url` 삭제, `true` | 빌드 실패, `[규칙 8] _branches/<슬러그>.md: <지점명>의 톡톡 상담 주소(talktalk_url)가 없습니다 …` |
    | ⓒ | ⓑ + `false` | 빌드 통과, 그 지점 페이지 `data-track` 0개, 상자 항목 2개 |
    | ⓓ | 한 지점만 URL, `false` | 메인 히어로·하단·플로팅과 404 플로팅이 그 지점으로 바로 가는 링크(상자 없음) |
    | ⓔ | URL 전혀 없음, `false`, 전화 없음 | 사이트 전체 `data-track` 0개, 하단 CTA 섹션 없음 |
    | ⓕ | 공통 URL `…?frm=a&x=1` + 한 지점 URL 없음, `true` | 빌드 통과, 그 지점은 공통 URL(`&amp;`로 출력). 지점 URL 앞뒤 공백은 `strip` |
    | ⓖ | 지점 URL `http://…`, 다른 호스트, 공백, 작은·큰따옴표, 경로 `/`뿐, 따옴표 없는 숫자 | 각각 `[규칙 8] _branches/<슬러그>.md:` 빌드 실패. 키 오타 `talktalk_ur` → `[규칙 2]` |
    | ⓗ | URL 없음 + `_config.dev.yml`(dev) | 모든 상담 링크 `#talktalk-preview`, `target`·"(네이버 톡톡, 새 창)" 없음, 상자 동작. 같은 설정 + production → `data-track` 0개 |
    | ⓘ | ⓐ + `ga4_id: G-TEST123`, production | 브라우저: 상자를 여는 클릭은 `dataLayer` 이벤트 0건, 항목 클릭은 `talktalk_click` `{location, branch}` |

    - 브라우저(puppeteer-core + 설치된 Chrome, 자체 정적 서버, 외부 요청 차단): `/`·`/404.html`·지점 페이지 하나에서 스펙 §8 "톡톡 지점 선택" 행의 항목 전부. 스크린샷(상자 열림, 375·1280, 메인·404)
    - 출력 이스케이프(스펙 §8, 임시 지점에도 `talktalk_url`)와 본문 규칙 9가지 재실행
  - Files: `_branches/*.md`, `_data/site.yml`, `_includes/talktalk-url.html`·`talktalk-link.html`(새)·`talktalk-picker.html`(새)·`talktalk-button.html`·`talktalk-float.html`, `_layouts/home.html`·`branch.html`, `assets/css/main.css`(16절), `assets/js/main.js`, `_plugins/validate_content.rb`, 문서(스펙·계획·의도·`docs/EDITING.md`)

- [ ] **NAVER-MAP: 지점 페이지 안 네이버 지도 (2026-12-09 사용자 결정)**
  - 결정: 지점 페이지에 네이버 지도를 넣는다. map.naver.com은 iframe을 거부(`X-Frame-Options: DENY`, 실측)하므로 네이버 클라우드 Maps JavaScript API v3. Client ID는 사용자가 `https://cakel.github.io`(+ `http://localhost:4000`)로 등록해 2026-12-09에 주었고 `d5y5el52b0`으로 들어가 있다(지도 켜짐)
  - Acceptance: 스펙 §5(`naver_maps_client_id`, `map_latlng`, 규칙 2·6·8), §6 "페이지 안 지도", §13. 지점 파일 4개 모두 `map_latlng`가 있다(네이버 예약 업체 정보, 예: 군포점 `[37.3636107, 126.9405996]`). 지도 스크립트는 첫 로딩 때 받지 않음, preconnect는 측정으로 결정
  - Verify: production 빌드 + 링크 자체 검사 + 링크 검사 10회. 빈 ID → 5개 페이지 HTML이 이전과 같고 지도 요청 0. 저장소 복사본에 가짜 ID → 상자 출력, 스크롤 전 요청 0·후 1번, 가짜 `maps.js`(요청 가로채기)로 `Map`·`Marker` 호출값, 인증 실패·받기 실패 → 안내 문구·페이지 오류 0, JS 끔, axe 0건, 320/375/768/1280 넘침 0, Lighthouse 로컬 `/gunpo/` 가짜 ID ≥ 지도 없는 빌드. 검증 규칙 음성 테스트. 결과: 스펙 §8 "페이지 안 지도 기록"
  - Files: `_data/site.yml`, `_branches/gunpo.md`, `_layouts/branch.html`, `assets/js/main.js`(5번), `assets/css/main.css`(14절), `_plugins/validate_content.rb`, 문서(스펙·계획·의도·`docs/EDITING.md`·`docs/HANDOFF.md`)

- [x] **T12: 배포 (진입 조건: 톡톡 URL 확보 + 사용자 승인)** — 2026-12-08 완료. 첫 master deploy는 `2b44c75`(PR #1 merge), 그 뒤 master는 2026-12-10 PR #5(`25060dd`)까지 deploy 성공. Pages `build_type: workflow`, `https_enforced: true`(2026-12-10 `gh api`로 다시 확인). 이후 변경은 HANDOFF §4 "다음 배포" 순서로 올린다
  - 진입 체크리스트: T9 긴 문자열 임시 지점(실제 지점 `hwaseong-byeongjeom-studyroom`과는 다름)·긴 문자열·깨진 링크 없음, T7·지점별 톡톡 변형 실험 원복, 실제 URL(지점 페이지별 4개 — 세 지점은 2026-12-08, 화성병점 스터디룸 `w4og0o`는 2026-12-09)이 검증 규칙 8 통과(스펙 R2 — 2026-12-08 통과 확인), 실제 URL로 성공 기준 2의 빌드 부분 통과(grep은 `escape`된 형태, 예: `&` → `&amp;`), `require_talktalk: true`, `todo-site-final` 태그 존재
  - 순서:
    1. 지점 페이지별 톡톡 URL 4개(군포 `https://talk.naver.com/ct/wcst7v`, 평택 `https://talk.naver.com/ct/wcea5e`, 화성병점 회의실 `https://talk.naver.com/ct/wgm3vua`, 화성병점 스터디룸 `https://talk.naver.com/ct/w4og0o` — 화성병점 두 페이지는 소유자가 정할 때까지의 임시 결정)를 브라우저에서 **하나씩 열어 각각 상담 대화 화면이 뜨는지** 확인(링크 검사는 외부 URL을 검사하지 않으므로). URL은 이미 지점 파일 4개의 front matter에 들어 있고 `require_talktalk: true`도 켜져 있다(2026-12-08, 아이콘은 없어도 됨 — 임시 버튼, 경고만). 화면이 뜨지 않는 URL이 있으면 멈추고 소유자에게 올바른 URL을 받는다 → production 빌드·링크 검사 → (바뀐 것이 있으면) 커밋
    2. (승인 후) `git push origin todo-site-final`(롤백 기준점을 새 사이트 배포 전에 원격에 확보. 2026-12-08에 이미 push되어 있어 `Everything up-to-date`가 정상이며, 다시 확인하는 의미) → `git push -u origin feature/officevalley`(새 clone에서 진행한다면 clone 전에 이미 최신 커밋까지 push되어 있어야 한다 — HANDOFF §2) → `bash scripts/ci-status.sh`로 **build job 통과** 확인(deploy job은 건너뜀)
    3. `gh api -X PUT repos/cakel/cakel.github.io/pages -f build_type=workflow`(422면 `-f "source[branch]=master" -f "source[path]=/"`를 함께 보냄) → `gh api repos/cakel/cakel.github.io/environments/github-pages --jq .deployment_branch_policy`: `null`이면 제한 없음, `custom_branch_policies: true`면 `gh api repos/cakel/cakel.github.io/environments/github-pages/deployment-branch-policies`에 `master`가 있는지 확인(없으면 사용자 승인 후 추가). 환경이 404면 첫 deploy에서 생성되므로 진행
    4. `git switch master && git merge --ff-only feature/officevalley && git push origin master` → `bash scripts/ci-status.sh`(현재 브랜치 master·push 이벤트로 feature 실행과 구분)로 **deploy job `conclusion: success`** 확인
    5. `gh api -X PUT repos/cakel/cakel.github.io/pages -F https_enforced=true` → `gh api repos/cakel/cakel.github.io/pages --jq .https_enforced`가 `true`인지 확인. 인증서 발급 전이라 거절되면 몇 분 간격으로 재시도하고, 30분 넘게 실패하면 사용자에게 보고
  - Acceptance: 성공 기준 1, 2, 4, 5를 실사이트에서 통과
  - Verify: `curl -sI http://cakel.github.io/ | grep -iE '^(HTTP/|location:)'`, `node scripts/check-links.mjs --base https://cakel.github.io/`, Lighthouse `--prod` 판정, 6개 페이지(메인, 404, 지점 페이지 4개)에서 톡톡 버튼 클릭(지점 페이지는 그 지점 톡톡이 열림, 메인·404는 지점 선택 상자의 네 항목이 각 지점 페이지의 톡톡을 엶) → **CP4**
  - 실패 시: ④ build/deploy 실패 → 직전 사이트 유지, 원인 수정 후 재push. 배포 후 심각한 문제 → 스펙 R5
  - Files: (URL·`require_talktalk`은 2026-12-08 입력됨 — ①에서 바뀌는 것이 있을 때만 `_branches/*.md`·`_data/site.yml`) (+ 설정 변경, push)

## 6. 커밋·브랜치 방식

- 작업 하나당 커밋 하나, `feature/officevalley` 브랜치. 메시지는 한국어, 예: `T4: 메인 페이지 섹션 추가`
- T0~T11은 로컬 커밋만. push는 T11의 선택적 CI 실증(feature 브랜치, 승인 시)과 T12(승인 후)에서만. `master` push는 T12에서만. 2026-12-10부터 master에는 직접 push하지 않고 PR로만 반영한다(HANDOFF §4).
