"""0.9.47: puts the slimmer head shapes (worked out by fit.py against five balaclavas and turtlenecks) into the head models.
python fit_heads.py <fh_mannequin_X_head.mesh.json> <new_X.npz>   edits the JSON in place: positions and normals only"""
import json,sys,base64,numpy as np
f,z=sys.argv[1:3]; d=json.load(open(f)); R=d['Data']['RootChunk']; b=R['renderResourceBlob']['Data']; h=b['header']; buf=bytearray(base64.b64decode(b['renderBuffer']['Bytes']))
assert len(h['renderChunkInfos'])==1; c=h['renderChunkInfos'][0]; n=c['numVertices']; Z=np.load(z); P,N=Z['P'],Z['N']; assert len(P)==n
s=np.array([h['quantizationScale'][k] for k in 'XYZ']); o=np.array([h['quantizationOffset'][k] for k in 'XYZ'])
q=np.round((P-o)/s*32767); assert np.abs(q).max()<=32767; q=q.astype('<i2')
E=[e for e in c['chunkVertices']['vertexLayout']['elements']['Elements']]; st=c['chunkVertices']['vertexLayout']['slotStrides']['Elements']; off=c['chunkVertices']['byteOffsets']['Elements']
ne=next(e for e in E if e['usage']=='PS_Normal'); k=ne['streamIndex']; assert ne['type']=='PT_Dec4' and next(e for e in E if e['streamIndex']==k)['usage']=='PS_Normal'
old=[]; 
for i in range(n):
    a=off[0]+i*st[0]; buf[a:a+6]=q[i].tobytes()
    a=off[k]+i*st[k]; v=int.from_bytes(buf[a:a+4],'little'); old.append([((v>>(10*j))&1023)/1023*2-1 for j in range(3)])
    w=(v>>30)<<30
    for j in range(3): w|=int(round((float(N[i][j])+1)/2*1023))<<(10*j)
    buf[a:a+4]=w.to_bytes(4,'little')
dot=(np.array(old)*N).sum(1); print(f,'normals agree with the old ones: min',dot.min().round(2),'mean',dot.mean().round(3))
b['renderBuffer']['Bytes']=base64.b64encode(bytes(buf)).decode(); json.dump(d,open(f,'w'))
