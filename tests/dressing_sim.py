import random
TP='THIRD'
class Game:
    """stand-in: items take a random time to arrive; a load on a deleted model runs on"""
    def __init__(s,R): s.R=R; s.t=0; s.worn={}; s.load=[]; s.alive=set(); s.viol=[]; s.maxm=0; s.crashitem=None; s.crashed=False; s.n=0
    def spawning(s,n,sl,it): return any(l[:3]==[n,sl,it] and not l[4] for l in s.load)
    def add(s,n,sl,it):
        if it==s.crashitem: s.crashed=True
        if n not in s.alive: s.viol.append('add on dead')
        if it[0]=='m' and TP not in [v for (a,b),v in s.worn.items() if a==n] and it not in s.nothird: s.viol.append('garment before third person')
        d=s.R.choice([.05,.2,.4,.6,.9]) if s.R.random()>s.slow else s.R.choice([3,12,99])
        s.load.append([n,sl,it,s.t+d,False]); s.n+=1
    def remove(s,n,sl):
        s.worn.pop((n,sl),None)
        for l in s.load:
            if l[0]==n and l[1]==sl: l[4]=not getattr(s,'deaf',0); l[3]=l[3] if getattr(s,'deaf',0) else min(l[3],s.t+s.R.choice([.1,.5,1.5]))   # cancelled, but takes a while to die down
    def tick(s):
        s.t=round(s.t+.1,2)
        for l in list(s.load):
            if s.t>=l[3]:
                s.load.remove(l)
                if not l[4] and l[0] in s.alive: s.worn[(l[0],l[1])]=l[2]
        m=[l for l in s.load if l[2][0] in 'mT']; s.maxm=max(s.maxm,len(m))
        if len(m)>1: s.viol.append(('two at once',s.t,m))
class Guard:
    def __init__(s,disk): s.d=disk; s.skip=set(disk['skipped'])|set(disk['loading']); disk['skipped']=sorted(s.skip); disk['loading']=[]; s.keep=False
    def begin(s,i): s.d['loading']=[i]
    def end(s):
        if not s.keep: s.d['loading']=[]
class Dresser:
    def __init__(s,g,gu): s.g=g;s.gu=gu;s.busy=False;s.stuck=False;s.tries=[];s.fresh=set();s.ready=set();s.ret=[];s.npc=None
    def mine(s,n): return s.busy and s.npc==n
    def close(s,n,sl,it): s.gu.begin(it); s.busy=True;s.npc=n;s.sl=sl;s.it=it;s.age=0;s.done=False;s.canc=False
    def tick(s):
        if not s.busy or s.stuck: return
        g=s.g; s.age+=.1
        if not s.done:
            if s.npc not in g.alive: s.done=True;s.settle=2.0
            else:
                ld=g.spawning(s.npc,s.sl,s.it)
                if g.worn.get((s.npc,s.sl))==s.it and not ld: s.done=True;s.settle=.3
                elif not ld and s.age>1: s.tries.append((s.npc,s.it)); s.done=True; s.settle=2.0 if s.canc else .3
                elif s.age>10 and not s.canc: s.canc=True; g.remove(s.npc,s.sl)
                elif s.age>20: s.stuck=True; s.gu.keep=True; s.dr()
        else:
            s.settle-=.1
            if s.settle<=0: s.busy=False; s.npc=None; s.gu.end(); s.dr()
    def dr(s):
        for n in s.ret: s.g.alive.discard(n)
        s.ret=[]
    def retire(s,n):
        if s.busy and not s.stuck and s.npc==n: s.ret.append(n)
        else: s.g.alive.discard(n)
    def puton(s,n,sl,it):
        if s.g.spawning(n,sl,it): return
        s.g.remove(n,sl); s.g.add(n,sl,it)
    def third(s,n):
        if n in s.ready: return True
        if s.mine(n) and not s.stuck: return False
        if s.g.worn.get((n,'tpp'))==TP: s.ready.add(n); return True
        if s.stuck or TP in s.gu.skip or s.tries.count((n,TP))>=2: s.g.remove(n,'tpp'); s.ready.add(n); s.g.no3.add(n); return True
        if s.busy: return False
        s.close(n,'tpp',TP); s.puton(n,'tpp',TP); return False
    def begin(s,n): s.tries=[k for k in s.tries if k[0]!=n]; s.fresh.add(n)
    def exp(s,n,it): return it not in s.gu.skip and (it[0]=='p' or (not s.stuck and s.tries.count((n,it))<2))
    def step(s,n,o):
        g=s.g
        if s.mine(n) and not s.stuck: return False
        want=[sl for sl,it in o if s.exp(n,it)]; fr=n in s.fresh; rem=False
        for sl in range(12):
            if sl not in want:
                w=(n,sl) in g.worn
                if fr or w: g.remove(n,sl)
                rem|=w
        s.fresh.discard(n)
        if rem: return False
        wait=False;nxt=None
        for sl,it in o:
            if s.exp(n,it) and g.worn.get((n,sl))!=it:
                if it[0]=='m': nxt=nxt or (sl,it)
                elif g.spawning(n,sl,it): wait=True
                elif (n,it) not in s.tries: s.puton(n,sl,it); s.tries.append((n,it)); wait=True
        if wait: return False
        if not nxt: return True
        if s.busy: return False
        s.close(n,*nxt); s.puton(n,*nxt); return False
