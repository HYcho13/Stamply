"""웹 시안(design/stamply-prototype5.html)에 들어 있는 이미지·데이터를 Flutter asset으로 꺼낸다.

사용: python -I tool/extract_prototype_assets.py design/stamply-prototype5.html assets

만드는 것
- assets/world/world.json : 점 세계지도(cols, rows, countries[[코드, 이름]], dots[[행, 열, 나라 번호]])
- assets/flags/XX.webp    : 국기(flag-icons, MIT)
- assets/stamps/XX.svg    : 나라별 기본 우표 그림(SVG 원본, PNG 변환은 tool/rasterize_stamps.ps1)
- assets/covers/<id>.webp, <id>_tab.webp : 여권 커버, 스냅 탭 그림
"""
import base64
import json
import os
import re
import sys
import urllib.parse


def main(src, out):
    t = open(src, encoding="utf-8").read()
    js = re.findall(r"<script[^>]*>(.*?)</script>", t, flags=re.S)[1]
    dec = json.JSONDecoder()

    def obj(name):
        i = js.find("const " + name + "=") + len("const " + name + "=")
        return dec.raw_decode(js[i:])[0]

    os.makedirs(f"{out}/world", exist_ok=True)
    world = obj("WORLD")
    with open(f"{out}/world/world.json", "w", encoding="utf-8") as f:
        json.dump(world, f, ensure_ascii=False, separators=(",", ":"))

    os.makedirs(f"{out}/flags", exist_ok=True)
    for code, uri in obj("FLAGS").items():
        head, data = uri.split(",", 1)
        ext = "webp" if "webp" in head else "png"
        open(f"{out}/flags/{code}.{ext}", "wb").write(base64.b64decode(data))

    # SVG 원본은 tool/stamps_svg에 두고, 앱에는 tool/rasterize_stamps.ps1로 만든 PNG만 넣는다
    svg_dir = os.path.join(os.path.dirname(__file__), "stamps_svg")
    os.makedirs(svg_dir, exist_ok=True)
    for code, uri in obj("STAMP_ART").items():
        svg = urllib.parse.unquote(uri.split(",", 1)[1])
        open(f"{svg_dir}/{code}.svg", "w", encoding="utf-8").write(svg)

    os.makedirs(f"{out}/covers", exist_ok=True)
    pat = r'\.pp-cov\.pp3\[data-id="(\w+)"\]( \.pp-tab b)?\{background-image:url\(data:image/(\w+);base64,([A-Za-z0-9+/=]+)\)'
    for m in re.finditer(pat, t):
        name = m.group(1) + ("_tab" if m.group(2) else "")
        open(f"{out}/covers/{name}.{m.group(3)}", "wb").write(base64.b64decode(m.group(4)))

    print("countries", len(world["countries"]), "dots", len(world["dots"]))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
