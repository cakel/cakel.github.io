"""메인 공유 미리보기 그림(assets/images/common/og.png, 1200×630) 만들기.

카카오톡·메신저에 메인 주소를 붙였을 때 보이는 그림이다(_config.yml defaults의 image).
지점 이름이 그림 안에 글자로 들어 있으므로, 지점을 추가·삭제하면 이 스크립트로 다시 만든다.
2026-12-10: T6에서 만든 그림의 "(임시)" 배지를 빼고, 같은 디자인으로 다시 만들 수 있게 저장소에 넣었다.

사용(저장소 루트에서, Pillow·fonttools·brotli 필요: python -m pip install pillow fonttools brotli):
  python -X utf8 scripts/build-og-image.py "군포 · 평택 · 화성병점"
글꼴은 제목 폰트 assets/fonts/OVHeading-Bold.woff2(Gmarket Sans Bold 서브셋)를 쓴다. 이 서브셋에 없는 글자를 넣으면
그 글자가 빈 네모로 나오므로, 결과 그림을 열어 확인한다.
"""
import io
import sys
from pathlib import Path

from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFont

W, H = 1200, 630
STOPS = [(0.0, (0x0B, 0x2F, 0x8A)), (0.55, (0x1F, 0x5E, 0xFF)), (1.0, (0x4F, 0xD1, 0xFF))]


def grad(t):
    for (t0, c0), (t1, c1) in zip(STOPS, STOPS[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0)
            return tuple(round(a + (b - a) * k) for a, b in zip(c0, c1))
    return STOPS[-1][1]


def heading_font(size):
    f = TTFont("assets/fonts/OVHeading-Bold.woff2")
    f.flavor = None
    buf = io.BytesIO()
    f.save(buf)
    buf.seek(0)
    return ImageFont.truetype(buf, size)


def main():
    branches = sys.argv[1] if len(sys.argv) > 1 else "군포 · 평택 · 화성병점"
    img = Image.new("RGB", (W, H))
    px = img.load()
    assert px is not None
    for y in range(H):
        for x in range(W):
            px[x, y] = grad((x / W + y / H) / 2)  # 왼쪽 위 → 오른쪽 아래 (CSS linear-gradient 135deg와 같은 방향)
    d = ImageDraw.Draw(img, "RGBA")
    # 분위기용 건물 막대·원 (메인 히어로와 같은 모티프)
    for i, (x, h) in enumerate([(70, 150), (190, 210), (310, 120), (790, 170), (910, 220), (1030, 140)]):
        d.rounded_rectangle([x, H - 40 - h, x + 90, H - 40], 10, fill=(255, 255, 255, [20, 30, 41][i % 3]))
    d.ellipse([990, 30, 1190, 230], fill=(0x4F, 0xD1, 0xFF, 80))
    d.rectangle([0, H - 40, W, H], fill=(0, 0, 0, 30))

    cx = W // 2
    # 글자는 가운데 정사각형(285~915)에 들어가게: 메신저가 정사각형으로 잘라도 보인다
    d.text((cx, 225), "오피스 밸리", font=heading_font(120), fill=(255, 255, 255, 255), anchor="mm")
    d.text((cx, 335), "경기 남부 공유오피스", font=heading_font(46), fill=(255, 255, 255, 255), anchor="mm")
    d.text((cx, 410), branches, font=heading_font(34), fill=(255, 255, 255, 220), anchor="mm")

    out = Path("assets/images/common/og.png")
    img.save(out, "PNG", optimize=True)
    print(out, img.size, out.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
