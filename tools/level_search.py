#!/usr/bin/env python3
"""Offline candidate generator for Echoes: The Glass Atelier.

Places glass pieces, traces the canonical solution, sets lanterns at the beam
endpoints, then keeps only unique-solution layouts. Dev tool only.
"""
import argparse, itertools, json, random

WHITE=7; R=1; G=2; B=4
DX=[0,1,0,-1]; DY=[-1,0,1,0]
CYCLE=[1,2,4]

def reflect(d, slash):
    return [1,0,3,2][d] if slash else [3,2,1,0][d]

def simulate(level, rots=None, want_terminals=False, meta=None):
    cols=level['cols']; rows=level['rows']
    pieces={(p['x'],p['y']):p for p in level['pieces']}
    lanterns=[p for p in level['pieces'] if p['type']=='lantern']
    lit=[False]*len(lanterns)
    lc=[0]*len(lanterns)
    lidx={(p['x'],p['y']):i for i,p in enumerate(lanterns)}
    terminals=[]
    q=[]
    for p in level['pieces']:
        if p['type']=='source':
            q.append((p['x'],p['y'],p['dir'],p.get('color',WHITE)))
    seen=set(); guard=0; qi=0
    if rots is None:
        rots={}
        for p in level['pieces']:
            if p['type'] in ('mirror','prism'):
                rots[(p['x'],p['y'])]=p.get('sol',p.get('start',0))
    while qi < len(q) and guard < 600:
        guard+=1
        x,y,d,c=q[qi]; qi+=1
        nx,ny=x+DX[d],y+DY[d]
        if nx<0 or nx>=cols or ny<0 or ny>=rows:
            if want_terminals: terminals.append(((x,y),c))
            continue
        p=pieces.get((nx,ny))
        pt=p['type'] if p else ''
        if pt=='':
            key=(nx,ny,d,c)
            if key in seen: continue
            seen.add(key); q.append((nx,ny,d,c))
        elif pt in ('wall','source'):
            if want_terminals: terminals.append(((x,y),c))
        elif pt=='lantern':
            i=lidx[(nx,ny)]
            if c==p['color']: lit[i]=True; lc[i]=c
            elif lc[i]==0: lc[i]=c
        elif pt=='mirror':
            r=rots.get((nx,ny),p.get('start',0))
            nd=reflect(d, r%2==0)
            key=(nx,ny,nd,c)
            if key in seen: continue
            seen.add(key); q.append((nx,ny,nd,c))
        elif pt=='filter':
            nc=p.get('color',WHITE)
            if meta is not None: meta.add(('filter', nx, ny, nc, c))
            key=(nx,ny,d,nc)
            if key in seen: continue
            seen.add(key); q.append((nx,ny,d,nc))
        elif pt=='prism':
            if c==WHITE:
                if meta is not None: meta.add(('prism', nx, ny))
                r=rots.get((nx,ny),p.get('start',0))
                outd=[(d+3)%4,d,(d+1)%4]
                for slot in range(3):
                    c2=CYCLE[(slot+r)%3]; d2=outd[slot]
                    key=(nx,ny,d2,c2)
                    if key in seen: continue
                    seen.add(key); q.append((nx,ny,d2,c2))
            else:
                key=(nx,ny,d,c)
                if key in seen: continue
                seen.add(key); q.append((nx,ny,d,c))
        else:
            key=(nx,ny,d,c)
            if key in seen: continue
            seen.add(key); q.append((nx,ny,d,c))
    return all(lit) and len(lanterns)>0, lit, lc, terminals

def count_solutions(level, limit=3):
    rots=[p for p in level['pieces'] if p['type'] in ('mirror','prism')]
    sols=[]
    for combo in itertools.product(*[range(2 if p['type']=='mirror' else 3) for p in rots]):
        r={(p['x'],p['y']):combo[i] for i,p in enumerate(rots)}
        ok,_,_,_=simulate(level,r)
        if ok:
            sols.append(combo)
            if len(sols)>limit: return sols
    return sols

def dist(start, sol, rots):
    return sum((sol[i]-start[i]) % (2 if p['type']=='mirror' else 3) for i,p in enumerate(rots))

def evaluate(level):
    rots=[p for p in level['pieces'] if p['type'] in ('mirror','prism')]
    sols=count_solutions(level)
    if len(sols)!=1: return None
    sol=sols[0]; n=len(rots)
    # start must have every rotatable piece wrong (so no decorative piece), choose farthest
    best=None
    for combo in itertools.product(*[range(2 if p['type']=='mirror' else 3) for p in rots]):
        if combo==sol or any(combo[i]==sol[i] for i in range(n)): continue
        d=dist(combo,sol,rots)
        if best is None or d>best[0]: best=(d,combo)
    if best is None: return None
    return {'sol':sol,'start':best[1],'par':best[0]}

