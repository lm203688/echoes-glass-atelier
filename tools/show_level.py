#!/usr/bin/env python3
import json,sys
COL={1:'R',2:'G',4:'B',7:'W'}
ARR=['↑','→','↓','←']
def show(lv,label=''):
    n=lv['cols']; g=[['·']*n for _ in range(n)]
    for p in lv['pieces']:
        x,y=p['x'],p['y']; t=p['type']
        if t=='source': ch=ARR[p['dir']]
        elif t=='mirror': ch='/' if p['sol']%2==0 else '\\'
        elif t=='prism': ch='△'+str(p['sol'])
        elif t=='filter': ch='['+COL[p['color']]+']'
        elif t=='lantern': ch='('+COL[p['color']]+')'
        elif t=='wall': ch='██'
        g[y][x]=ch
    print(f"--- {label} {lv['cols']}x{lv['rows']} par={lv['par']} ---")
    for row in g: print(' '.join(f'{c:3s}' for c in row))
    pieces=[]
    for p in lv['pieces']:
        if p['type'] in ('mirror','prism'):
            pieces.append(f"{p['type'][0]}({p['x']},{p['y']}) {p['start']}→{p['sol']}")
    print('   ', '; '.join(pieces))
if __name__=='__main__':
    fn=sys.argv[1]; idxs=[int(x) for x in sys.argv[2:]] if len(sys.argv)>2 else range(len(json.load(open(fn))))
    data=json.load(open(fn))
    for i in idxs:
        show(data[i],f"{fn.split('/')[-1]} #{i}")
