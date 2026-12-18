from pathlib import Path
import json, math, zipfile
import numpy as np
from PIL import Image, ImageOps, ImageChops, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
SPEC = json.loads((ROOT / "art/marks/prompts/prompt-set-v2.json").read_text(encoding="utf-8"))
JOBS = SPEC["jobs"]
LOCAL_ALIASES = json.loads((ROOT/"art/marks/prompts/local-aliases.json").read_text(encoding="utf-8"))
OUT = ROOT / "assets/marks/seal"
ART = ROOT / "art/marks/seal"
PREVIEW = ROOT / "preview/v2"
for folder in (OUT, ART, PREVIEW):
    folder.mkdir(parents=True, exist_ok=True)

def font(size, bold=False):
    name = "malgunbd.ttf" if bold else "malgun.ttf"
    return ImageFont.truetype("C:/Windows/Fonts/" + name, size)

def find_field(alpha, bbox, kind):
    a = np.asarray(alpha)
    ink = (a > 20).astype(np.int32)
    ii = np.pad(ink.cumsum(0).cumsum(1), ((1, 0), (1, 0)))
    l, t, r, b = bbox
    bw, bh = r-l, b-t
    preferred = t + bh * (.16 if kind == "name" else .865)
    yrange = (t+bh*.065, t+bh*.35) if kind == "name" else (t+bh*.69, t+bh*.94)
    candidates = []
    for wr in ([.58, .52, .46, .40, .34, .29] if kind == "name" else [.50, .46, .42, .38, .34, .30, .26]):
        w = round(bw*wr)
        for hr in [.065, .055, .045, .035, .028]:
            h = max(20, round(bh*hr))
            if w/h < 4.5:
                h = max(18, round(w/6.0))
            for cx in [512, 500, 524, 488, 536]:
                x = round(cx-w/2)
                ys = np.arange(round(yrange[0]), round(yrange[1]-h), 3)
                if not len(ys): continue
                sums = ii[ys+h,x+w]-ii[ys,x+w]-ii[ys+h,x]+ii[ys,x]
                for y in ys[sums == 0]:
                    score = w*h - abs((int(y)+h/2)-preferred)*8 + w*12
                    candidates.append((score, x, int(y), w, h))
    if not candidates:
        return None
    _, x,y,w,h = max(candidates)
    # Two-pixel inset keeps antialiasing away from dynamic lettering.
    return [round((x+2)/1024, 5),round((y+2)/1024, 5),round((w-4)/1024,5),round((h-4)/1024,5)]

records = []
manifest = {"version":1,"countries":{},"cities":{}}
missing = []
for job in JOBS:
    key = job["key"]
    source = ROOT / "art/marks/generated-v2" / (key+".png")
    if not source.exists():
        missing.append(key)
        continue
    raw = Image.open(source).convert("RGBA")
    # Color-to-coverage conversion only; preserve genuine generated transparency.
    alpha = ImageChops.multiply(raw.getchannel("A"), ImageOps.invert(raw.convert("L")))
    alpha = alpha.point(lambda a: 0 if a < 5 else a)
    box = alpha.point(lambda a: 255 if a > 20 else 0).getbbox()
    if not box:
        raise ValueError("Empty generated asset: "+key)
    crop = alpha.crop(box)
    form = job["form"]
    scale = min(1024*min(form["w"],.874)/crop.width,1024*min(form["h"],.874)/crop.height)
    dims = (round(crop.width*scale), round(crop.height*scale))
    resized = crop.resize(dims,Image.Resampling.LANCZOS)
    final_alpha = Image.new("L",(1024,1024),0)
    final_alpha.paste(resized,((1024-dims[0])//2,(1024-dims[1])//2))
    original = Image.merge("LA",(Image.new("L",(1024,1024),0),final_alpha))
    original.save(ART / (key+".png"),optimize=True)
    app_alpha = final_alpha.resize((512,512),Image.Resampling.LANCZOS)
    app = Image.merge("LA",(Image.new("L",(512,512),0),app_alpha))
    app.save(OUT / (key+".png"),optimize=True)
    bbox = final_alpha.point(lambda a:255 if a>20 else 0).getbbox()
    date = find_field(final_alpha,bbox,"date")
    name = find_field(final_alpha,bbox,"name")
    seal = {"file":key+".png"}
    if date: seal["date"] = date
    if name: seal["name"] = {"box":name}
    entry = {"name":{"en":job["en"],"ko":job["ko"]},"seal":seal}
    if job["kind"]=="country":
        manifest["countries"][key]=entry
    else:
        local_aliases=LOCAL_ALIASES.get(key,[])
        entry.update({"country":job["country"],"aliases":list(dict.fromkeys([job["en"],job["ko"]]+local_aliases))})
        if local_aliases: entry["name"]["local"]=local_aliases[0]
        if job["kind"]=="region": entry["kind"]="region"
        manifest["cities"][key]=entry
    rec={"key":key,"name":job["en"],"nameKo":job["ko"],"kind":job["kind"],
         "shape":form["name"],"bbox":list(bbox),"date":date,"nameBox":name,
         "bytes":(OUT/(key+".png")).stat().st_size,
         "size":[512,512],"mode":"LA","transparentMargin":min(bbox[0],bbox[1],1024-bbox[2],1024-bbox[3])/1024}
    records.append(rec)

(ROOT/"assets/marks/manifest.json").write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding="utf-8")
report={"expected":len(JOBS),"completed":len(records),"missing":missing,
        "missingDate":[r["key"] for r in records if not r["date"]],
        "missingName":[r["key"] for r in records if not r["nameBox"]],
        "marginFailures":[r["key"] for r in records if r["transparentMargin"]<.06],
        "appBytes":sum(r["bytes"] for r in records),"records":records}
(PREVIEW/"validation.json").write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding="utf-8")

