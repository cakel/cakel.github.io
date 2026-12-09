"""본문 폰트(OV Body) 만들기 — Pretendard Variable에서 사이트에 쓰는 글자만 남긴 셀프 호스팅 폰트.

왜: 2026-12-10 실사이트 Lighthouse에서 jsDelivr의 Pretendard dynamic-subset(글자 묶음 파일 14개를 따로 받음)이
받을 때마다 페이지 전체를 다시 배치해 성능이 78~85로 떨어졌다. 파일 하나로 미리 받으면 다시 배치가 거의 없다.

남기는 글자(파일 두 개로 나눔):
  - 기본 라틴(ASCII 0x20~0x7E)과 자주 쓰는 문장 부호·기호
  - KS X 1001 한글 2,350자(자주 쓰는 한글 전부) — 지점 정보를 고쳐 새 글자가 생겨도 대부분 이 폰트로 보인다
  - 빌드된 사이트(_site)의 HTML 글자와 속성(alt·aria-label·title·content), assets/js/main.js의 글자
    (2,350자 밖의 드문 한글이나 한자가 사이트에 들어가면 여기서 함께 들어간다)
  이 폰트에 없는 글자는 브라우저가 시스템 글꼴로 대신 그린다(깨지지 않음). 그런 글자가 생기면 이 스크립트를 다시 돌린다.

굵기: 사이트는 400·600·700만 쓰므로 가변 축(wght)을 400~700으로 줄인다.
이름: Pretendard 라이선스(SIL OFL 1.1)의 예약 폰트 이름 "Pretendard" 때문에 고친 폰트는 "OV Body"로 이름을 바꾼다.
      라이선스 원문은 assets/fonts/OFL-Pretendard.txt.

사용(저장소 루트에서, fonttools·brotli 필요: python -m pip install fonttools brotli):
  1) JEKYLL_ENV=production bundle exec jekyll build      # _site를 먼저 만든다
  2) 원본 받기(v1.3.9 고정):
     curl -L -o PretendardVariable.woff2 https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/packages/pretendard/dist/web/variable/woff2/PretendardVariable.woff2
  3) python -X utf8 scripts/build-body-font.py PretendardVariable.woff2 _site assets/fonts/OVBody-Variable.woff2
     → OVBody-Variable.woff2(사이트에 쓰는 글자, preload)와 OVBody-Variable-ext.woff2(나머지 자주 쓰는 한글·기호, 필요할 때만)
  원본 woff2는 저장소에 넣지 않는다(2MB).
"""
import sys
from html.parser import HTMLParser
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

EXTRA = "·•–—…‘’“”«»‹›→←↑↓×÷±°※★☆○●◎□■△▲▽▼◇◆♡♥✓©®™€£¥₩%‰№℃㎡㎏㎞"
ATTRS = {"alt", "aria-label", "title", "content", "placeholder", "data-title"}


class TextCollector(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.chars = set()

    def handle_data(self, data):
        self.chars.update(data)

    def handle_starttag(self, tag, attrs):
        for k, v in attrs:
            if k in ATTRS and v:
                self.chars.update(v)


def ksx1001_hangul():
    out = []
    for hi in range(0xB0, 0xC9):
        for lo in range(0xA1, 0xFF):
            try:
                out.append(bytes([hi, lo]).decode("euc-kr"))
            except UnicodeDecodeError:
                pass
    return out


def collect(site_dir: Path, common_hangul: bool = True):
    chars = set(chr(c) for c in range(0x20, 0x7F))
    chars.update(EXTRA)
    if common_hangul:
        chars.update(ksx1001_hangul())
    for p in site_dir.rglob("*.html"):
        tc = TextCollector()
        tc.feed(p.read_text(encoding="utf-8"))
        chars.update(tc.chars)
    js = Path("assets/js/main.js")
    if js.exists():
        chars.update(js.read_text(encoding="utf-8"))
    return {c for c in chars if ord(c) >= 0x20}


def rename(font: TTFont, family: str):
    ps = family.replace(" ", "") + "-Variable"
    new = {1: family, 16: family, 4: family + " Variable", 6: ps, 3: ps + ";subset"}
    name = font["name"]
    for rec in list(name.names):
        if rec.nameID in new:
            name.setName(new[rec.nameID], rec.nameID, rec.platformID, rec.platEncID, rec.langID)


def build(src: Path, chars, out: Path):
    font = TTFont(src)
    font = instancer.instantiateVariableFont(font, {"wght": (400, 700)})
    opts = subset.Options()
    opts.flavor = "woff2"
    opts.layout_features = ["kern", "liga", "calt", "ccmp", "locl", "mark", "mkmk", "tnum", "case"]
    opts.name_IDs = ["*"]
    opts.name_languages = ["*"]
    opts.notdef_outline = True
    opts.hinting = False
    sub = subset.Subsetter(opts)
    sub.populate(unicodes=sorted(ord(c) for c in chars))
    sub.subset(font)
    rename(font, "OV Body")
    out.parent.mkdir(parents=True, exist_ok=True)
    font.flavor = "woff2"
    font.save(out)
    hangul = sum(1 for c in chars if 0xAC00 <= ord(c) <= 0xD7A3)
    print(f"{out}: {out.stat().st_size // 1024}KB, chars {len(chars)} (Hangul {hangul})")


def main():
    if len(sys.argv) != 4:
        print(__doc__)
        sys.exit(2)
    src, site_dir, out = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
    used = collect(site_dir, common_hangul=False)
    rest = (set(ksx1001_hangul()) | set(EXTRA)) - used
    # 1) 지금 사이트에 쓰는 글자만: 작아서 모든 페이지가 preload로 먼저 받는다
    build(src, used, out)
    # 2) 나머지 자주 쓰는 한글·기호: main.css의 두 번째 @font-face. 1)에 없는 글자를 페이지가 쓸 때만 브라우저가 받는다
    build(src, rest, out.with_name(out.stem + "-ext" + out.suffix))


if __name__ == "__main__":
    main()
