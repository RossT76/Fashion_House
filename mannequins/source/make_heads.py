import bpy
from head import *
import os,shutil
from scipy.spatial.transform import Rotation as Rot
G='fashion_house/mannequins'
def pad(b): return b+b'\0'*(-len(b)%4)
def make(s,out):
    V,T,n,rw,J,ibm,M,NR,_=build(s)
    hg,hJ,hibm,_=load(HEAD[s])
    want=[i for i in range(len(J)) if rw[:,i].max()>1e-3]; names=[J[i] for i in want]
    ib={J[i]:ibm[i] for i in range(len(J))}; ib['Head']=hibm[hJ.index('Head')]
    for b in('Neck','Neck1','Head'):
        if b not in names: names.append(b)
    K=len(names); W=np.zeros((len(V),K)); lo=np.zeros((M,K)); lo[:,:len(want)]=rw[:,want]
    e=lambda b:np.eye(K)[names.index(b)]
    KN=next(i for i in range(NR) if V[i*M:(i+1)*M,1].min()>1.560); H=KN+7
    sm=lambda x:np.clip(x,0,1)**2*(3-2*np.clip(x,0,1))
    for i in range(NR):
        a=sm(i/(KN*.8)); w=lo*(1-a)+((e('Neck')+e('Neck1'))/2)*a
        b=sm((i-KN*.5)/(H-KN*.5)); w=w*(1-b)+e('Head')*b
        W[i*M:(i+1)*M]=w
    W[-1]=e('Head')
    order=np.argsort(-W,axis=1)[:,:8]; ww=np.take_along_axis(W,order,1); ww[ww<.004]=0; ww/=ww.sum(1,keepdims=True); order[ww==0]=0
    if K<8: order=np.pad(order,((0,0),(0,8-K)));ww=np.pad(ww,((0,0),(0,8-K)))
    # cylindrical UVs and tangents
    ang=np.r_[np.tile(np.arange(M)/M,NR),.5]; uv=np.stack([ang,np.r_[np.repeat(np.arange(NR)/NR,M),1]],1).astype('f4')
    tg=np.cross([0,1,0],n); l=np.linalg.norm(tg,axis=1,keepdims=True); tg=np.where(l>1e-3,tg/np.maximum(l,1e-6),[1,0,0]); tg=tg-n*(tg*n).sum(1,keepdims=True); tg/=np.linalg.norm(tg,axis=1,keepdims=True); tg=np.c_[tg,np.ones(len(V))]
    g=GLTF2(); blob=b''; g.asset=Asset(version='2.0'); 
    def add(a,ct,ty,mm=False,target=None):
        nonlocal blob
        b=pad(a.tobytes()); g.bufferViews.append(BufferView(buffer=0,byteOffset=len(blob),byteLength=a.nbytes,target=target)); blob+=b
        g.accessors.append(Accessor(bufferView=len(g.bufferViews)-1,componentType=ct,type=ty,count=len(a) if a.ndim>1 or ty=='SCALAR' else 1,min=a.min(0).tolist() if mm else None,max=a.max(0).tolist() if mm else None)); return len(g.accessors)-1
    at=Attributes(POSITION=add(V.astype('<f4'),5126,'VEC3',True),NORMAL=add(n.astype('<f4'),5126,'VEC3'),TANGENT=add(tg.astype('<f4'),5126,'VEC4'),TEXCOORD_0=add(uv,5126,'VEC2'),TEXCOORD_1=add(uv,5126,'VEC2'),COLOR_0=add(np.ones((len(V),4),'<f4')*np.array([0,0,0,1],'<f4'),5126,'VEC4'),JOINTS_0=add(order[:,:4].astype('<u2'),5123,'VEC4'),WEIGHTS_0=add(ww[:,:4].astype('<f4'),5126,'VEC4'))
    at.JOINTS_1=add(order[:,4:].astype('<u2'),5123,'VEC4'); at.WEIGHTS_1=add(ww[:,4:].astype('<f4'),5126,'VEC4')
    idx=add(T.astype('<u4').ravel(),5125,'SCALAR')
    g.meshes=[Mesh(name='submesh_00_LOD_1',primitives=[Primitive(attributes=at,indices=idx,mode=4)],extras={'materialNames':['white']})]
    # joints as flat nodes at their bind pose
    im=[]
    for b in names:
        m=np.linalg.inv(ib[b]); g.nodes.append(Node(name=b,translation=m[:3,3].astype(float).tolist(),rotation=Rot.from_matrix(m[:3,:3]).as_quat().tolist(),scale=[1.,1.,1.])); im.append(ib[b].T.ravel())
    ibi=add(np.array(im,'<f4'),5126,'MAT4'); g.skins=[Skin(name='Armature',joints=list(range(K)),inverseBindMatrices=ibi)]
    g.nodes.append(Node(name='submesh_00_LOD_1',mesh=0,skin=0)); g.nodes.append(Node(name='Armature',children=list(range(K))))
    g.scenes=[Scene(nodes=[K,K+1])]; g.scene=0; g.buffers=[Buffer(byteLength=len(blob))]; g.set_binary_blob(blob); g.save_binary(out); print(s,names,len(V),len(T))
for s,n in(('wa','female'),('ma','male')):
    os.makedirs('raw/'+G,exist_ok=True); os.makedirs('arc2/'+G,exist_ok=True)
    make(s,f'raw/{G}/fh_mannequin_{n}_head.glb'); shutil.copy(HEAD[s].replace('g/','x/',1).replace('.glb','.mesh'),f'arc2/{G}/fh_mannequin_{n}_head.mesh')
