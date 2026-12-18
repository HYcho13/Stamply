"""Record each seal's ink bounding box (seal.bbox) and grow each seal's date/name box to the full height of the blank band it sits in.

build_marks.py picks a box that fits inside the band, often much shorter than the
band itself, so the app's date text came out tiny. This keeps x/width and extends
y/height up and down until ink, minus a 2px inset (1024px masters).

usage: python tool/fit_mark_fields.py . <masters dir, e.g. art/marks/seal> assets/marks/manifest.json
"""
import json,sys
import numpy as np
from PIL import Image
root=sys.argv[1]
masters=sys.argv[2]
m=json.load(open(root+'/assets/marks/manifest.json'))
out=[]
for grp in ('countries','cities'):
  for k,v in m[grp].items():
    s=v.get('seal')
    if not s: continue
    a=np.asarray(Image.open(masters+'/'+s['file']).getchannel('A'))
    N=a.shape[0]; ink=a>20
    def grow(box):
      x,y,w,h=[round(t*N) for t in box]
      x0,x1=x-2,x+w+2  # original box had 2px inset on each side
      x0=max(0,x0);x1=min(N,x1)
      top=y; bot=y+h
      while top>0 and not ink[top-1,x0:x1].any(): top-=1
      while bot<N and not ink[bot,x0:x1].any(): bot+=1
      g=2
      top+=g; bot-=g
      if bot-top<=h: return box,h/N,h/N
      return [box[0],round(top/N,5),box[2],round((bot-top)/N,5)],h/N,(bot-top)/N
    ys,xs=np.nonzero(ink)
    s['bbox']=[round(xs.min()/N,5),round(ys.min()/N,5),round((xs.max()+1-xs.min())/N,5),round((ys.max()+1-ys.min())/N,5)]
    nb,old,new=grow(s['date'])
    s['date']=nb; out.append((k,'date',round(old,4),round(new,4)))
    if s.get('name',{}).get('box'):
      nb,old,new=grow(s['name']['box']); s['name']['box']=nb; out.append((k,'name',round(old,4),round(new,4)))
json.dump(m,open(sys.argv[3],'w'),ensure_ascii=False,indent=2)
d=[o for o in out if o[1]=='date']
print('date <3% before',sum(o[2]<.03 for o in d),'after',sum(o[3]<.03 for o in d))
print(sorted(d,key=lambda o:o[3])[:8])
print([o for o in d if o[0] in('JP-sapporo','KR','CH-bern')])
print(max(o[3] for o in out), sorted(out,key=lambda o:-o[3])[:5])
