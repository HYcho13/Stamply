"""시연용: 예시 여행(삿포로·제주)의 사진을 내 사진으로 바꾼다.

예시 사진은 assets/sample/ 에 있고 git에 올라가지 않는다(.gitignore). 그래서 이 스크립트로
바꿔도 커밋되지 않고, 이 컴퓨터에서 빌드한 앱에만 들어간다. 원래 사진은 한 번 백업해 두었다가
--restore 로 되돌린다.

사용:
  python tool/demo_photos.py --list            # 사진 칸 목록(어느 일정의 사진인지, 비율)
  python tool/demo_photos.py <내 사진 폴더>     # 바꾸기
  python tool/demo_photos.py --restore         # 원래 예시 사진으로 되돌리기

내 사진 폴더에서 칸 이름과 같은 파일(예: tower.jpg, pikachu.png)은 그 칸에 들어가고,
나머지 사진은 파일 이름 순서대로 남은 칸을 채운다. 사진은 칸의 비율에 맞게 가운데를 잘라
(긴 변 1600px) JPEG로 저장한다. 영상 칸(train, sushi)은 같은 이름의 .mp4 파일이 있을 때만 바꾼다.

바꾼 뒤 앱을 다시 빌드해야 한다(예: flutter build apk --release --dart-define-from-file=config/keys.json).
"""
import os
import re
import shutil
import sys

from PIL import Image, ImageOps

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAMPLE = os.path.join(ROOT, "assets", "sample")
BACKUP = os.path.join(SAMPLE, "_original")
DATA = os.path.join(ROOT, "lib", "state", "sample_data.dart")
PHOTO_EXT = (".jpg", ".jpeg", ".png", ".heic", ".webp")


def slots():
    """sample_data.dart에서 사진·영상 칸을 읽는다: (이름, 종류, 비율, 일정 문구)"""
    src = open(DATA, encoding="utf-8").read()
    out, seen, last = [], set(), ""
    for line in src.splitlines():
        m = re.search(r"it\('[^']*',\s*'[^']*',\s*'([^']*)'", line)
        if m:
            last = m.group(1)
        for kind, name, aspect in re.findall(r"_([pv])\('([a-z_0-9]+)',\s*([0-9./ ]+)\)", line):
            if name in seen:
                continue
            seen.add(name)
            a = aspect.strip()
            value = eval(a, {"__builtins__": {}}) if re.fullmatch(r"[0-9. /]+", a) else 1.0
            out.append((name, "video" if kind == "v" else "photo", float(value), last))
    return out


CREATED = os.path.join(BACKUP, "created.txt")


def backup_once(names):
    """처음 바꿀 때 원래 파일을 백업하고, 원래 없던 파일 이름은 created.txt에 적는다(되돌릴 때 지운다)"""
    if os.path.isdir(BACKUP):
        return
    os.makedirs(BACKUP)
    created = []
    for n in names:
        p = os.path.join(SAMPLE, n)
        if os.path.isfile(p):
            shutil.copy2(p, os.path.join(BACKUP, n))
        else:
            created.append(n)
    with open(CREATED, "w", encoding="utf-8") as f:
        f.write("\n".join(created))


def crop_to(img, aspect, long_side=1600):
    img = ImageOps.exif_transpose(img).convert("RGB")
    w, h = img.size
    if w / h > aspect:
        nw = round(h * aspect)
        img = img.crop(((w - nw) // 2, 0, (w - nw) // 2 + nw, h))
    else:
        nh = round(w / aspect)
        img = img.crop((0, (h - nh) // 2, w, (h - nh) // 2 + nh))
    w, h = img.size
    k = long_side / max(w, h)
    if k < 1:
        img = img.resize((round(w * k), round(h * k)), Image.LANCZOS)
    return img


def replace(folder):
    files = sorted(f for f in os.listdir(folder) if os.path.isfile(os.path.join(folder, f)))
    photos = [f for f in files if f.lower().endswith(PHOTO_EXT)]
    videos = {os.path.splitext(f)[0].lower(): f for f in files if f.lower().endswith(".mp4")}
    all_slots = slots()
    backup_once([n + (".mp4" if k == "video" else ".jpg") for n, k, _, _ in all_slots])
    named = {os.path.splitext(f)[0].lower(): f for f in photos}
    used = set()
    plan = []
    for name, kind, aspect, text in all_slots:
        if kind == "photo" and name in named:
            plan.append((name, aspect, named[name], text))
            used.add(named[name])
    rest = [f for f in photos if f not in used]
    for name, kind, aspect, text in all_slots:
        if kind == "photo" and name not in named and rest:
            plan.append((name, aspect, rest.pop(0), text))
    for name, aspect, f, text in plan:
        try:
            img = crop_to(Image.open(os.path.join(folder, f)), aspect)
        except Exception as e:  # HEIC 등 열 수 없는 형식
            print(f"  건너뜀 {f}: {e}")
            continue
        img.save(os.path.join(SAMPLE, name + ".jpg"), quality=88)
        print(f"  {name:10s} <- {f}   ({text})")
    for name, kind, _, text in all_slots:
        if kind == "video" and name in videos:
            shutil.copy2(os.path.join(folder, videos[name]), os.path.join(SAMPLE, name + ".mp4"))
            print(f"  {name:10s} <- {videos[name]}   ({text}, 영상)")
    left = [n for n, k, _, _ in all_slots if k == "photo" and n not in {p[0] for p in plan}]
    if left:
        print(f"사진이 모자라 예시 사진 그대로인 칸: {', '.join(left)}")
    print("끝났어요. 앱을 다시 빌드하면 바뀐 사진이 보여요. 되돌리려면 --restore")


def restore():
    if not os.path.isdir(BACKUP):
        print("백업이 없어요. 바꾼 적이 없거나 이미 되돌렸어요.")
        return
    created = open(CREATED, encoding="utf-8").read().split() if os.path.exists(CREATED) else []
    for n in created:
        p = os.path.join(SAMPLE, n)
        if os.path.exists(p):
            os.remove(p)
    for f in os.listdir(BACKUP):
        if f != "created.txt":
            shutil.copy2(os.path.join(BACKUP, f), os.path.join(SAMPLE, f))
    shutil.rmtree(BACKUP)
    print("원래 예시 사진으로 되돌렸어요. 앱을 다시 빌드하세요.")


def main(argv):
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")  # 윈도우 콘솔에서도 한글이 깨지지 않게
    if len(argv) != 2 or argv[1] in ("-h", "--help"):
        print(__doc__)
        return 1
    if argv[1] == "--list":
        for name, kind, aspect, text in slots():
            print(f"{name:10s} {'영상' if kind == 'video' else '사진'}  비율 {aspect:.2f}  {text}")
        return 0
    if argv[1] == "--restore":
        restore()
        return 0
    if not os.path.isdir(argv[1]):
        print(f"폴더가 없어요: {argv[1]}")
        return 1
    replace(argv[1])
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