def outfit(R): return [(sl,R.choice('ppmmm')+str(sl*10+R.randrange(5))) for sl in R.sample(range(12),R.randrange(1,11))]
def session(R,disk,slow,crash=None,steps=900,events=True,outs=None):
    g=Game(R); g.slow=slow; g.crashitem=crash; g.no3=set()
    class N:  # garments allowed without third person only on models that gave up on it
        def __contains__(s,i): return False
    g.nothird=N(); gu=Guard(disk); d=Dresser(g,gu); cnt=[0]; M={}
    _add=g.add
    def add(n,sl,it):
        g.nothird=type('A',(),{'__contains__':lambda s,i:n in g.no3})(); _add(n,sl,it)
    g.add=add
    def spawn(w,o): 
        if w in M: d.retire(M[w]['n'])
        cnt[0]+=1; n=cnt[0]; g.alive.add(n); M[w]=dict(n=n,o=o,st=2,done=False)
    for w in range(4): spawn(w,outs[w] if outs else outfit(R))
    for k in range(steps):
        g.tick(); d.tick()
        if g.crashed: return g,d,M
        if events and k<steps*.5 and R.random()<.06:
            e=R.choice(['apply','lookbook','gender','esc','click','open'])
            if e=='apply': spawn(R.randrange(4),outfit(R))
            elif e in('gender','open'): spawn('prev',outfit(R))
            elif e=='esc' and 'prev' in M: d.retire(M.pop('prev')['n'])
            elif 'prev' in M: M['prev'].update(o=outfit(R) if e=='lookbook' else [x for x in M['prev']['o'] if x[0]!=3]+[(3,'m'+str(30+R.randrange(5)))],st=2,done=False)
        for w,m in list(M.items()):
            if m['st']==2:
                if d.third(m['n']): d.begin(m['n']); m['st']=10
            elif m['st']==10 and not m['done'] and d.step(m['n'],m['o']): m['done']=True; m['at']=g.t
    return g,d,M
bad=0;notdone=0;stuck=0;wrong=0;loads=0
for seed in range(1500):
    R=random.Random(seed); slow=0 if seed%3 else .03; g,d,M=session(R,dict(skipped=[],loading=[]),slow)
    loads+=g.n; bad+=bool(g.viol)
    if g.viol and bad<4: print(seed,g.viol[0])
    stuck+=d.stuck
    if not d.stuck and slow==0:
        notdone+=any(not m['done'] for m in M.values()); w=[(seed,m['n'],sl,it,g.worn.get((m['n'],sl))) for m in M.values() if m['done'] for sl,it in m['o'] if g.worn.get((m['n'],sl))!=it]; wrong+=bool(w); (wrong<4 and w) and print(w[:2])
print('1500 sessions,',loads,'garments: sessions with a violation',bad,'| unfinished',notdone,'| wrong outfit',wrong,'| stuck',stuck)
# crash loop
R=random.Random(5); outs=[[(1,'p1'),(2,'m7'),(3,'m8'),(4,'m9')],[(1,'p2')],[(2,'m3')],[]]; disk=dict(skipped=[],loading=[])
for visit in (1,2,3):
    g,d,M=session(R,disk,0,'m8',300,False,outs); print('visit',visit,'crashed' if g.crashed else 'fine, window 1 wears '+str(sorted(v for (n,s),v in g.worn.items() if n==M[0]['n'])),disk)
for n in(3,9):
  g,d,M=session(random.Random(1),dict(skipped=[],loading=[]),0,None,400,False,[[(i,'m%d'%i) for i in range(n)],[(1,'p1')],[(1,'p2')],[(1,'p3')]]); print(n,'modded garments: window 1 ready after about',M[0]['at'],'s')

bad=st=0
_G=Game
class Deaf(_G): deaf=1
Game=Deaf
for seed in range(300):
    g,d,M=session(random.Random(seed),dict(skipped=[],loading=[]),.03,None,900); bad+=bool([v for v in g.viol if v[0]!='g']); st+=d.stuck
    if g.viol and bad<3: print(seed,g.viol[0])
print('loads that cannot be cancelled: 300 sessions, stuck',st,'violations',bad)
