import subprocess, sys, time, re, json, os
sys.path.insert(0,'/tmp')
import cap2
from cap2 import adb, dump, nodes, tap, swipe, shot, find, center, to_picker

T=json.load(open('/home/it-mobile/development/projects/boothforyou/assets/templates/templates.json'))['templates']
os.makedirs('/tmp/plain/all', exist_ok=True)
done=set(os.listdir('/tmp/plain/all'))
TAB={'strip':'Strip','grid':'Grid','single':'Tunggal','photobox':'Siap pakai','halloween':'Siap pakai'}
log=open('/tmp/plain/capture.log','a')

def is_editor(xml):
    return any(t.startswith('Ganti nama proyek') for t,_,_,_,_ in nodes(xml))

def open_layout(lid, name, tab):
    if not to_picker(): return False
    for _ in range(2):
        xml=dump()
        nt=find(xml, lambda t: t==tab)
        if nt: tap(*center(nt)); time.sleep(2); break
        swipe(540,700,540,1800); time.sleep(1)
    for _ in range(8):
        swipe(540,700,540,1800); time.sleep(0.8)
    for step in range(18):
        xml=dump()
        n=find(xml, lambda t: t.split('\n')[0].strip()==name)
        if n: tap(*center(n)); time.sleep(4.5); return True
        swipe(540,1900,540,700); time.sleep(1.1)
    return False

def set_plain_skin():
    xml=dump()
    n=find(xml, lambda t: t=='Bingkai')
    if not n: return False
    tap(*center(n)); time.sleep(2.5)
    for _ in range(6):
        xml=dump()
        for cand in ('Plain','Polos'):
            m=find(xml, lambda t: t.split('\n')[0].strip()==cand)
            if m: tap(*center(m)); time.sleep(2.5); return True
        swipe(540,1900,540,900); time.sleep(1)
    return False

for L in T:
    lid=L['id']; out=f'/tmp/plain/all/{lid}.png'
    if lid+'.png' in done: continue
    tab=TAB.get(L['category'],'Semua')
    ok=open_layout(lid, L['name'], tab)
    if ok:
        xml=dump()
        if not is_editor(xml):
            ok=False
        elif L['category'] in ('photobox','halloween'):
            ok=set_plain_skin()
        if ok:
            shot(out)
    print(('ok ' if ok else 'MISS ')+lid, flush=True)
    log.write(('ok ' if ok else 'MISS ')+lid+'\n'); log.flush()