def proof(record,size,labels=True):
    tile=Image.new("RGB",(size+32,size+80),"#f5f0e6")
    alpha=Image.open(OUT/(record["key"]+".png")).getchannel("A").resize((size,size),Image.Resampling.LANCZOS)
    palette=["#a44038","#315f89","#4d6c4f","#6c5078"]
    color=palette[next(i for i,j in enumerate(JOBS) if j["key"]==record["key"])%4]
    ink=Image.new("RGB",(size,size),color)
    tile.paste(ink,(16,8),alpha)
    if labels:
        d=ImageDraw.Draw(tile)
        d.text((16,size+15),record["nameKo"],font=font(16,True),fill="#283443")
        d.text((16,size+39),record["key"],font=font(12),fill="#6a6d70")
    return tile

for page in range(math.ceil(len(records)/24)):
    group=records[page*24:(page+1)*24]
    sheet=Image.new("RGB",(4*256,math.ceil(len(group)/4)*304+90),"#f5f0e6")
    d=ImageDraw.Draw(sheet)
    d.text((22,20),"STAMPly / TRAVEL SEALS",font=font(24,True),fill="#24374c")
    d.text((22,55),f"Detailed collection · {page+1} · 224 px artwork preview",font=font(13),fill="#6a6d70")
    for i,record in enumerate(group):
        tile=proof(record,224)
        sheet.paste(tile,((i%4)*256,90+(i//4)*304))
    sheet.save(PREVIEW/f"collection-{page+1:02d}.jpg",quality=92)

if records:
    columns=10
    overview=Image.new("RGB",(columns*192,math.ceil(len(records)/columns)*240+100),"#f5f0e6")
    d=ImageDraw.Draw(overview)
    d.text((20,20),f"STAMPly · {len(records)} detailed travel seals",font=font(30,True),fill="#24374c")
    d.text((20,63),"Original PNG 1024 × 1024 / App PNG 512 × 512 / Transparent black ink",font=font(17),fill="#6a6d70")
    for i,record in enumerate(records):
        overview.paste(proof(record,160),((i%columns)*192,100+(i//columns)*240))
    overview.save(PREVIEW/"all-seals.jpg",quality=92)

    hero_keys=["GB-london","FR-paris","IT-rome","ES-barcelona","NL-amsterdam","CH","KR","JP","CN-beijing","VN","ID-bali","SG-singapore"]
    chosen=[r for key in hero_keys for r in records if r["key"]==key]
    hero=Image.new("RGB",(4*288,math.ceil(len(chosen)/4)*336+100),"#f5f0e6")
    hd=ImageDraw.Draw(hero)
    hd.text((22,18),"STAMPly · Detailed Travel Seals",font=font(30,True),fill="#24374c")
    hd.text((22,65),"Varied contours & proportions · transparent PNG masters",font=font(16),fill="#6a6d70")
    for i,record in enumerate(chosen):
        hero.paste(proof(record,256),((i%4)*288,100+(i//4)*336))
    hero.save(PREVIEW/"featured-seals.jpg",quality=94)

    # Proofs keep dynamic lettering out of delivered PNGs.
    for proof_page in range(math.ceil(len(records)/24)):
        group=records[proof_page*24:(proof_page+1)*24]
        sheet=Image.new("RGB",(1024,math.ceil(len(group)/4)*300+70),"#f5f0e6")
        d=ImageDraw.Draw(sheet)
        d.text((20,15),"Name & date placement proof",font=font(25,True),fill="#24374c")
        for i,record in enumerate(group):
            tile=Image.new("RGB",(256,300),"#f5f0e6")
            ink=Image.new("RGB",(256,256),"#24374c")
            alpha=Image.open(OUT/(record["key"]+".png")).getchannel("A").resize((256,256),Image.Resampling.LANCZOS)
            tile.paste(ink,(0,0),alpha)
            td=ImageDraw.Draw(tile)
            for field,text in [(record["nameBox"],record["name"].upper()),(record["date"],"08 DEC 2026")]:
                if field:
                    x,y,w,h=[v*256 for v in field]
                    fontsize=max(5,int(h*.78))
                    f=font(fontsize,True)
                    while fontsize>4 and td.textlength(text,font=f)>w:
                        fontsize-=1;f=font(fontsize,True)
                    td.text((x+w/2,y+h/2),text,font=f,anchor="mm",fill="#24374c")
            td.text((12,267),record["key"],font=font(12),fill="#6a6d70")
            sheet.paste(tile,((i%4)*256,70+(i//4)*300))
        sheet.save(PREVIEW/f"date-name-proof-{proof_page+1:02d}.jpg",quality=94)

summary={k:v for k,v in report.items() if k not in ("records","missing")}
summary["remaining"]=len(missing)
print(json.dumps(summary,ensure_ascii=False))