def build_random(rng,n,mirrors,prisms,filters,walls,sources=1):
    border=[(x,y) for y in range(n) for x in range(n) if x==0 or y==0 or x==n-1 or y==n-1]
    inner=[(x,y) for y in range(n) for x in range(n) if (x,y) not in border]
    src_cells=rng.sample(border,sources)
    # all remaining pieces come from non-source cells
    remaining=[c for c in [(x,y) for y in range(n) for x in range(n)] if c not in src_cells]
    chosen_rest=rng.sample(remaining, mirrors+prisms+filters+walls)
    chosen=src_cells+chosen_rest
    idx=0; pieces=[]
    for _ in range(sources):
        x,y=chosen[idx]; idx+=1
        pieces.append({'x':x,'y':y,'type':'source','dir':rng.randrange(4),'color':WHITE})
    for _ in range(mirrors):
        x,y=chosen[idx]; idx+=1
        pieces.append({'x':x,'y':y,'type':'mirror','start':0,'sol':rng.randrange(2)})
    for _ in range(prisms):
        x,y=chosen[idx]; idx+=1
        pieces.append({'x':x,'y':y,'type':'prism','start':0,'sol':rng.randrange(3)})
    for _ in range(filters):
        x,y=chosen[idx]; idx+=1
        pieces.append({'x':x,'y':y,'type':'filter','color':rng.choice([R,G,B])})
    for _ in range(walls):
        x,y=chosen[idx]; idx+=1
        pieces.append({'x':x,'y':y,'type':'wall'})
    return {'cols':n,'rows':n,'pieces':pieces}

def add_lanterns(rng, level, want_lanterns, allowed_colors):
    _ok,_lit,_lc,terms=simulate(level,want_terminals=True)
    if not terms: return None
    # group terminal cells by beam color
    cand={}
    for pos,c in terms:
        if c not in allowed_colors: continue
        cand.setdefault(pos,c)
    # exclude occupied cells
    occ={(p['x'],p['y']) for p in level['pieces']}
    cand={pos:c for pos,c in cand.items() if pos not in occ}
    # Prefer distinct colors when possible
    items=list(cand.items())
    rng.shuffle(items)
    # if a cell has multiple beams? cand only one color; verify later
    chosen=items[:want_lanterns]
    if len(chosen)<want_lanterns: return None
    out=json.loads(json.dumps(level))
    for (x,y),c in chosen:
        out['pieces'].append({'x':x,'y':y,'type':'lantern','color':c})
    return out


def quality_ok(level):
    rots={(p['x'],p['y']):p.get('sol',p.get('start',0)) for p in level['pieces'] if p['type'] in ('mirror','prism')}
    meta=set()
    simulate(level,rots,meta=meta)
    filters={(p['x'],p['y']) for p in level['pieces'] if p['type']=='filter'}
    used_filters={(x,y) for m in meta if m[0]=='filter' for x,y in [(m[1],m[2])]}
    if filters and used_filters != filters: return False
    # Every dye pane must actually recolour at least one beam it receives.
    changed=set()
    for m in meta:
        if m[0]=='filter' and m[3] != m[4]:
            changed.add((m[1],m[2]))
    if filters and changed != filters: return False
    prisms={(p['x'],p['y']) for p in level['pieces'] if p['type']=='prism'}
    split_prisms={(m[1],m[2]) for m in meta if m[0]=='prism'}
    if prisms and split_prisms != prisms: return False
    # require at least 2 distinct lantern colours for colour chapters
    cols={p['color'] for p in level['pieces'] if p['type']=='lantern'}
    if len(cols) < 2 and any(p['type'] in ('prism','filter') for p in level['pieces']): return False
    return True

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('--grid', type=int, default=6)
    ap.add_argument('--mirrors', type=int, default=3)
    ap.add_argument('--prisms', type=int, default=1)
    ap.add_argument('--filters', type=int, default=0)
    ap.add_argument('--lanterns', type=int, default=3)
    ap.add_argument('--walls', type=int, default=3)
    ap.add_argument('--sources', type=int, default=1)
    ap.add_argument('--min-par', type=int, default=5)
    ap.add_argument('--tries', type=int, default=20000)
    ap.add_argument('--max-found', type=int, default=8)
    ap.add_argument('--seed', type=int, default=1)
    ap.add_argument('--out', default='tools/candidates.json')
    args=ap.parse_args()
    rng=random.Random(args.seed)
    allowed=[R,G,B] if (args.prisms or args.filters) else [WHITE]
    found=[]; tried=0; solved_layouts=0; unique=0
    for t in range(args.tries):
        tried+=1
        base=build_random(rng,args.grid,args.mirrors,args.prisms,args.filters,args.walls,args.sources)
        level=add_lanterns(rng,base,args.lanterns,allowed)
        if level is None: continue
        ok,lit,lc,_=simulate(level)
        if not ok: continue
        if not quality_ok(level): continue
        solved_layouts+=1
        ev=evaluate(level)
        if ev is None: continue
        unique+=1
        if ev['par']<args.min_par: continue
        rots=[p for p in level['pieces'] if p['type'] in ('mirror','prism')]
        for i,p in enumerate(rots):
            p['start']=ev['start'][i]; p['sol']=ev['sol'][i]
        level['par']=ev['par']
        # ensure initial state doesn't solve
        r0={(p['x'],p['y']):p['start'] for p in rots}
        if simulate(level,r0)[0]: continue
        # basic metrics
        lcols=[p['color'] for p in level['pieces'] if p['type']=='lantern']
        fcols=[p['color'] for p in level['pieces'] if p['type']=='filter']
        found.append(level)
        print(f"FOUND #{len(found)} try={t} par={level['par']} lanterns={lcols} filters={fcols} mir={args.mirrors} pri={args.prisms} src={args.sources}", flush=True)
        if len(found)>=args.max_found: break
    print(f"stats tried={tried} solved_layouts={solved_layouts} unique={unique} kept={len(found)}", flush=True)
    with open(args.out,'w') as f: json.dump(found,f,indent=2)

if __name__=='__main__': main()
