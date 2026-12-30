import bpy,sys,json,base64,struct,numpy as np
sys.path.insert(0,'/tmp'); from geo import load
from mathutils import Vector
from mathutils.bvhtree import BVHTree
def tree(f):
    V=[];F=[];o=0
    for v,i in load(f'/tmp/sc/j/{f}.mesh.json'): V.append(v);F.append(i+o);o+=len(v)
    V=np.vstack(V);F=np.vstack(F); return BVHTree.FromPolygons(V.tolist(),F.tolist())
def need(P,T,gap,s,NN=None):
    """how far (m) each point must go in, to lie 'gap' under the garment"""
    out=np.zeros(len(P))
    for i,p in enumerate(P):
        best=None
        nv=Vector(NN[i].tolist())
        for q,n,_,d in T.find_nearest_range(Vector(p.tolist()),.012):
            if n.dot(nv)<0: n=-n
            if n.dot(nv)<.6: continue
            v=Vector(p.tolist())-q; h=v.dot(n); lat=(v-n*h).length
            if lat>.004: continue
            if best is None or h<best: best=h      # the outermost layer counts: what matters is that the head is not seen
        if best is not None: out[i]=max(0,best+gap)
    return out
RC={}
def AX(z,s): return float(np.interp(z,RC[s][0],RC[s][1]))
def run(g,s,names,gap=.0025,rows=52,M=84):
    P,F=load(f'/tmp/sc/j/fh_mannequin_{g}_head.mesh.json')[0]; P0=P.copy()
    zs=np.linspace(P[:,2].min(),P[:,2].max(),25); c=[]
    for a in zs:
        k=abs(P[:,2]-a)<.008; c.append((P[k][:,1].min()+P[k][:,1].max())/2)
    RC[s]=(zs,np.array(c))
    # neighbours
    nb=[set() for _ in P]
    for t in F:
        for a in t: nb[a].update(t)
    nb=[np.array(list(x)) for x in nb]
    fn=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); 
    def normals(P):
        fn=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); n=np.zeros_like(P); [np.add.at(n,F[:,k],fn) for k in range(3)]; n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-12
        if (n*(P-P.mean(0))).sum()<0: n=-n
        return n
    Ts={k:tree(k) for k in names}
    print(g,'before:',{k:(int((d>gap).sum()),round(float(d.max()*1000-gap*1000),1)) for k in names for d in [need(P,Ts[k],gap,s,normals(P))]})
    seam=np.clip((P0[:,2]-P0[:,2].min())/.03,0,1)       # leave the ring that joins the body alone
    edge=np.zeros(len(P),bool)
    cnt={}
    for t in F:
        for a,b in((0,1),(1,2),(2,0)): e=tuple(sorted((t[a],t[b]))); cnt[e]=cnt.get(e,0)+1
    for (a,b),c in cnt.items():
        if c==1: edge[a]=edge[b]=True
    hop=np.full(len(P),99); hop[edge]=0
    for _ in range(8): hop=np.array([min(hop[i],hop[nb[i]].min()+1) for i in range(len(P))])
    w=np.clip((hop-1)/5,0,1)
    M=84; mir=np.array([ (k//M)*M+(-(k%M))%M if k<len(P)-1 else k for k in range(len(P))]); print('  symmetric order ok:',np.abs(P0[mir]*[-1,1,1]-P0).max().round(5))
    D=np.zeros(len(P)); N0=normals(P0)
    for it in range(14):
        NNN=normals(P); d=np.max([need(P,T,gap,s,NNN) for T in Ts.values()],0); d=np.maximum(d,d[mir])
        D=D+d*1.05*w
        for _ in range(12 if it<11 else 3): D=np.array([D[nb[i]].mean() for i in range(len(P))])*np.where(w>0,1,0)
        P=P0-N0*(D*w)[:,None]
    print(g,'after:',{k:(int((d>gap).sum()),round(float(d.max()*1000-gap*1000),1)) for k in names for d in [need(P,Ts[k],gap,s,normals(P))]},'moved mm max',(np.linalg.norm(P-P0,axis=1).max()*1000).round(1),'mean',(np.linalg.norm(P-P0,axis=1).mean()*1000).round(1),'edge moved',np.abs((P-P0)[edge]).max())
    return P,normals(P),F
if __name__=='__main__':
    for g,s in(('female','w'),('male','m')):
        names=[f'b_{k}_balaclava_{s}' for k in('netrunner','military','main')]+[f'bal_base_{s}']+(['tn_tpp','swim_w'] if s=='w' else ['tnm_tpp'])
        P,N,F=run(g,s,names); np.savez(f'/tmp/sc/new_{g}.npz',P=P,N=N,F=F)
