# 오피스 밸리 사이트 수정 가이드

이 문서는 오피스 밸리 사이트(https://cakel.github.io)의 내용을 바꾸는 방법을 정리합니다. 문구·요금·사진·톡톡 주소·지점 추가와 삭제, 빌드 오류 읽는 법, 배포 결과 확인, 문제가 생겼을 때 되돌리는 방법까지 다룹니다.

**읽는 법**

- 처음이면 [1. 기본 흐름](#1-기본-흐름)과 [2. 무엇을 어디서 고치나](#2-무엇을-어디서-고치나)를 먼저 읽습니다. 그다음에는 하려는 일에 맞는 절만 찾아 읽으면 됩니다.
- 빌드가 실패했으면 [10. 오류 메시지 읽는 법](#10-오류-메시지-읽는-법)으로 갑니다.
- 공개된 사이트에 문제가 생겼으면 [15. 되돌리기](#15-되돌리기-롤백)로 갑니다.
- `이런 글씨`는 파일 이름, 키 이름, 명령어처럼 **그대로 입력하는 글자**입니다.

## 목차

0. [먼저 알아 둘 말](#0-먼저-알아-둘-말)
1. [기본 흐름](#1-기본-흐름)
2. [무엇을 어디서 고치나](#2-무엇을-어디서-고치나)
3. [문구 바꾸기](#3-문구-바꾸기)
4. [요금 바꾸기](#4-요금-바꾸기)
5. [사진 바꾸기·추가하기](#5-사진-바꾸기추가하기)
6. [지점 소개 본문 쓰기](#6-지점-소개-본문-쓰기)
7. [톡톡 상담 주소·아이콘·전화번호](#7-톡톡-상담-주소아이콘전화번호)
8. [지점 추가·삭제](#8-지점-추가삭제)
9. [고정 UI 문구 (템플릿에 있는 글자)](#9-고정-ui-문구-템플릿에-있는-글자)
10. [오류 메시지 읽는 법](#10-오류-메시지-읽는-법)
11. [배포 결과 확인 (CI)](#11-배포-결과-확인-ci)
12. [방문 분석 켜기](#12-방문-분석-켜기)
13. [검색 엔진 소유 확인 파일 추가](#13-검색-엔진-소유-확인-파일-추가)
14. [전용 도메인으로 옮기기](#14-전용-도메인으로-옮기기)
15. [되돌리기 (롤백)](#15-되돌리기-롤백)
16. [부록: 검증 규칙 번호표](#16-부록-검증-규칙-번호표)

---

## 0. 먼저 알아 둘 말

| 말 | 뜻 |
|---|---|
| YAML | `키: 값` 형식으로 정보를 적는 글 형식. `_data/*.yml` 파일과 지점 파일 맨 위가 이 형식입니다. 들여쓰기(앞 공백)가 의미를 가지므로 공백 수를 바꾸지 않습니다. 탭 문자는 쓰지 않습니다. |
| front matter | 지점 파일(`_branches/*.md`) 맨 위에서 `---` 줄 두 개 사이에 있는 YAML 정보 블록. 지점 이름·요금·사진 경로가 여기 있습니다. |
| Markdown | `## 제목`, `- 목록`처럼 간단한 기호로 글 모양을 정하는 형식. 지점 파일의 front matter 아래 본문이 이 형식입니다. |
| 슬러그 | 지점 파일 이름에서 `.md`를 뺀 부분. 그대로 주소가 됩니다(`gunpo.md` → `/gunpo/`). |
| 커밋(commit) | 바꾼 내용을 저장소 기록에 한 단위로 남기는 일. |
| push | 내 PC의 커밋을 GitHub 저장소로 올리는 일. `master` 브랜치에 push하면 사이트가 바뀝니다. |
| 브랜치 | 저장소 안의 작업 갈래. 공개 사이트는 `master` 브랜치에서 만들어집니다. |
| 빌드 | 원본 파일(YAML·Markdown·템플릿)을 실제 웹페이지(HTML)로 만드는 과정. 이때 콘텐츠 검증이 함께 돌아갑니다. |
| CI | push할 때마다 GitHub가 자동으로 빌드·검사·배포를 실행하는 장치(GitHub Actions). |
| job | CI 실행 하나를 이루는 작업 묶음. 이 사이트는 `build`(빌드·검사)와 `deploy`(배포) 두 개입니다. |
| BOM | 일부 편집기가 파일 맨 앞에 몰래 넣는 보이지 않는 3바이트. 이 사이트에서는 오류가 됩니다. |
| 스테이징 | 다음 커밋에 넣을 변경을 골라 둔 상태(`git add`로 만듦). |
| 종료 코드 | 명령이 끝날 때 남기는 숫자. `0`은 성공, `1` 등 0이 아닌 값은 실패입니다. |
| clone | GitHub 저장소 전체를 내 PC로 복사해 받은 작업 폴더(`git clone`으로 만듦). |
| revert | 예전 커밋이 바꾼 내용을 거꾸로 되돌리는 **새 커밋**을 만드는 일(`git revert`). 기록은 지우지 않습니다. |
| merge 커밋 | 두 브랜치를 합칠 때 생기는 커밋. 되돌릴 때 어느 쪽 기준인지 `-m 1`로 알려 줘야 합니다. |
| hook | 커밋·push 같은 git 동작 직전에 자동으로 실행되는 검사 스크립트. 실패하면 그 동작이 멈춥니다. |
| Lighthouse | 웹페이지의 성능·접근성·SEO(검색 노출)·권장사항을 100점 만점으로 재는 Google의 측정 도구(Chrome 개발자 도구에 들어 있음). |
| DNS | 도메인 이름(예: `example.com`)을 실제 서버 주소로 바꿔 주는 인터넷 주소록. 도메인을 산 업체의 관리 화면에서 설정합니다. 항목(레코드) 종류 중 `A`/`AAAA`는 도메인을 서버 주소(숫자)에, `CNAME`은 다른 도메인 이름에 연결합니다. |
| TXT 레코드 | DNS에 적는 메모 형식의 항목. 도메인 주인임을 증명하는 확인 문자열을 넣을 때 씁니다. |
| CDN | 사이트 파일을 전 세계 여러 서버에 복사해 두고 빨리 보여 주는 장치. 복사본(캐시)이 바뀌는 데 몇 분 걸릴 수 있습니다. |

---

## 1. 기본 흐름

![콘텐츠 수정이 사이트에 반영되는 흐름: 파일 수정 → 커밋 후 push → build job(Jekyll 빌드(production, 콘텐츠 검증 포함), 링크 검사기 자체 검사, 링크 검사) → master만 산출물 업로드와 deploy job. 하나라도 실패하면 배포하지 않고 지금 사이트 유지](images/editing-flow.svg)

1. 파일을 고칩니다(어느 파일인지는 [2절](#2-무엇을-어디서-고치나)). **고치기 전에** `master`를 최신으로 맞춥니다. 다른 사람이나 github.com 웹 편집으로 바뀐 내용을 먼저 받아 와야 push가 거부되지 않습니다.
   ```bash
   git switch master && git pull --ff-only
   ```
2. 커밋하고 `master`에 push합니다.
   ```bash
   git add -A
   git commit -m "군포점 요금 수정"
   git push origin master
   ```
   github.com에서 파일을 열고 연필(편집) 버튼으로 고친 뒤 **Commit changes**를 눌러도 똑같이 처리됩니다(이때 결과 확인 방법은 [11절](#11-배포-결과-확인-ci)의 웹 편집 주의를 봅니다).
3. GitHub Actions가 빌드(콘텐츠 검증 포함) → 링크 검사 → 배포를 차례로 실행합니다. 보통 2~3분 걸립니다.
4. **검사에서 하나라도 실패하면 배포되지 않고, 지금 공개된 사이트가 그대로 유지됩니다.** 실수해도 사이트가 깨지지 않으니, 오류 메시지를 보고 고쳐서 다시 push하면 됩니다. 결과 확인은 [11절](#11-배포-결과-확인-ci).

### 누가 무엇을 고치나

| 바꾸는 것 | 누가 | push 전에 꼭 할 일 |
|---|---|---|
| 콘텐츠(아래 ★ 파일, 이미지) | 소유자 | 없음. CI 검사(콘텐츠 검증 + 링크 검사)로 충분합니다. 로컬 미리보기는 권장 |
| 레이아웃·CSS·JS·설정·워크플로, [고정 UI 문구](#9-고정-ui-문구-템플릿에-있는-글자) | 개발자 | 로컬 production 빌드 + 링크 검사 + 화면 확인 (아래) |

### PC에서 미리 확인하기 (선택, 개발자는 필수)

Ruby·Node 설치가 필요합니다(Ruby 설치 방법은 [스펙 §3](spec/officevalley-site.md#3-명령어-commands), Node는 24 버전). Git Bash 기준입니다.

```bash
# 처음 한 번(새 PC나 새로 받은 clone): Ruby 패키지와 링크 검사 도구(Node 패키지) 설치
bundle install
npm ci

# 미리보기: http://127.0.0.1:4000 (끄려면 Ctrl+C)
bundle exec jekyll serve --livereload --config _config.yml,_config.dev.yml

# 배포와 같은 조건으로 빌드 → 링크 검사. 둘 다 오류 없이 끝나야 합니다
JEKYLL_ENV=production bundle exec jekyll build
node scripts/check-links.mjs --site _site
```

PowerShell에서 production 빌드:

```powershell
try { $env:JEKYLL_ENV = "production"; bundle exec jekyll build } finally { Remove-Item Env:JEKYLL_ENV -ErrorAction SilentlyContinue }
```

- 미리보기(`_config.dev.yml` 포함)에서는 톡톡 주소가 비어 있어도 상담 버튼 모양이 보이도록 `#talktalk-preview`라는 가짜 주소가 들어갑니다. 배포 빌드에는 쓰이지 않습니다.
- `_config.yml`을 고쳤으면 미리보기 서버를 껐다가 다시 켜야 반영됩니다.

---

## 2. 무엇을 어디서 고치나

| 바꾸고 싶은 것 | 파일 | 키 |
|---|---|---|
| 브랜드명, 메인 `<title>` 뒷부분, 기본 검색 설명 | `_config.yml` | `title`, `tagline`, `description` (이 셋만 소유자가 고칩니다) |
| 메인 히어로 제목·사진·버튼 문구 | `_data/home.yml` ★ | `hero.title`, `hero.image`, `hero.cta_label` |
| 메인 "모든 지점 공통 혜택" 카드 | `_data/home.yml` ★ | `features` (1~6개, 각 `icon`·`title`·`text`) |
| 메인 "자주 묻는 질문" | `_data/home.yml` ★ | `faq` (각 `q`·`a`, 0개면 섹션이 사라짐) |
| 메인 하단 상담 영역 제목·버튼 | `_data/home.yml` ★ | `bottom_cta.title`, `bottom_cta.cta_label` |
| 톡톡 주소, 아이콘, 전화, 사업자 정보, 분석 ID | `_data/site.yml` ★ | [7절](#7-톡톡-상담-주소아이콘전화번호), [12절](#12-방문-분석-켜기) |
| 지점 이름·요약·주소·운영시간·교통·요금·시설·사진 | `_branches/<슬러그>.md` ★ front matter | 아래 표 |
| 지점 소개 글 | `_branches/<슬러그>.md` ★ 본문 | [6절](#6-지점-소개-본문-쓰기) |
| 사진 파일 | `assets/images/` 아래 | [5절](#5-사진-바꾸기추가하기) |

지점 파일 front matter의 키 (`_branches/gunpo.md` 참고):

| 키 | 필수 | 어디에 나오나 |
|---|---|---|
| `title` | 필수 | 지점 페이지 제목, 브라우저 탭 제목, 카드의 지점명, 푸터 지점 링크 (예: `군포점`) |
| `short` | 필수 | 헤더 메뉴, 메인 히어로 부제 "군포 · 평택 · 화성병점" (예: `군포`) |
| `description` | 필수 | 카드 요약, 지점 히어로 요약, 검색 결과 설명. **지점끼리 달라야 합니다** |
| `order` | 필수 | 메뉴·카드 순서. **따옴표 없는 정수**, 지점끼리 중복 불가 (예: `order: 1`) |
| `region` | 필수 | 카드의 지역 (예: `경기 군포시`) |
| `thumbnail` | 필수 | 메인과 다른 지점 페이지의 지점 카드 사진 (4:3으로 잘림) |
| `hero_image` | 필수 | 지점 페이지 맨 위 배경 사진 (화면에 맞춰 잘림) |
| `image` | 선택 | 메신저·SNS 공유 미리보기 이미지(1200×630 권장, jpg·png만). 쓰지 않으면 **줄을 통째로 지웁니다**(빈 값 금지) |
| `address` | 필수 | 기본 정보의 주소 |
| `map_url` | 선택 | "네이버 지도에서 보기" 버튼. 없으면 버튼이 사라짐 |
| `hours` | 선택 | 운영시간. 없으면 줄이 사라짐 |
| `transport` | 선택 | 교통편 목록. 없으면 줄이 사라짐 |
| `plans` | 필수 | 요금 안내 (1개 이상, 각 `name`·`price` 필수, `note` 선택) |
| `facilities` | 선택 | 시설·서비스 (각 `label` 필수, `icon` 선택). 없으면 섹션이 사라짐 |
| `gallery` | 필수 | 공간 사진 (1개 이상, 각 `src`·`alt` 필수, 4:3으로 잘림) |

- 위 표에 없는 키는 쓸 수 없습니다. 오타(`hour`, `prise`)도 빌드 오류로 알려 줍니다. `layout`, `permalink`, `published` 같은 키도 금지입니다(자동으로 정해짐).
- 선택 항목을 쓰지 않을 때:
  - 글자 값인 `hours`·`map_url`은 줄을 지우거나 값을 비우면(`hours: ""`, 공백만 있어도) 화면에서 해당 부분이 사라집니다.
  - 목록인 `transport`·`facilities`는 **줄을 통째로 지우거나 `transport: []`처럼 빈 목록으로** 씁니다. `transport: " "`처럼 공백만 넣으면 빌드는 통과하지만 화면에 빈 항목이 하나 생깁니다.
  - `image`는 줄을 통째로 지워야 합니다(빈 값 금지).

### 아이콘 이름

`features[].icon`, `facilities[].icon`에 쓸 수 있는 이름: `wifi`, `desk`, `meeting`, `lounge`, `parking`, `parcel`, `coffee`, `lock`, `clock`, `printer`, `phone-booth`, `shower`. 목록에 없는 이름을 쓰거나 비워 두면 기본 아이콘(체크 표시)이 나옵니다. 화면에 나오는 글자는 항상 `title`/`label` 값입니다.

---

## 3. 문구 바꾸기

### 따옴표 규칙 (가장 흔한 실수)

- 글자 값은 **큰따옴표로 감싸는 것을 권장**합니다: `title: "필요한 만큼, 바로 시작하는 오피스"`.
- 다음 경우에는 **반드시** 따옴표로 감쌉니다.
  - 값에 `: `(콜론+공백)이 들어 있을 때 — 따옴표가 없으면 YAML 문법 오류가 납니다([10.3절](#103-yaml-문법-오류-영문-메시지)).
  - 값 중간에 ` #`(공백+샵)이 있을 때 — 따옴표가 없으면 **오류 없이** ` #`부터 뒤가 주석(메모)으로 처리되어 사라집니다. 예: `name: 1층 #라운지` → 화면에는 `1층`만 나옵니다. 빌드가 통과하므로 화면에서 글자가 잘렸는지 직접 확인해야 합니다. (`x#y`처럼 앞에 공백이 없는 `#`은 그대로 나옵니다.)
  - 값이 `#`으로 시작할 때 — 값 전체가 빈 값이 됩니다. 필수 항목이면 `비어 있으면 안 됩니다` 오류가 나고(예: `region: #경기 군포시`), 선택 항목은 대개 오류 없이 화면에서 사라집니다(예: `hours: #평일 09:00`). 단 지점의 `image`는 `image: 값이 비어 있습니다` 오류가 나고([2절](#2-무엇을-어디서-고치나)의 예외), `require_talktalk: true`일 때 `talktalk_url`은 배포 빌드가 실패합니다([7절](#require_talktalk)).
  - 값이 숫자처럼 보일 때(전화번호, 연도 등) — 따옴표가 없으면 숫자로 읽힙니다. 특히 `0`으로 시작하는 번호는 다른 수(8진수)로 바뀌어 읽혀 오류가 납니다.
  - `yes`, `no`, `true`, `false`, `on`, `off`처럼 참/거짓으로 읽히는 낱말.
- 값 안에 큰따옴표를 넣어야 하면 작은따옴표로 감쌉니다: `a: '"공유오피스"란 무엇인가요?'`.
- **예외:** 지점의 `order`는 반대로 **따옴표 없이** 정수로 씁니다(`order: 1`).

### 메인 문구

`_data/home.yml`에서 값만 바꿉니다. 키 이름과 들여쓰기는 그대로 둡니다. FAQ를 하나 추가하는 예:

```yaml
faq:
  - q: "주차가 되나요?"
    a: "지점마다 다릅니다. 톡톡으로 문의해 주세요."
```

- `features`는 1~6개여야 합니다.
- `faq`를 모두 없애려면 항목을 지우거나 `faq:` 줄을 지웁니다(섹션이 사라짐).

### 사이트 이름·설명 (`_config.yml`)

- `title`: 브랜드명(모든 페이지 제목 뒤에 붙음). `tagline`: 메인 페이지 제목의 뒷부분("오피스 밸리 | 경기 남부 공유오피스"). `description`: 메인 페이지의 검색 결과 설명.
- **지점 구성이 바뀌면(추가·폐점) `tagline`과 `description`도 함께 고칩니다.** 지금 `description`은 "군포·평택·화성병점 등…"처럼 지점 이름을 직접 담고 있어서 저절로 바뀌지 않습니다. (메인 히어로 부제는 지점 목록에서 자동으로 만들어집니다.)
- `_config.yml`의 다른 줄(`url`, `baseurl`, `defaults`, `unlinked_html` 등)은 개발자용입니다. 특히 `baseurl`은 **항상 빈 값(`""`)** 이어야 합니다. 이 사이트는 도메인 맨 앞(루트)에 배포하는 것을 전제로 만들어져 있어서, 본문의 `/assets/...` 경로가 이 전제에 기대고 있습니다.

---

## 4. 요금 바꾸기

지점 파일의 `plans`에서 값만 바꿉니다. 예: `_branches/gunpo.md`

```yaml
plans:
  - name: 1인실
    price: "월 35만원~"        # 바꾼 값
    note: "부가세 별도"         # 선택. 필요 없으면 이 줄을 지움
  - name: 4인실
    price: "월 OO만원~"
```

- 요금 변경은 **그 지점 페이지(`/gunpo/`)에만** 반영됩니다. 메인 카드에는 요금이 나오지 않습니다.
- 플랜을 추가하려면 `- name:`으로 시작하는 묶음을 같은 들여쓰기로 하나 더 씁니다. 플랜은 1개 이상 있어야 합니다.

---

## 5. 사진 바꾸기·추가하기

### 규칙

| 항목 | 규칙 |
|---|---|
| 위치 | `assets/images/` 아래. 지점 사진은 `assets/images/branches/<슬러그>/` 권장 |
| 확장자 | `.jpg` `.jpeg` `.png` `.webp` `.svg` (**소문자**만. `.JPG`는 오류). 공유 미리보기용 `image`는 `.jpg` `.jpeg` `.png`만 |
| 경로 표기 | `/assets/images/...`처럼 **`/`로 시작**하고, 파일 이름과 **대소문자까지 똑같이** 씁니다 |
| 용량 | **500KB 이하**(넘으면 빌드 실패). 300KB를 넘으면 경고. 권장: 가로 1600px 이하, 300KB 이하 |
| 비율 | 원본 비율이 달라도 찌그러지지 않고 가장자리가 잘립니다(아래) |

- 지금 들어 있는 사진은 "(임시)" 표기가 있는 `.svg` 그림입니다. 실제 사진(`.jpg` 등)으로 바꿀 때는 **front matter의 경로에서 확장자도 함께 바꿉니다**(`thumb.svg` → `thumb.jpg`). 파일만 바꾸고 경로를 그대로 두면 "파일이 없습니다" 오류가 납니다.
- 대소문자: Windows PC에서는 `Thumb.jpg`와 `thumb.jpg`가 같은 파일처럼 보이지만 GitHub(Linux)에서는 다른 파일입니다. 검증이 front matter 경로의 대소문자 차이를 잡아 "대소문자가 다른 파일 …이 있습니다"라고 알려 줍니다.
- 픽셀 크기는 검사하지 않습니다. 큰 사진은 페이지를 느리게 하므로 올리기 전에 가로 1600px 이하로 줄이고 압축합니다.

### 잘리는 비율

| 사진 | 표시 비율 | 권장 원본 |
|---|---|---|
| `thumbnail` (지점 카드) | 4:3 | 1200×900 정도, 중요한 부분을 가운데에 |
| `gallery[].src` (공간 사진) | 4:3 | 1600×1200 이하 |
| `hero_image`, 메인 `hero.image` (배경) | 화면 크기에 따라 달라짐 (PC는 가로로 넓게, 휴대폰은 세로로 길게) | 가로 1600px, 가장자리가 잘려도 되는 사진. 위에 어두운 막이 덮이고 글자가 얹힘 |
| `image` (공유 미리보기) | 1200×630 | 1200×630 jpg/png |

### 사진 바꾸는 순서 (예: 군포점 카드 사진)

1. 새 사진을 `assets/images/branches/gunpo/thumb.jpg`로 넣습니다(이름은 자유, 소문자 권장).
2. `_branches/gunpo.md`에서 `thumbnail: /assets/images/branches/gunpo/thumb.jpg`로 바꿉니다.
3. 더 이상 쓰지 않는 옛 파일(`thumb.svg`)은 지워도 됩니다(다른 곳에서 쓰지 않는지 확인).

`thumbnail`을 바꾸면 **메인의 군포 카드와, 다른 지점 페이지(평택·화성병점)의 "다른 지점 보기" 군포 카드**가 함께 바뀝니다.

---

## 6. 지점 소개 본문 쓰기

지점 파일에서 두 번째 `---` 줄 아래가 "지점 소개" 섹션에 나오는 본문입니다.

### 순수 Markdown만 씁니다

| 쓸 수 있음 | 쓸 수 없음 (빌드 실패, 규칙 9·12) |
|---|---|
| 문단, `## 소제목`, `- 목록`, `1. 번호 목록` | HTML 태그 (`<b>`, `<br>`, `<script>`, `<!-- 주석 -->` 등) |
| `**굵게**`, `*기울임*`, `~~취소선~~`(예: 할인 전 가격) | `{: ... }` 속성 문법, `{::nomarkdown}`, `{::comment}`, `{::options}` |
| 링크 `[글자](https://...)`, `<https://...>` | `&#106;` 같은 숫자 엔티티 |
| 표, 코드 `` `글자` `` | 작업 목록 `- [ ] 할 일` (체크박스 HTML이 됨) |
| 이미지 `![설명](/assets/images/...)` | `javascript:` 같은 링크, `//다른사이트`로 시작하는 링크 |

이유: 본문에 HTML이나 특수 문법을 넣으면 화면이 깨지거나, 잘못 복사한 코드가 그대로 실행될 수 있습니다. 실수를 빌드 단계에서 막으려는 규칙입니다.

### 소제목은 `##`

- 본문 소제목은 `##`을 씁니다(화면에서 "지점 소개" 아래 단계 제목이 됨). **`#`은 쓰지 않습니다**("지점 소개"와 같은 단계가 되어 문서 구조가 어긋남).

### 링크

- 링크 주소는 `https://`, `http://`, `mailto:`, `tel:`, `/`(사이트 안 주소), `#` 중 하나로 시작해야 합니다. 사이트 안 페이지는 `/pyeongtaek/`처럼 `/`로 시작합니다(`pyeongtaek/`는 오류). 다른 사이트는 `https://`로 씁니다.
- 본문 링크는 같은 탭에서 열립니다.

### 표는 10칸 이하

- 휴대폰(320px) 화면에서 옆으로 넘치지 않도록 **표 한 줄의 칸은 10개 이하**로 씁니다. 10칸을 넘으면 빌드는 되지만 경고가 나옵니다. 넘치면 표를 둘로 나눕니다.

### 본문 이미지는 꼭 필요할 때만

- `![라운지 전경](/assets/images/branches/gunpo/lounge.jpg)`처럼 씁니다. 경로는 `/assets/...`로 시작합니다.
- 본문 이미지 경로는 콘텐츠 검증이 아니라 **GitHub의 링크 검사**가 확인합니다. Windows PC의 로컬 링크 검사는 대소문자가 틀린 경로(`Lounge.jpg` ↔ `lounge.jpg`)도 통과시키므로, 로컬에서는 되는데 GitHub에서 링크 검사가 실패하면 먼저 대소문자를 확인합니다.
- 본문 이미지는 크기 정보가 없어 페이지를 불러올 때 아래 내용이 밀리는 현상이 생기고, 사진은 이미 "공간 사진"(갤러리)에 있습니다. 본문 이미지는 꼭 필요할 때만 씁니다. 용량 규칙(500KB)은 같습니다.

### `{{ }}`는 글자 그대로 나옵니다

- 본문에 `{{ site.title }}` 같은 것을 써도 실행되지 않고 글자 그대로 보입니다(의도된 동작).

---

## 7. 톡톡 상담 주소·아이콘·전화번호

모두 `_data/site.yml`에 있습니다.

### 톡톡 주소 (`talktalk_url`)

```yaml
talktalk_url: "https://talk.naver.com/ct/w4abcd?frm=mnmb#nafullscreen"
```

- 네이버가 준 상담 링크를 **쿼리(`?` 뒤)와 `#` 뒤까지 자르지 말고 그대로** 붙여 넣습니다. `https://talk.naver.com/`으로 시작해야 합니다.
- 값이 비면(`""`) 모든 페이지의 상담 버튼(플로팅 버튼, 히어로·하단 버튼)이 사라집니다.
- 바꾼 뒤에는 공개 사이트에서 버튼을 눌러 **상담 대화 화면이 실제로 열리는지** 확인합니다. 링크 검사는 외부 주소를 검사하지 않습니다.

### `require_talktalk`

```yaml
require_talktalk: true
```

- `true`이면 배포 빌드에서 `talktalk_url`이 비었을 때 **빌드가 실패**합니다(실수로 주소를 지워 상담 버튼이 조용히 사라지는 것을 막음). 첫 배포 때 `true`로 바뀝니다.
- 이 설정은 **주소만** 강제합니다. 공식 아이콘이 없어도 경고만 나오고 빌드는 됩니다.
- 톡톡 상담을 일부러 끄려면 `require_talktalk: false`로 바꾼 뒤 주소를 비웁니다.

### 톡톡이 없고 전화만 있을 때

- 톡톡 주소를 비우고 `phone`만 남기면 메인 하단 영역에는 전화 버튼만 남습니다. 이때 `_data/home.yml`의 `bottom_cta.title`이 "궁금한 점은 톡톡으로 편하게 물어보세요"처럼 톡톡을 권하는 문구이면 어색하므로 **전화를 권하는 문구로 바꿉니다**(예: `"궁금한 점은 전화로 편하게 물어보세요"`).
- 톡톡 주소와 전화가 모두 비면 하단 영역 전체가 사라집니다.

### 공식 아이콘 (`talktalk_icon`, `talktalk_icon_size`)

```yaml
talktalk_icon: /assets/images/common/talktalk.png
talktalk_icon_size: [56, 56]     # [가로, 세로] 표시 크기(px), 원본 비율대로
```

1. 네이버 톡톡 **공식 아이콘 파일과 사용 가이드**를 함께 받습니다. 원본은 표시 크기의 2배 이상 해상도(56px로 표시하면 112px 이상)로 받습니다.
2. 파일을 `assets/images/common/talktalk.png`에 넣습니다(다른 이름이면 `talktalk_icon` 경로도 바꿈).
3. `talktalk_icon_size`를 원본 비율에 맞춰 `[가로, 세로]` 양의 정수 2개로 씁니다.
4. **네이버 사용 가이드가 크기나 "톡톡 상담" 라벨과 함께 쓰는 방식을 제한하면 가이드를 따릅니다.** 크기는 `talktalk_icon_size`로 맞추고, 라벨 표시 방식을 바꿔야 하면 개발자에게 요청합니다(PC 화면에서 아이콘 옆에 "톡톡 상담" 라벨이 붙는 것은 템플릿에 정해져 있음).

- 아이콘 파일이 없으면 초록 원 안에 "톡톡"이라고 쓴 임시 버튼이 나오고, 빌드에는 경고만 나옵니다.
- 아이콘 파일이 있는데 `talktalk_icon_size`가 없으면 빌드가 실패합니다.

### 전화번호 (`phone`)

```yaml
phone: "031-123-4567"
```

- **반드시 큰따옴표로 감쌉니다.** `phone: 0311234567`처럼 따옴표 없이 쓰면 숫자(8진수)로 읽혀 빌드가 실패합니다.
- 숫자·하이픈(`-`)·공백·`+`만 쓸 수 있습니다. 푸터와 메인 하단에 누르면 전화가 걸리는 링크로 나옵니다. 비우면 사라집니다.

### 사업자 정보 (`business`)

`name`(상호), `ceo`(대표), `registration_no`(사업자등록번호), `address`(주소), `email`(이메일)을 따옴표로 감싸 씁니다. 빈 항목은 푸터에 나오지 않습니다.

---

## 8. 지점 추가·삭제

### 지점 추가

1. **슬러그 정하기:** 영문 소문자·숫자·하이픈(`-`)만. 예: `suwon`, `hwaseong-byeongjeom`. 슬러그가 곧 주소가 됩니다(`/suwon/`).
   - 쓸 수 없는 이름: `assets`, `docs`, `404`, `index`, `sitemap`, `robots`, `feed`, `scripts`, `admin`, 그리고 `google`·`naver`로 시작하는 이름.
2. **사진 넣기:** `assets/images/branches/<슬러그>/`에 카드 사진, 배경 사진, 공간 사진(1장 이상)을 넣습니다([5절](#5-사진-바꾸기추가하기) 규칙).
3. **파일 만들기:** 기존 지점 파일(예: `_branches/gunpo.md`)을 복사해 `_branches/<슬러그>.md`로 저장합니다.
   - `_branches/` **바로 아래**에 둡니다(하위 폴더 금지). 확장자는 `.md`.
   - 파일 맨 위가 `---`로 시작해야 합니다(front matter).
   - "BOM 없는 UTF-8"로 저장합니다([10.4절](#104-bom-오류와-저장-방법)).
4. **필수 값 고치기:** `title`, `short`, `description`, `order`, `region`, `thumbnail`, `hero_image`, `address`, `plans`, `gallery`를 새 지점에 맞게 바꿉니다.
   - `order`: 따옴표 없는 정수, **다른 지점과 겹치지 않는 값**(메뉴·카드 순서가 이 숫자 순).
   - `description`: **다른 지점, 메인(`_config.yml`의 `description`), 404 페이지와 모두 다른 문장**(하나라도 같으면 규칙 11로 빌드 실패 — 검색 결과 설명이 겹치지 않게). 사이트 설명을 그대로 복사해 쓰지 않습니다.
   - 복사해 온 파일의 사진 경로가 남아 있지 않은지 확인합니다.
5. 지점 구성이 바뀌었으니 `_config.yml`의 `description`(과 필요하면 `tagline`)을 고칩니다([3절](#사이트-이름설명-_configyml)).
6. 커밋·push. 새 지점은 메인 카드, 헤더 메뉴, 푸터, 메인 히어로 부제, 다른 지점 페이지의 "다른 지점 보기"에 **자동으로** 나타납니다.

### 지점 삭제 (폐점)

1. `_branches/<슬러그>.md`를 지웁니다. **지점은 최소 1개** 남아 있어야 합니다.
2. 그 지점의 사진 폴더(`assets/images/branches/<슬러그>/`)도 지웁니다(남아 있어도 빌드는 되지만 쓸모없는 파일이 공개됨).
3. 다른 지점 본문이나 `home.yml` 문구에서 그 지점을 언급하거나 `/<슬러그>/`로 링크했으면 고칩니다(남은 링크는 링크 검사에서 실패합니다).
4. `_config.yml`의 `description`·`tagline`에서 지점 이름을 고칩니다.
5. 지점이 1개만 남으면 "다른 지점 보기" 섹션은 자동으로 사라집니다.

- 슬러그(주소) 변경은 이미 알려진 주소가 바뀌는 일이라 개발자와 먼저 상의합니다.

---

## 9. 고정 UI 문구 (템플릿에 있는 글자)

아래 글자는 데이터 파일이 아니라 템플릿에 들어 있습니다. 바꾸는 것은 **개발자 변경**입니다(push 전 로컬 빌드·링크 검사·화면 확인).

| 문구 | 파일 |
|---|---|
| "모든 지점 공통 혜택", "지점 안내", 하단 전화 버튼 "전화 …" | `_layouts/home.html` |
| "자주 묻는 질문" | `_includes/faq.html` |
| "{지점명} 안내 보기"(카드 링크 문구) | `_includes/branch-card.html` |
| "이 지점 상담하기", "기본 정보", "주소", "운영시간", "교통편", "네이버 지도에서 보기", "시설·서비스", "지점 소개", "다른 지점 보기" | `_layouts/branch.html` |
| "공간 사진" | `_includes/gallery.html` |
| "요금 안내" | `_includes/price-table.html` |
| "톡톡 상담"(플로팅 버튼 라벨·이름), 임시 버튼의 "톡톡" | `_includes/talktalk-float.html` |
| 상담 버튼 이름 뒤의 "(네이버 톡톡, 새 창)" | `_includes/talktalk-button.html`, `_includes/talktalk-float.html` |
| "메뉴 열기", "지점 메뉴" | `_includes/header.html` |
| "메뉴 열기"/"메뉴 닫기"(메뉴를 여닫을 때 바뀌는 이름) | `assets/js/main.js` |
| 푸터 표지 "상호", "대표", "사업자등록번호", "주소", "전화", "이메일", "지점 바로가기", 저작권 줄 | `_includes/footer.html` |
| 404 페이지 제목·설명·안내 문구·"홈으로 가기" | `404.html` |

메인 히어로·하단 버튼 문구(`hero.cta_label`, `bottom_cta.cta_label`)는 고정 문구가 아니라 `_data/home.yml`에서 바꿉니다.

---

## 10. 오류 메시지 읽는 법

빌드가 실패하면 로컬 터미널 또는 GitHub Actions 로그([11절](#11-배포-결과-확인-ci))에 메시지가 나옵니다. 오류는 두 종류입니다.

| 종류 | 언어 | 알아보는 법 |
|---|---|---|
| 콘텐츠 검증 오류 | 한국어 | `콘텐츠 검증 실패: N건`과 `[규칙 번호] 파일: 내용` 줄 |
| YAML 문법 오류 | 영어 | `YAML Exception` 또는 `Psych::SyntaxError`, `line … column …` |

메시지 아래에 `from C:/Ruby33-x64/...`처럼 길게 이어지는 줄은 프로그램 내부 위치라서 **읽지 않아도 됩니다.** 맨 위의 메시지만 봅니다.

### 10.1 콘텐츠 검증 오류

실제 출력 예(군포점 파일에서 `hours`를 `hour`로, `order: 1`을 `order: "1"`로, `site.yml`의 전화를 따옴표 없이 `phone: 0311234567`로 쓴 경우):

```text
         콘텐츠 검증 경고: [규칙 8] _data/site.yml: talktalk_icon 파일 /assets/images/common/talktalk.png이 없습니다 — 공식 아이콘 대신 임시 "톡톡" 버튼이 표시됩니다
         콘텐츠 검증 실패: 3건 — 아래 내용을 고친 뒤 다시 빌드하세요
                    - [규칙 2] _branches/gunpo.md: 알 수 없는 키 "hour" — 오타인지 확인하세요(예: hour → hours). 쓸 수 있는 키: title, short, description, order, region, thumbnail, hero_image, image, address, map_url, hours, transport, plans, facilities, gallery
                    - [규칙 3] _branches/gunpo.md: order는 따옴표 없는 정수여야 합니다 — 현재 "1"(문자열). 예: order: 1
                    - [규칙 8] _data/site.yml: phone: 문자열이어야 하는데 숫자(52771191)로 읽혔습니다 — 값을 따옴표로 감싸세요(예: phone: "…"). 따옴표가 없으면 0으로 시작하는 숫자는 다른 수(8진수)로 바뀌어 읽힙니다
             ERROR: YOUR SITE COULD NOT BE BUILT:
                    ------------------------------------
                    콘텐츠 검증 실패 3건 (위 [규칙 N] 메시지 참고, 규칙 설명: docs/spec/officevalley-site.md §5)
```

읽는 법:

- 각 줄은 `[규칙 번호] 어느 파일: 무엇이 문제인지 — 어떻게 고치는지` 순서입니다. 규칙 번호의 뜻은 [16절](#16-부록-검증-규칙-번호표).
- **위반을 한 번에 모두 모아서** 보여 줍니다. 목록을 위에서부터 모두 고친 뒤 다시 빌드합니다.
- `콘텐츠 검증 경고:` 줄은 **경고**이고 빌드를 막지 않습니다(위 예의 아이콘 없음, 표 칸 수, 300KB 넘는 이미지).
- 검증은 두 단계로 돕니다. 데이터 검사(규칙 0~10)를 통과한 뒤에야 완성된 페이지 검사(규칙 11 제목·설명 중복, 규칙 12 본문 링크)가 돌기 때문에, **고치고 다시 빌드하면 새 오류가 나올 수 있습니다.** 이상한 것이 아니니 같은 방법으로 고칩니다.
- `목록[2]`처럼 나오는 번호는 1부터 셉니다(`plans[2]` = 두 번째 플랜).

### 10.2 자주 나오는 오류

| 메시지에 보이는 말 | 원인 | 고치는 법 |
|---|---|---|
| `알 수 없는 키 "…" — 오타인지 확인하세요` | 키 이름 오타 또는 쓸 수 없는 키 | 메시지의 "쓸 수 있는 키" 중 하나로 고침 |
| `…로 읽혔습니다 — 값을 따옴표로 감싸세요` | 숫자·날짜·참거짓으로 읽힌 글자 값 | 값을 `"…"`로 감쌈 |
| `order는 따옴표 없는 정수여야 합니다` / `order 값 …이(가) 중복됩니다` | `order` 형식·중복 | `order: 4`처럼 따옴표 없이, 지점마다 다른 수 |
| `비어 있으면 안 됩니다(필수 항목)` / `1개 이상 있어야 합니다` | 필수 값 누락 | 값 채움 |
| `파일이 없습니다 "…"` (+ `대소문자가 다른 파일 …이 있습니다`) | 사진 경로 오타, 확장자 불일치, 대소문자 차이 | 경로를 실제 파일 이름과 똑같이 |
| `이미지 경로는 /assets/images/로 시작해야 합니다` / `확장자는 … 중 하나여야 합니다(소문자)` | 경로 위치·확장자 | [5절](#5-사진-바꾸기추가하기) |
| `이미지가 너무 큽니다(…KB)` | 500KB 초과 | 사진을 줄이고 압축 |
| `image: 값이 비어 있습니다` | 지점의 `image:` 값만 지움 | `image` 줄을 통째로 지움 |
| `map_url은 https://map.naver.com/… 또는 https://naver.me/…` / `한글 등 영문 외 문자` | 지도 주소 형식 | 네이버 지도의 공유 주소나, 브라우저 주소창에서 복사한 `%`로 인코딩된 주소를 그대로 붙여 넣음 |
| `talktalk_url은 네이버가 준 상담 링크(https://talk.naver.com/…)를` | 톡톡 주소 형식 | [7절](#톡톡-주소-talktalk_url) |
| `require_talktalk: true인데 talktalk_url이 비어 있습니다` | 톡톡 주소를 지움 | 주소를 되살리거나, 일부러 끄는 것이면 [7절](#require_talktalk) |
| `본문에 쓸 수 없는 문법이 있습니다` (규칙 9) | 본문의 HTML·`{:`·`&#` 등 | [6절](#6-지점-소개-본문-쓰기) |
| `[규칙 12]` 본문 링크 | 허용되지 않는 링크 주소 | [6절 링크](#링크) |
| `description 값이 서로 같습니다` / `title 값이 서로 같습니다` (규칙 11) | 두 페이지의 설명·제목이 같음(지점끼리, 또는 지점과 메인·404) | 메시지에 나온 페이지마다 다른 `description`·`title` |
| `파일 이름은 영문 소문자·숫자·하이픈과 .md 확장자만` / `예약된 이름` / `하위 폴더는 쓸 수 없습니다` | 지점 파일 이름·위치 | [8절](#8-지점-추가삭제) |
| `front matter(맨 위의 --- 로 둘러싼 정보 블록)가 없습니다` | 지점 파일 맨 위 `---` 누락 | 맨 위에 `---`, 정보, `---` |
| `front matter가 없는 HTML 파일입니다` | 루트에 정보 블록 없는 `.html` 추가 | [13절](#13-검색-엔진-소유-확인-파일-추가) 이름 규칙에 맞춤 |
| `파일 맨 앞에 UTF-8 BOM이 있습니다` | BOM | [10.4절](#104-bom-오류와-저장-방법) |

### 10.3 YAML 문법 오류 (영문 메시지)

따옴표 없는 값에 `: `가 들어가는 등 YAML 문법이 틀리면, 콘텐츠 검증보다 먼저 Jekyll이 **영어 메시지**로 빌드를 멈춥니다.

지점 파일의 예(`region: 경기: 군포시`로 쓴 경우, 실제 출력):

```text
      Generating...
             Error: YAML Exception reading …/_branches/gunpo.md: (<unknown>): mapping values are not allowed in this context at line 6 column 11
```

데이터 파일의 예(`_data/home.yml`에서 `title: 필요한 만큼: 바로 시작하는 오피스`로 쓴 경우, 실제 출력의 마지막 줄):

```text
…/psych/parser.rb:62:in `_native_parse': (…/_data/home.yml): mapping values are not allowed in this context at line 3 column 16 (Psych::SyntaxError)
```

읽는 법:

- **어느 파일:** `reading …` 뒤 또는 괄호 안의 경로.
- **어디서:** `line 6 column 11` = 파일의 **6번째 줄, 11번째 글자** 근처(위 두 예에서 모두 두 번째 `:`의 위치였습니다). 다만 오류에 따라 문제가 *시작된* 곳(닫히지 않은 따옴표의 시작, 묶음의 첫 줄)을 가리키기도 하므로, 그 줄과 앞뒤 몇 줄을 함께 봅니다.
- **무엇이:** 자주 보는 영어 문구
  - `mapping values are not allowed in this context` — 따옴표 없는 값 안에 `: `가 있음, 또는 줄의 들여쓰기가 윗줄보다 깊어짐 → 값을 `"…"`로 감싸거나 들여쓰기를 맞춤.
  - `did not find expected key while parsing a block mapping` — 들여쓰기가 윗줄들과 어긋남(공백 수가 다름).
  - `did not find expected '-' indicator` — 목록(`- `) 안 항목의 들여쓰기가 어긋남.
  - `found unexpected end of stream while scanning a quoted scalar` — 따옴표를 열고 닫지 않음(가리키는 위치가 여는 따옴표).
  - `found character that cannot start any token` / `found a tab character` — 탭 문자가 있음 → 공백으로 바꿈.
- 데이터 파일 오류는 맨 위가 아니라 **출력의 마지막 줄 근처**에 나올 수 있습니다. `Psych::SyntaxError`가 있는 줄을 찾습니다.

### 10.4 BOM 오류와 저장 방법

`파일 맨 앞에 UTF-8 BOM이 있습니다 — 편집기에서 "BOM 없는 UTF-8"로 저장하세요`가 나오면, 편집기가 파일 맨 앞에 보이지 않는 표시(BOM)를 넣은 것입니다. 이런 파일은 front matter가 없는 파일로 잘못 인식됩니다.

- **VS Code:** 오른쪽 아래 상태 표시줄의 `UTF-8 with BOM`을 누름 → "인코딩하여 저장(Save with Encoding)" → `UTF-8` 선택.
- **메모장(Windows 11):** "다른 이름으로 저장" → 인코딩 `UTF-8`(`UTF-8(BOM)`이 아님) 선택.
- github.com 웹 편집기는 BOM을 넣지 않습니다.

---

## 11. 배포 결과 확인 (CI)

push하고 2~3분 뒤 결과를 확인합니다.

**`gh`(GitHub 명령줄 도구)가 있는 PC — 저장소 폴더의 Git Bash에서:**

```bash
bash scripts/ci-status.sh
```

- 방금 push한 커밋(현재 브랜치)의 실행을 찾아 끝날 때까지 기다린 뒤 job별 결과를 보여 줍니다. `master`라면 `build: success`, `deploy: success`가 나와야 사이트에 반영된 것입니다.
- 이 스크립트는 **내 PC 작업 폴더의 마지막 커밋**(`git rev-parse HEAD`)을 기준으로 실행을 찾습니다. **github.com 웹 편집기로 고쳤다면** 내 PC에는 그 커밋이 아직 없어서, 이미 끝난 예전 커밋의 결과(`success`)가 나올 수 있습니다. 이때는 먼저 웹에서 만든 커밋을 받아 온 뒤 실행하거나, 아래 **Actions** 탭에서 내 커밋 메시지가 있는 실행을 직접 확인합니다.
  ```bash
  git switch master && git pull --ff-only
  bash scripts/ci-status.sh
  ```
- 실패하면 실패한 단계의 로그를 출력하고 종료 코드 1로 끝납니다. 로그에서 [10절](#10-오류-메시지-읽는-법)의 메시지를 찾습니다.
- 이 스크립트는 내용을 터미널에 붙여 넣지 말고 **반드시 `bash scripts/ci-status.sh`로 실행**합니다(붙여 넣으면 실패 시 터미널 창이 닫힐 수 있음).

**`gh`가 없을 때:** GitHub 저장소 페이지의 **Actions** 탭 → 워크플로 `pages` → 내 커밋 메시지가 있는 실행을 엽니다. 초록 체크는 성공, 빨간 X는 실패입니다. 실패한 job → 빨간 단계를 펼치면 로그가 보입니다.

- 짧은 간격으로 여러 번 push하면 중간 커밋의 실행이 `cancelled`(회색)로 끝날 수 있습니다. **실패가 아닙니다.** 가장 최근 커밋의 실행 결과만 보면 됩니다.
- 실패해도 사이트는 직전 상태 그대로입니다. 원인을 고쳐 다시 push합니다.

---

## 12. 방문 분석 켜기

GA4(Google Analytics 4)와 네이버 애널리틱스를 넣을 자리가 준비되어 있고, 지금은 꺼져 있습니다.

1. **먼저 개인정보 고지를 결정합니다.** 분석 도구는 방문자 정보를 수집하므로, 개인정보처리방침에 알릴지(어디에 어떻게 둘지) 소유자가 먼저 정합니다. 이 사이트에는 아직 개인정보처리방침 페이지가 없습니다.
2. 발급받은 ID를 `_data/site.yml`에 넣습니다.
   ```yaml
   analytics:
     ga4_id: "G-AB12CD34EF"        # GA4 측정 ID: G- + 영문 대문자·숫자
     naver_wcs_id: "s_1a2b3c4d"    # 네이버 애널리틱스 사이트 ID: 영문·숫자·_ 만
   ```
   - **실제 ID의 형식을 다시 확인합니다.** 위 형식과 다르면 빌드가 실패합니다. 실제 네이버 ID가 이 형식(영문·숫자·밑줄)에 맞지 않으면 ID를 고치지 말고 개발자에게 검증 규칙 조정을 요청합니다.
   - 하나만 써도 됩니다. 비워 두면 그 도구는 꺼집니다.
3. push 후 배포가 끝나면 **실제로 수신되는지** 확인합니다. 분석 코드는 **배포된 사이트에만** 들어가고 로컬 미리보기에는 나오지 않습니다.
   - GA4: GA4 관리 화면의 실시간 보고서, 또는 DebugView(Google Tag Assistant로 디버그 모드를 켠 뒤)에서 내 방문과 상담 버튼 클릭 이벤트 `talktalk_click`이 보이는지 확인합니다.
   - 네이버 애널리틱스: 실시간 분석 화면에서 내 방문이 잡히는지 확인합니다(네이버는 페이지 방문만 기록, 버튼 클릭 이벤트는 GA4만).
   - 각 서비스의 메뉴 위치는 바뀔 수 있으니 서비스 도움말을 따릅니다.

---

## 13. 검색 엔진 소유 확인 파일 추가

Google Search Console, 네이버 서치어드바이저가 주는 소유 확인용 HTML 파일(예: `google1234abcd.html`, `naver5678efgh.html`)은 **저장소 맨 위 폴더(루트)에 받은 그대로** 넣고 push합니다.

- 이름이 `google`이나 `naver`로 시작하고 `.html`로 끝나는 루트 파일은 어디서도 링크되지 않아도 링크 검사를 통과하고, `sitemap.xml`에도 들어가지 않습니다(`_config.yml`의 `unlinked_html` 설정: `google*.html`, `naver*.html`, `admin/`). 대소문자를 구분합니다(`Google….html`은 해당 안 됨).
- 이 규칙에 맞지 않는 이름의, 맨 위 정보 블록(front matter)이 없는 `.html` 파일은 빌드가 실패합니다. 다른 이름이 필요하면 개발자에게 `unlinked_html` 추가를 요청합니다(같은 경로의 `defaults` 항목도 함께 필요).
- HTML 파일 대신 `<meta>` 태그 방식을 고르면 템플릿 수정(개발자 변경)이 필요하므로, 가능하면 HTML 파일 방식을 씁니다.

---

## 14. 전용 도메인으로 옮기기

사이트 안의 링크·이미지 주소는 도메인 없이 `/`로 시작하는 경로(예: `/gunpo/`)라서 도메인을 바꿔도 그대로 동작합니다. 도메인이 들어가는 전체 주소는 검색·공유용 정보(검색용 대표 주소 canonical, 공유 주소·이미지 `og:url`·`og:image`·`twitter:image`, 구조화 데이터)와 `sitemap.xml`·`robots.txt`의 사이트맵 주소뿐이고, 모두 `_config.yml`의 `url`로 만들어지므로 5단계에서 `url`만 바꾸면 됩니다. 아래 **순서대로** 합니다(자세한 화면 안내는 GitHub 문서: [Configuring a custom domain for your GitHub Pages site](https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site)).

1. **GitHub 계정에서 도메인 소유 확인:** GitHub 개인 설정 → Pages → 도메인 추가 → 안내된 TXT 레코드를 DNS에 넣고 확인(Verify). 남이 내 도메인을 가로채는 것을 막습니다.
2. **DNS 설정:** 도메인 업체의 DNS 관리 화면에서 GitHub 문서가 안내하는 레코드를 넣습니다(`www` 같은 하위 도메인은 `CNAME` → `cakel.github.io`, 루트 도메인은 GitHub 문서에 나온 `A`/`AAAA` 주소). 값은 이 문서에 적지 않습니다. 바뀔 수 있으니 그때 GitHub 문서에서 확인합니다.
3. **저장소 Pages 설정에 Custom domain 등록:** 저장소 → Settings → Pages → Custom domain에 도메인 입력 → Save → DNS 확인이 통과할 때까지 기다립니다.
   - 이 사이트는 GitHub Actions로 배포하므로 **저장소에 `CNAME` 파일을 넣어도 무시됩니다.** 반드시 이 설정 화면에서 등록합니다.
4. **HTTPS 강제:** 같은 화면에서 인증서 발급이 끝나면 **Enforce HTTPS**를 켭니다(발급까지 시간이 걸릴 수 있음).
5. **`_config.yml`의 `url` 변경:** `url: https://새도메인` (끝에 `/`나 하위 경로를 붙이지 않음). `baseurl`은 계속 `""`. 커밋·push하면 검색용 대표 주소(canonical)·공유 이미지 주소가 새 도메인으로 바뀝니다.
6. **확인:**
   - 새 도메인으로 모든 페이지가 열리는지, `http://`가 `https://`로 넘어가는지 봅니다.
   - 롤백 스크립트가 확인에 쓰는 주소가 새 도메인을 가리키는지 확인합니다. 아래 명령이 `https://새도메인/`을 출력해야 합니다.
     ```bash
     gh api repos/cakel/cakel.github.io/pages --jq .html_url
     ```

---

## 15. 되돌리기 (롤백)

![배포 후 문제가 생겼을 때: ① 개별 변경 되돌리기 — 커밋 찾기, git revert, push, ci-status.sh로 확인 / ② 전환 롤백(비상용) — master가 체크아웃된 작업 폴더에서 bash scripts/rollback-todo.sh, 1단계 git, 2단계 Pages 설정, 중간 실패 시 같은 명령 재실행(단, git commit 단계 실패는 먼저 정리 후 재실행)](images/rollback.svg)

### 15.1 개별 변경 되돌리기 (보통 이것)

공개된 사이트에 문제가 생기면, 문제를 만든 커밋 하나를 취소하는 새 커밋을 만들어 push합니다. `master`를 체크아웃할 수 있는 작업 폴더에서 실행합니다([15.2절 "실행 위치"](#152-전환-롤백--새-사이트-전체를-예전-to-do-사이트로-비상용)와 같음).

```bash
git switch master && git pull --ff-only
git log --oneline -10            # 문제를 만든 커밋 찾기
git revert --no-edit <커밋>      # merge 커밋이면: git revert --no-edit -m 1 <커밋>
git push origin master
bash scripts/ci-status.sh        # build·deploy 성공 확인
```

- **성능이 나빠졌을 때도 같은 방법이 기본입니다.** 개발자 변경 후 배포된 사이트의 Lighthouse 점수(성능 90, 접근성 95, SEO 95, 권장사항 90 미만)가 기준보다 떨어지면 그 변경을 `git revert`합니다. 콘텐츠 변경으로 느려졌다면 큰 사진을 줄이는 것부터 확인합니다.

### 15.2 전환 롤백 — 새 사이트 전체를 예전 To-Do 사이트로 (비상용)

새 사이트 자체를 걷어내고 이전 To-Do 사이트로 돌아가야 할 때만 씁니다. 스크립트가 두 단계로 진행합니다.

1. **1단계(git):** `master`에 To-Do 사이트 파일(태그 `todo-site-final` 시점)과 `.nojekyll`을 커밋해 push합니다. `docs/`, `.gitignore`, 스크립트 자신은 남깁니다. 워크플로 파일이 사라지므로 Actions는 돌지 않습니다.
2. **2단계(Pages 설정):** Pages를 legacy(브랜치에서 바로 공개) 방식으로 바꾸고 빌드를 요청한 뒤, 빌드 완료(최대 5분)와 사이트 변경(최대 12분, CDN 캐시 때문)을 기다려 확인합니다.

**실행 전 확인 (사전 조건)**

- **실행 위치:** `master`가 체크아웃된 원본 작업 폴더, 또는 새로 받은 clone에서 실행합니다. 다른 워크트리(`git worktree`로 만든 추가 작업 폴더)에서 실행하면 `git switch master`가 `fatal: 'master' is already used by worktree at ...`로 실패합니다(손상은 없음). `git worktree list`에서 `[master]`가 붙은 경로가 실행 위치입니다.
- **git 사용자 이름·이메일:** 아래 두 명령이 모두 값을 출력해야 합니다. 비어 있으면 `git config user.name "이름"`, `git config user.email "메일"`로 설정합니다.
  ```bash
  git config user.name
  git config user.email
  ```
- **작업 트리가 깨끗해야 합니다**(커밋하지 않은 변경이 없음). 있으면 커밋하거나 치웁니다.
- **태그:** `todo-site-final` 태그가 있어야 합니다. 없다고 나오면 `git fetch origin --tags` 후 다시 실행합니다.
- `gh`가 로그인되어 있어야 합니다(2단계).
- 사이트 확인에 쓰는 주소는 스크립트가 Pages API(`html_url`)에서 받아 옵니다. 전용 도메인으로 옮긴 뒤라면 [14절 6단계](#14-전용-도메인으로-옮기기)의 `gh api repos/cakel/cakel.github.io/pages --jq .html_url`이 새 도메인을 출력하는지 미리 확인합니다.

**실행**

```bash
bash scripts/rollback-todo.sh
```

- 중간에 실패하면 메시지대로 원인을 고친 뒤 **같은 명령을 다시 실행**합니다. 끝난 git 단계는 건너뛰고 이어서 진행합니다. 예: push가 거부됨, Pages 설정·빌드 오류, 사이트 확인 시간 초과.
- **예외 — `git commit` 단계에서 실패한 경우:** 사용자 이름·이메일 미설정(`Author identity unknown`), commit hook 실패 등. 이때는 이미 `rollback/todo-site-<시각>` 브랜치로 옮겨 가 변경이 스테이징된 상태라, 그냥 다시 실행하면 "작업 트리에 변경이 있음"으로 멈춥니다. 원인을 고친 뒤 같은 작업 폴더에서 아래처럼 정리하고 다시 실행합니다(브랜치 이름은 `git branch`로 확인).
  ```bash
  git reset --hard; git switch master; git branch -D rollback/todo-site-<시각>
  bash scripts/rollback-todo.sh
  ```
- 롤백 직후 알아 둘 점: `.nojekyll` 때문에 `docs/` 안의 문서(이 가이드 포함)가 사이트 주소로도 원문 그대로 열릴 수 있습니다. 저장소가 public이라 내용은 이미 공개된 상태입니다.

### 15.3 롤백 후 새 사이트로 다시 전환

순서를 반대로 합니다(먼저 설정, 그다음 소스).

1. Pages를 Actions 방식으로 바꿉니다.
   ```bash
   gh api -X PUT repos/cakel/cakel.github.io/pages -f build_type=workflow
   # 422 오류가 나면:
   gh api -X PUT repos/cakel/cakel.github.io/pages -f build_type=workflow -f "source[branch]=master" -f "source[path]=/"
   ```
   그다음 배포 환경의 브랜치 제한을 확인합니다: `gh api repos/cakel/cakel.github.io/environments/github-pages --jq .deployment_branch_policy`. `null`이면 제한 없음. `custom_branch_policies: true`이면 `gh api repos/cakel/cakel.github.io/environments/github-pages/deployment-branch-policies`에 `master`가 있어야 합니다.
2. 롤백 커밋을 찾아 되돌리고 push합니다. [15.2절 "실행 위치"](#152-전환-롤백--새-사이트-전체를-예전-to-do-사이트로-비상용)와 같은 작업 폴더에서, 먼저 `master`로 옮겨 최신 상태로 받습니다(롤백 커밋은 롤백을 실행한 폴더에서 만들어져 원격 `master`에 push되어 있으므로, 다른 폴더·오래된 `master`에는 없을 수 있습니다). 아래 `git log` 명령이 아무것도 출력하지 않으면 되돌리지 말고 브랜치와 `git pull` 결과를 다시 확인합니다.
   ```bash
   git switch master && git pull --ff-only
   git log --grep '^롤백: To-Do 사이트 복원' --format=%H -n 1
   git revert --no-edit <위에서 나온 커밋>
   git push origin master
   ```
3. `bash scripts/ci-status.sh`로 deploy 성공을 확인하고, HTTPS 강제가 켜져 있는지 확인합니다.
   ```bash
   gh api repos/cakel/cakel.github.io/pages --jq .https_enforced    # true여야 함
   # false면: gh api -X PUT repos/cakel/cakel.github.io/pages -F https_enforced=true
   ```

---

## 16. 부록: 검증 규칙 번호표

오류 메시지의 `[규칙 N]`이 무엇을 검사하는지 한 줄씩 적었습니다. 자세한 정의는 [스펙 §5 콘텐츠 검증 규칙](spec/officevalley-site.md#콘텐츠-검증-규칙-_pluginsvalidate_contentrb)에 있습니다.

| 규칙 | 검사 대상 |
|---|---|
| 0 | `_config.yml`: `title`·`tagline`·`description` 필수, `baseurl` 빈 값, 배포 빌드의 `url` 형식(`https://도메인`, 끝 `/` 없음), `unlinked_html` 형식 |
| 1 | `_branches/` 폴더: 파일 이름(슬러그) 형식·예약어, 하위 폴더 금지, front matter 있음, BOM 없음, 지점 1개 이상 |
| 2 | 지점 필수 글자 항목(`title`·`short`·`description`·`region`·`address`), 알 수 없는 키 |
| 3 | 지점 `order`: 따옴표 없는 정수, 중복 없음 |
| 4 | 지점 목록 항목: `plans`·`gallery`(1개 이상), `facilities`, `transport`, `hours` |
| 5 | 이미지 경로: `/assets/images/`로 시작, 허용 확장자, 실제 파일(대소문자까지) 존재 |
| 6 | 지점 `map_url`: 네이버 지도 `https://` 주소 |
| 7 | `_data/home.yml`: 키 이름, 필수 값, `features` 1~6개 |
| 8 | `_data/site.yml`: 키 이름, 톡톡 주소·아이콘·크기, 전화, 분석 ID 형식, `require_talktalk` |
| 9 | 지점 본문: 순수 Markdown만(HTML·`{:`·`&#` 등 금지), 표 10칸 초과 경고 |
| 10 | 필수 파일(`og.png`·`favicon.svg`·제목 폰트), 이미지 500KB 이하(300KB 초과 경고), front matter 없는 `.html` 금지 |
| 11 | 완성된 모든 페이지: `<title>`·설명이 있고 페이지끼리 서로 다름 |
| 12 | 완성된 지점 본문의 링크 주소: `http(s):`·`mailto:`·`tel:`·`/`·`#`로 시작 |
