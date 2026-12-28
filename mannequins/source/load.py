import numpy as np
from pygltflib import GLTF2
CT={5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def acc(g,i):
    a=g.accessors[i]; b=g.bufferViews[a.bufferView]; blob=g.binary_blob(); n=NC[a.type]; dt=np.dtype(CT[a.componentType])
    o=(b.byteOffset or 0)+(a.byteOffset or 0); st=b.byteStride or n*dt.itemsize
    r=np.lib.stride_tricks.as_strided(np.frombuffer(blob,dt,offset=o,count=((a.count-1)*st+n*dt.itemsize)//dt.itemsize),(a.count,n),(st,dt.itemsize)).copy()
    return r.astype('f4')/np.iinfo(dt).max if a.normalized else r
def load(f):
    g=GLTF2().load(f); s=g.skins[0]; J=[g.nodes[j].name for j in s.joints]; ibm=acc(g,s.inverseBindMatrices).reshape(-1,4,4).transpose(0,2,1)
    S={}
    for m in g.meshes:
        p=m.primitives[0]; d={k:acc(g,v) for k,v in vars(p.attributes).items() if v is not None}; d['idx']=acc(g,p.indices).reshape(-1,3)
        if p.targets: d['gs']=acc(g,p.targets[0]['POSITION'] if isinstance(p.targets[0],dict) else p.targets[0].POSITION)
        S[m.name]=d
    return g,J,ibm,S
