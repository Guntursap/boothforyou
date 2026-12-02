import json, math
T=json.load(open('assets/templates/templates.json'))
skins=json.load(open('assets/templates/skins/themes.json'))['skins']
skin=next(s for s in skins if s['id']=='happy_thanksgiving')
bands=skin['bands']
meas=json.load(open('ref_plain/plain_measured.json'))

def theme_rects(L):
    cw,ch=L['canvas']['width'],L['canvas']['height']
    dyy=ch/bands.get('designHeight',ch) if bands.get('designHeight',ch) else 1.0
    bodyH=ch-bands.get('header',0)-bands.get('footer',0)*dyy
    slots=L['slots']
    top=min(s['y'] for s in slots); bot=max(s['y']+s['height'] for s in slots)
    k=bodyH/ch if ch else 1.0
    if bot>top:
        fit=L.get('bandFit',0.845); k=min(1.0, fit*bodyH/(bot-top))
    anchor=L.get('anchorY', 0.176*min(ch, cw*2))
    out=[]
    for s in slots:
        x,w=s['x'],s['width']
        y=anchor+(s['y']-top)*k; h=s['height']*k
        r=s.get('cornerRadius',0) or 0
        if r*2>=s['width']-0.5 and r*2>=s['height']-0.5:
            d=min(w,h); x=s['x']+s['width']/2-d/2; y=y+h/2-d/2; w=h=d
        out.append((x,y,w,h))
    return out

def scale_to(rects, union):
    x0=min(r[0] for r in rects); y0=min(r[1] for r in rects)
    x1=max(r[0]+r[2] for r in rects); y1=max(r[1]+r[3] for r in rects)
    sx=union[2]/(x1-x0); sy=union[3]/(y1-y0)
    return [(union[0]+(r[0]-x0)*sx, union[1]+(r[1]-y0)*sy, r[2]*sx, r[3]*sy) for r in rects]

counts={'measured':0,'union-scaled':0,'raw':0}
for L in T['templates']:
    lid=L['id']; m=meas.get(lid)
    orig=L['slots']
    raw=[(s['x'],s['y'],s['width'],s['height']) for s in orig]
    if m and m['count_ok'] and len(m['plain'])==len(raw):
        plain=m['plain']; src='measured'
    elif m and m['plain'] and len(m['plain'])<len(raw):
        plain=scale_to(raw, (min(b[0] for b in m['plain']), min(b[1] for b in m['plain']),
                             max(b[0]+b[2] for b in m['plain'])-min(b[0] for b in m['plain']),
                             max(b[1]+b[3] for b in m['plain'])-min(b[1] for b in m['plain'])))
        src='union-scaled'
    else:
        plain=raw; src='raw'
    counts[src]+=1
    theme=theme_rects(L)
    new_slots=[]; new_theme=[]
    for i,o in enumerate(orig):
        px,py,pw,ph=plain[i]
        orad=o.get('cornerRadius',0) or 0
        oshort=min(o['width'],o['height'])
        pshort=min(pw,ph)
        if orad*2>=oshort-0.5:
            prad=orad
        else:
            prad=orad*(pshort/oshort) if orad else 0
        base={'x':round(px,1),'y':round(py,1),'width':round(pw,1),'height':round(ph,1)}
        if prad: base['cornerRadius']=round(prad,1)
        if o.get('rotation'): base['rotation']=o['rotation']
        new_slots.append(base)
        tx,ty,tw,th=theme[i]
        tb={'x':round(tx,1),'y':round(ty,1),'width':round(tw,1),'height':round(th,1)}
        trad = (orad if orad*2>=oshort-0.5 else (orad*(min(tw,th)/oshort) if orad else 0))
        if trad: tb['cornerRadius']=round(trad,1)
        if o.get('rotation'): tb['rotation']=o['rotation']
        new_theme.append(tb)
    L['slots']=new_slots
    L['themeSlots']=new_theme
    for k in ('bandFit','anchorY'): L.pop(k,None)
json.dump(T,open('assets/templates/templates.json','w'),indent=1)
print(counts)
L=next(x for x in T['templates'] if x['id']=='strip_round_3')
print('strip_round_3 plain',L['slots'][0],'theme',L['themeSlots'][0])
