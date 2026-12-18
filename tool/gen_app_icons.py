"""앱 아이콘을 플랫폼 규격 크기로 만든다.

원본: assets/icon/app_icon.png (정사각형, 1024px 이상, 불투명)
사용: python3 tool/gen_app_icons.py

- iOS: AppIcon.appiconset의 모든 크기 (알파 없는 RGB)
- Android: 기존 방식 mipmap/ic_launcher.png (48dp)
          적응형 아이콘 mipmap/ic_launcher_foreground.png (108dp) + 배경색
"""
import json
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "icon", "app_icon.png")

# 적응형 아이콘에서 원본 이미지가 차지할 크기 (108dp 캔버스 중 몇 dp).
# 원본의 카드 묶음이 이미지 폭의 약 70%라서, 76dp면 카드가 약 53dp가 되어
# 원형 마스크(지름 72dp) 안에 모서리까지 들어온다.
ADAPTIVE_IMAGE_DP = 76

ANDROID_DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}


def edge_color(im):
    """테두리 픽셀 평균색 = 적응형 아이콘 배경색."""
    w, h = im.size
    px = [im.getpixel((x, y)) for x in range(0, w, 10) for y in (0, h - 1)]
    px += [im.getpixel((x, y)) for y in range(0, h, 10) for x in (0, w - 1)]
    return tuple(round(sum(c[i] for c in px) / len(px)) for i in range(3))


def resize(im, size):
    return im.resize((size, size), Image.LANCZOS)


def ios(im):
    folder = os.path.join(ROOT, "ios", "Runner", "Assets.xcassets", "AppIcon.appiconset")
    with open(os.path.join(folder, "Contents.json"), encoding="utf-8") as f:
        contents = json.load(f)
    for entry in contents["images"]:
        base = float(entry["size"].split("x")[0])
        scale = int(entry["scale"].rstrip("x"))
        px = round(base * scale)
        resize(im, px).save(os.path.join(folder, entry["filename"]))


def android(im, bg):
    res = os.path.join(ROOT, "android", "app", "src", "main", "res")
    for name, d in ANDROID_DENSITIES.items():
        folder = os.path.join(res, f"mipmap-{name}")
        os.makedirs(folder, exist_ok=True)
        resize(im, round(48 * d)).save(os.path.join(folder, "ic_launcher.png"))

        canvas_px = round(108 * d)
        image_px = round(ADAPTIVE_IMAGE_DP * d)
        fg = Image.new("RGB", (canvas_px, canvas_px), bg)
        off = (canvas_px - image_px) // 2
        fg.paste(resize(im, image_px), (off, off))
        fg.save(os.path.join(folder, "ic_launcher_foreground.png"))

    anydpi = os.path.join(res, "mipmap-anydpi-v26")
    os.makedirs(anydpi, exist_ok=True)
    with open(os.path.join(anydpi, "ic_launcher.xml"), "w", encoding="utf-8") as f:
        f.write(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
            '    <background android:drawable="@color/ic_launcher_background"/>\n'
            '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
            "</adaptive-icon>\n"
        )
    hex_bg = "#%02X%02X%02X" % bg
    with open(os.path.join(res, "values", "ic_launcher_background.xml"), "w", encoding="utf-8") as f:
        f.write(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            "<resources>\n"
            f'    <color name="ic_launcher_background">{hex_bg}</color>\n'
            "</resources>\n"
        )
    return hex_bg


def main():
    im = Image.open(SRC).convert("RGB")
    if im.size[0] != im.size[1] or im.size[0] < 1024:
        sys.exit(f"원본은 1024px 이상 정사각형이어야 해요: {im.size}")
    bg = edge_color(im)
    ios(im)
    hex_bg = android(im, bg)
    print(f"done. adaptive background {hex_bg}")


if __name__ == "__main__":
    main()
