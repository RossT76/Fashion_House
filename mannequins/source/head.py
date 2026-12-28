from load import *
from scipy.interpolate import CubicSpline
import json,sys,collections,struct
from pygltflib import *
ROW={'wa':[(1.548,.011,1.545,.104,.066),(1.562,.006,1.565,.096,.050),(1.572,-.004,1.585,.089,.0465),(1.578,-.022,1.600,.084,.0485),(1.582,-.042,1.615,.082,.053),(1.590,-.057,1.630,.084,.0575),(1.603,-.066,1.647,.090,.062),(1.625,-.073,1.668,.098,.067),(1.650,-.076,1.690,.106,.071),(1.680,-.076,1.710,.109,.0735),(1.710,-.074,1.730,.109,.074),(1.735,-.070,1.748,.106,.072),(1.757,-.060,1.765,.099,.067),(1.776,-.045,1.779,.087,.058),(1.790,-.026,1.790,.070,.045),(1.798,-.004,1.797,.048,.026),(1.8005,.0215,1.8005,.0225,.0008)],
'ma':[(1.548,-.006,1.548,.120,.086),(1.562,-.013,1.565,.111,.067),(1.571,-.022,1.585,.104,.0605),(1.577,-.037,1.600,.099,.0605),(1.582,-.053,1.615,.097,.0625),(1.591,-.066,1.630,.098,.065),(1.606,-.074,1.647,.102,.069),(1.628,-.080,1.668,.109,.0735),(1.653,-.083,1.690,.116,.077),(1.683,-.083,1.710,.120,.079),(1.713,-.081,1.732,.120,.079),(1.740,-.075,1.752,.115,.0775),(1.763,-.065,1.770,.107,.073),(1.782,-.050,1.785,.094,.064),(1.796,-.030,1.796,.076,.050),(1.804,-.007,1.804,.053,.029),(1.8065,.0225,1.8065,.0235,.0008)]}
BODY={'wa':'g/base/characters/common/base_bodies/woman_average/t0_000_wa_base__full.glb','ma':'g/base/characters/common/base_bodies/man_average/t0_000_ma_base__full.glb'}
HEAD={'wa':'g/base/characters/head/wa/h0_009_wa_c__young/h0_009_wa_c__young.glb','ma':'g/base/characters/head/ma/h0_074_ma_c__wa_009/h0_074_ma_c__wa_009.glb'}
def build(s,NR=52):
    g,J,ibm,S=load(BODY[s]); d=S['submesh_01_LOD_1']; P=d['POSITION']
    # ordered top loop
    q=np.round(P,5); u,first,inv=np.unique(q,axis=0,return_index=True,return_inverse=True); inv=inv.ravel(); F=inv[d['idx']]; e=collections.Counter()
    for t in F:
        for a,b in((0,1),(1,2),(2,0)): e[tuple(sorted((t[a],t[b])))]+=1
    adj=collections.defaultdict(list)
    for (a,b),c in e.items():
        if c==1: adj[a].append(b);adj[b].append(a)
    seen=set();loops=[]
    for v in adj:
        if v in seen: continue
        L=[v];seen.add(v)
        while True:
            n=[x for x in adj[L[-1]] if x not in seen]
            if not n: break
            L.append(n[0]);seen.add(n[0])
        loops.append(L)
    L=max(loops,key=lambda l:u[l][:,1].mean()); assert len(L)==42
    # normals/weights averaged over duplicate verts
    Wj=np.zeros((len(u),len(J)));N=np.zeros((len(u),3));cnt=np.zeros(len(u))
    for k in range(len(P)):
        N[inv[k]]+=d['NORMAL'][k];cnt[inv[k]]+=1
        for a in('0','1'):
            if 'JOINTS_'+a in d:
                for j,w in zip(d['JOINTS_'+a][k],d['WEIGHTS_'+a][k]): Wj[inv[k],j]+=w
    ring=P[first][L]; rn=N[L]/np.linalg.norm(N[L],axis=1,keepdims=True); rw=Wj[L]/Wj[L].sum(1,keepdims=True)
    # start at front (min z), go so that x increases first
    st=int(np.argmin(ring[:,2]+abs(ring[:,0])*3)); ring=np.roll(ring,-st,0);rn=np.roll(rn,-st,0);rw=np.roll(rw,-st,0)
    if ring[3,0]<0: ring=np.r_[ring[:1],ring[:0:-1]];rn=np.r_[rn[:1],rn[:0:-1]];rw=np.r_[rw[:1],rw[:0:-1]]
    mid=lambda a:np.stack([a,(a+np.roll(a,-1,0))/2],1).reshape(-1,a.shape[1])
    ring,rn,rw=mid(ring),mid(rn),mid(rw); rn/=np.linalg.norm(rn,axis=1,keepdims=True); M=len(ring)
    c=ring.mean(0); hw=abs(ring[:,0]).max(); hz=(ring[:,2].max()-ring[:,2].min())/2; cz=(ring[:,2].max()+ring[:,2].min())/2
    th0=np.unwrap(np.arctan2(ring[:,0]/hw,-(ring[:,2]-cz)/hz)); th0-=th0[0]; thu=np.arange(M)*2*np.pi/M
    R=np.array(ROW[s]); f=ring[0]; b=ring[M//2]
    R=np.r_[[[f[1],f[2],b[1],b[2],hw]],R]
    key=np.r_[0,np.cumsum(np.sqrt((np.diff(R[:,:2],axis=0)**2).sum(1)+(np.diff(R[:,2:4],axis=0)**2).sum(1)+np.diff(R[:,4])**2))]
    from scipy.interpolate import PchipInterpolator
    cs=PchipInterpolator(key,R); t=np.linspace(0,1,NR+1)*key[-1]
    from scipy.ndimage import gaussian_filter1d
    X=cs(t); Xs=gaussian_filter1d(X,1.3,axis=0,mode='nearest'); wgt=np.clip(np.minimum(np.arange(NR+1)/4,(NR-np.arange(NR+1))/4),0,1)[:,None]; X=X*(1-wgt)+Xs*wgt
    rings=[ring]
    for i in range(1,NR):
        yf,zf,yb,zb,w=X[i]; k=np.clip(i/(NR*.22),0,1); k=k*k*(3-2*k); th=th0*(1-k)+thu*k
        co,si=np.cos(th),np.sin(th); n=2.0
        x=w*si; m=(1-co)/2; z=zf*(1-m)+zb*m; y=yf*(1-m)+yb*m
        # widest point sits slightly toward the back for a natural head shape
        ideal=np.stack([x,y,z],1)
        # residual of true loop from its own ideal ellipse fades out
        if i==1 or True:
            yf0,zf0,yb0,zb0,w0=X[0]; m0=(1-np.cos(th0))/2; id0=np.stack([w0*np.sin(th0),yf0*(1-m0)+yb0*m0,zf0*(1-m0)+zb0*m0],1)
            k2=np.clip(i/(NR*.2),0,1); ideal=ideal+(ring-id0)*(1-k2)**2*(1+2*k2)
        rings.append(ideal)
    # neck base: follow the game's own neck surface, then ease into the plain head
    from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    _,_,_,HS=load(HEAD[s]); hd=HS['submesh_00_LOD_1']; bv=BVHTree.FromPolygons([tuple(map(float,p)) for p in hd['POSITION']],[tuple(map(int,t)) for t in hd['idx']])
    A=np.array(rings); KN=next(i for i in range(NR) if A[i][:,1].min()>1.560)
    for i in range(1,KN):
        a=i/KN; A[i]=ring*(1-a)+A[KN]*a
    for it in range(3):
        for i in range(1,KN+3):
            k=1.0 if i<KN-2 else max(0,(KN+3-i)/5.)
            sn=np.array([bv.find_nearest(Vector(tuple(map(float,p))))[0] for p in A[i]]); A[i]=A[i]*(1-k)+sn*k
        if it<2:
            B=A.copy(); B[1:KN+5]=(A[0:KN+4]+2*A[1:KN+5]+A[2:KN+6])/4; A=B   # even out spacing
    B=A.copy()
    for _i in range(4):
        B[KN-3:KN+8]=(B[KN-4:KN+7]+2*B[KN-3:KN+8]+B[KN-2:KN+9])/4
    A=B
    A=np.stack([(np.roll(r,1,0)+2*r+np.roll(r,-1,0))/4 if i>0 else r for i,r in enumerate(A)])
    # exact left/right symmetry above the seam
    mir=(-np.arange(M))%M
    for i in range(1,NR): A[i]=(A[i]+A[i][mir]*np.array([-1,1,1]))/2
    rings=list(A)
    V=np.concatenate(rings+[np.array([[0,X[-1][0],(X[-1][1]+X[-1][3])/2]])]); T=[]
    for i in range(NR-1):
        for j in range(M):
            a,b_,c_,d_=i*M+j,i*M+(j+1)%M,(i+1)*M+(j+1)%M,(i+1)*M+j; T+=[(a,b_,c_),(a,c_,d_)]
    top=len(V)-1
    for j in range(M): T.append(((NR-1)*M+j,(NR-1)*M+(j+1)%M,top))
    T=np.array(T)
    fn=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]); ctr=np.array([0,1.68,.02])
    if (fn*(V[T].mean(1)-ctr)).sum()<0: T=T[:,::-1]; fn=-fn
    nn=np.zeros_like(V); [np.add.at(nn,T[:,k],fn) for k in range(3)]; nn/=np.linalg.norm(nn,axis=1,keepdims=True)
    for i in range(3):
        k=(1-i/3); q=nn[i*M:(i+1)*M]*(1-k)+rn*k; nn[i*M:(i+1)*M]=q/np.linalg.norm(q,axis=1,keepdims=True)
    return V,T,nn,rw,J,ibm,M,NR,(P,d)
if __name__=='__main__':
    for s in('wa','ma'):
        V,T,n,rw,J,ibm,M,NR,_=build(s); print(s,len(V),len(T),V.min(0).round(3),V.max(0).round(3),'loop bones',{J[k]:round(float(rw[:,k].max()),2) for k in np.where(rw.max(0)>.01)[0]})
        np.savez(f'head_{s}.npz',V=V,T=T,n=n)
