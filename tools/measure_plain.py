import numpy as np, json, sys
sys.path.insert(0,'/tmp'); sys.path.insert(0,'tools')
from PIL import Image
from canvas_bbox import label

def canvas_box(a):
    """Canvas = bbox of the card colours (white #FFFFFF or empty-slot grey
    #F2F2F2); the app page behind it is near-black."""
    lum=a.sum(axis=2)
    card=(lum>600)  # white or grey, never the dark page
    # drop status bar / nav bar rows
    card[:60,:]=False; card[-80:,:]=False
    comps=label(card)
    if not comps: return None
    area,x0,y0,x1,y1=comps[0]
    if area<5000: return None
    return x0,y0,x1,y1

def measure(path, cw, ch):
    a=np.asarray(Image.open(path).convert('RGB')).astype(int)
    box=canvas_box(a)
    if not box: return None
    cx0,cy0,cx1,cy1=box
    kx=(cx1-cx0+1)/cw; ky=(cy1-cy0+1)/ch
    sub=a[cy0:cy1+1, cx0:cx1+1]
    grey=(np.abs(sub[:,:,0]-242)<7)&(np.abs(sub[:,:,1]-242)<7)&(np.abs(sub[:,:,2]-242)<7)
    slots=[]
    for area,bx0,by0,bx1,by1 in label(grey):
        if area<150: continue
        slots.append((round(bx0/kx,1), round(by0/ky,1), round((bx1-bx0+1)/kx,1), round((by1-by0+1)/ky,1)))
    slots.sort(key=lambda s:(round(s[1]/20), s[0]))
    return {'k':[round(kx,4),round(ky,4)],'slots':slots}

if __name__=='__main__':
    T={L['id']:L for L in json.load(open('assets/templates/templates.json'))['templates']}
    target=sys.argv[1:]
    out={}
    for lid in (target or T):
        L=T[lid]; p=f'ref_plain/layouts/{lid}.png'
        m=measure(p, L['canvas']['width'], L['canvas']['height'])
        if not m: print(lid,'FAIL'); continue
        out[lid]=m
        raw=[(round(s['x'],1),round(s['y'],1),round(s['width'],1),round(s['height'],1)) for s in L['slots']]
        print(f"{lid:<26} n={len(m['slots'])}/{len(raw)} k={m['k'][0]}")
        print('   plain',m['slots'][:3])
        print('   raw  ',raw[:3])
