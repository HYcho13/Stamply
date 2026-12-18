from pathlib import Path
import json, zipfile
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
spec=json.loads((ROOT/"art/marks/prompts/prompt-set-v2.json").read_text(encoding="utf-8"))
report=json.loads((ROOT/"preview/v2/validation.json").read_text(encoding="utf-8"))
if report["completed"] != report["expected"] or report["missing"] or report["missingDate"] or report["marginFailures"]:
    raise SystemExit("Package blocked: incomplete assets, missing date fields, or unsafe margins.")
for job in spec["jobs"]:
    key=job["key"]
    for base,dim in [("art/marks/seal",1024),("assets/marks/seal",512)]:
        with Image.open(ROOT/base/(key+".png")) as im:
            assert im.size==(dim,dim),(key,"size")
            assert im.mode=="LA",(key,"mode")
            assert im.getchannel("L").getextrema()==(0,0),(key,"non-black ink")
            a=im.getchannel("A")
            assert a.getextrema()[0]==0,(key,"no transparency")
            assert a.getbbox(),(key,"empty alpha")
    prompt=next(x["prompt"] for x in spec["prompts"] if x["key"]==key)
    (ROOT/"art/marks/prompts"/(key+".txt")).write_text(
        "Tool: built-in image_gen\nRevision: 2\nSeed: not exposed by the built-in tool\n"
        "Source: art/marks/generated-v2/"+key+".png\n\n"+prompt+"\n",encoding="utf-8")
notes=f"""STAMPly detailed passport-seal collection / revision 2

Contents: 34 country seals + 97 city/regional seals = 131 individually generated designs.
This delivery contains seals only.
Canvas: 1024 x 1024 PNG master; 512 x 512 PNG app asset.
App format: grayscale + alpha (LA), black ink with genuine transparency.
Artwork contours, proportions and visible sizes vary within the square canvas.
Artwork has at least 6% transparent margin on each side.
Fine engraved details intentionally increase detail beyond the first simple-icon draft.

art/marks/seal/ : normalized 1024px masters.
assets/marks/seal/ : ready-to-use 512px app images.
assets/marks/manifest.json : version-1 country/city catalog and measured blank text boxes.
art/marks/prompts/ : actual prompts and built-in tool records.
preview/v2/ : colored proof sheets and a neutral name/date placement proof.
tool/build_marks.py : size/format conversion, field measurement and preview generation.
tool/package_marks.py : completeness validation and packaging.

Names and dates shown in proof sheets are preview overlays.
No lettering, fixed travel date or color is baked into delivered PNGs.
The date/name boxes are normalized [x,y,width,height] on the full square canvas.
Name boxes are optional; omitted where a safely empty name field was not detected.
Cities include English, Korean and available local-script aliases for address matching.
Geographic centers and radiusKm are not supplied; coordinate lookup needs a separate verified location catalog.
California, Bali and Penang remain listed under cities for compatibility, with kind=region.
No application code or database migration is included.

Actual app image total: {report["appBytes"]:,} bytes.
Optional name boxes omitted: {", ".join(report["missingName"]) or "none"}.
Generation used built-in image_gen. Seeds are not exposed.
Original native tool outputs remain separately in art/marks/generated-v2/ in the workspace.
"""
(ROOT/"DELIVERY-NOTES.txt").write_text(notes,encoding="utf-8")
target=ROOT/"stamply-detailed-seals-v2.zip"
include=[ROOT/"assets/marks/manifest.json",ROOT/"DELIVERY-NOTES.txt",
         ROOT/"tool/build_marks.py",ROOT/"tool/package_marks.py"]
for folder in ["assets/marks/seal","art/marks/seal"]:
    include.extend(p for p in (ROOT/folder).rglob("*") if p.is_file())
for pattern in ["*.txt","prompt-set-v2.json","local-aliases.json","generation-v2-*.json"]:
    include.extend((ROOT/"art/marks/prompts").glob(pattern))
for pattern in ["collection-*.jpg","all-seals.jpg","featured-seals.jpg","date-name-proof-*.jpg","validation.json"]:
    include.extend((ROOT/"preview/v2").glob(pattern))
with zipfile.ZipFile(target,"w",zipfile.ZIP_DEFLATED,compresslevel=6) as archive:
    for p in sorted(set(include)):
        archive.write(p,p.relative_to(ROOT).as_posix())
with zipfile.ZipFile(target) as archive:
    assert archive.testzip() is None
print(json.dumps({"package":str(target),"bytes":target.stat().st_size,
                  "seals":report["completed"],"countries":34,"citiesAndRegions":97},ensure_ascii=False))
