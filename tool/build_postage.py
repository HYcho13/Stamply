"""우표 원본(740x1000 PNG 또는 444x600 WebP, 테두리·글자 없음)을 앱용 우표로 만든다.

    python tool/build_postage.py <원본 폴더> [키 ...]

결과는 assets/marks/postage/KEY.webp (430x560, 투명 톱니가 있는 흰 종이 + 그림 + 이름 띠).
틀(흰 여백, 그림 칸, 이름 띠, 톱니)은 지금 앱에 있는 우표와 같은 자리에 둔다.
이름 띠에는 manifest.json의 name.en을 대문자로 쓰고, 도시면 아래에 나라 이름을 작게 쓴다.
`KEY@2`처럼 번호가 붙은 안은 같은 이름으로 만든다(어느 것을 쓸지는 manifest/variants에서 고른다).
"""
from pathlib import Path
import json, sys
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/marks/postage"
W, H = 430, 560
ART = (29, 29, 401, 450)      # 그림 칸 [왼, 위, 오른, 아래)
BAND = (29, 450, 401, 530)    # 이름 띠
CREAM = (255, 248, 237)
INK = (22, 38, 46)
SUB = (78, 94, 102)
TOP_BIAS = .3                 # 세로로 넘치는 부분을 위에서 이만큼, 나머지는 아래에서 자른다
S = 4                         # 글자는 크게 그려 줄인다
def _font(*paths):
    return next((p for p in paths if Path(p).exists()), paths[-1])


# 이번 우표는 Inter로 썼다. 윈도에서는 Inter가 없으면 맑은 고딕 굵게로 대신한다.
FONT = _font("/usr/share/fonts/opentype/inter/Inter-SemiBold.otf", "C:/Windows/Fonts/Inter-SemiBold.otf", "C:/Windows/Fonts/malgunbd.ttf")
FONT_SUB = _font("/usr/share/fonts/opentype/inter/Inter-Medium.otf", "C:/Windows/Fonts/Inter-Medium.otf", "C:/Windows/Fonts/malgun.ttf")


def perforation():
    """톱니 구멍(알파). 모든 우표가 같은 틀이라 바뀌지 않는 우표(AT)의 알파를 그대로 쓴다."""
    return Image.open(OUT / "AT.webp").getchannel("A")


def tracked(draw, cx, y, text, font, fill, track):
    widths = [draw.textlength(ch, font=font) for ch in text]
    total = sum(widths) + track * (len(text) - 1)
    x = cx - total / 2
    for ch, w in zip(text, widths):
        draw.text((x, y), ch, font=font, fill=fill, anchor="ls")
        x += w + track


def fit_font(draw, text, path, size, track, max_w):
    while size > 6:
        f = ImageFont.truetype(path, size)
        if sum(draw.textlength(c, font=f) for c in text) + track * (len(text) - 1) <= max_w:
            return f
        size -= 1
    return ImageFont.truetype(path, size)


def build(src: Path, title: str, subtitle: str | None, mask: Image.Image) -> Image.Image:
    art = Image.open(src).convert("RGB")
    aw, ah = ART[2] - ART[0], ART[3] - ART[1]
    scale = max(aw / art.width, ah / art.height)
    rw, rh = round(art.width * scale), round(art.height * scale)
    art = art.resize((rw, rh), Image.Resampling.LANCZOS)
    ox, oy = (rw - aw) // 2, round((rh - ah) * TOP_BIAS)
    art = art.crop((ox, oy, ox + aw, oy + ah))

    big = Image.new("RGB", (W * S, H * S), "white")
    d = ImageDraw.Draw(big)
    d.rectangle([v * S for v in BAND], fill=CREAM)
    cx = (BAND[0] + BAND[2]) / 2 * S
    maxw = (BAND[2] - BAND[0] - 36) * S
    t = title.upper()
    f = fit_font(d, t, FONT, 22 * S, 2.2 * S, maxw)
    tracked(d, cx, 486.5 * S, t, f, INK, 2.2 * S)
    if subtitle:
        st = subtitle.upper()
        fs = fit_font(d, st, FONT_SUB, round(8.4 * S), 1.3 * S, maxw)
        tracked(d, cx, 510.5 * S, st, fs, SUB, 1.3 * S)
    img = big.resize((W, H), Image.Resampling.LANCZOS)
    img.paste(art, ART[:2])
    img = img.convert("RGBA")
    img.putalpha(mask)
    return img


def country_en(man, cc):
    """도시 우표 아래 줄의 나라 이름. 도장 목록에 나라가 없으면 lib/services/world.dart의 영어 이름."""
    if cc in man["countries"]:
        return man["countries"][cc]["name"]["en"]
    import re
    src = (ROOT / "lib/services/world.dart").read_text(encoding="utf-8")
    m = re.search(r"'%s': '([^']*)'" % cc, src)
    return m.group(1) if m else cc


def main():
    src_dir = Path(sys.argv[1])
    only = set(sys.argv[2:])
    man = json.loads((ROOT / "assets/marks/manifest.json").read_text(encoding="utf-8"))
    mask = perforation()
    done = []
    for p in sorted(src_dir.iterdir()):
        if p.suffix.lower() not in (".png", ".webp"):
            continue
        key = p.stem
        if p.suffix.lower() == ".webp" and (src_dir / (key + ".png")).exists():
            continue  # 큰 원본이 있으면 그것을 쓴다
        if only and key not in only:
            continue
        base = key.split("@")[0]
        cc = base.split("-")[0]
        e = man["cities"].get(base) or man["countries"].get(base)
        if e is None:
            print("manifest에 없음:", base)
            continue
        sub = country_en(man, cc) if base in man["cities"] else None
        build(p, e["name"]["en"], sub, mask).save(OUT / (key + ".webp"), "WEBP", quality=86, method=6)
        done.append(key)
    print(len(done), "장:", " ".join(done))


if __name__ == "__main__":
    main()
