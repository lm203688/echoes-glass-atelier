import json,sys
sys.path.insert(0,'tools')
from level_search import WHITE,R,G,B,DX,DY,CYCLE,reflect
COL={1:'R',2:'G',4:'B',7:'W'}; DIRS='↑→↓←'
def trace(lv):
    pieces={(p['x'],p['y']):p for p in lv['pieces']}
    rots={(p['x'],p['y']):p.get('sol',p.get('start',0)) for p in lv['pieces'] if p['type'] in ('mirror','prism')}
    routes=[]; q=[]
    for p in lv['pieces']:
        if p['type']=='source':
            q.append((p['x'],p['y'],p['dir'],WHITE,['src(%d,%d)%s'%(p['x'],p['y'],DIRS[p['dir']])]))
    seen=set(); guard=0; qi=0
    while qi<len(q) and guard<600:
        guard+=1; x,y,d,c,path=q[qi]; qi+=1
        nx,ny=x+DX[d],y+DY[d]
        if nx<0 or nx>=lv['cols'] or ny<0 or ny>=lv['rows']:
            routes.append((c,path,'edge')); continue
        p=pieces.get((nx,ny)); pt=p['type'] if p else ''
        path2=path+['%d,%d'%(nx,ny)]
        if pt=='':
            key=(nx,ny,d,c)
            if key in seen: continue
            seen.add(key); q.append((nx,ny,d,c,path2))
        elif pt=='wall': routes.append((c,path,'wall'))
        elif pt=='lantern': routes.append((c,path,'lantern(%s)@%d,%d'%(COL[p['color']],nx,ny)))
        elif pt=='mirror':
            nd=reflect(d,rots[(nx,ny)]%2==0); key=(nx,ny,nd,c)
            if key in seen: continue
            seen.add(key); q.append((nx,ny,nd,c,path2+['m→'+DIRS[nd]]))
        elif pt=='filter':
            nc=p['color']; key=(nx,ny,d,nc)
            if key in seen: continue
            seen.add(key); q.append((nx,ny,d,nc,path2+['filter[%s]'%COL[nc]]))
        elif pt=='prism':
            if c==WHITE:
                r=rots[(nx,ny)]; outd=[(d+3)%4,d,(d+1)%4]
                for slot in range(3):
                    c2=CYCLE[(slot+r)%3]; d2=outd[slot]; key=(nx,ny,d2,c2)
                    if key in seen: continue
                    seen.add(key); q.append((nx,ny,d2,c2,path2+['prism→%s%s'%(COL[c2],DIRS[d2])]))
            else:
                key=(nx,ny,d,c)
                if key in seen: continue
                seen.add(key); q.append((nx,ny,d,c,path2+['prism(%s)'%COL[c]]))
        else:
            key=(nx,ny,d,c)
            if key in seen: continue
            seen.add(key); q.append((nx,ny,d,c,path2))
    return routes
if __name__=='__main__':
    levels=json.load(open('tools/selected_levels.json'))
    want=sys.argv[1:]
    for lv in levels:
        if want and lv['id'] not in want: continue
        print('\n==',lv['id'],lv['source_pool'],lv['cols'],'x',lv['rows'],'par',lv['par'])
        for c,path,ending in trace(lv): print(' ',COL[c],ending,' | '.join(path))
