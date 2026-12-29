"""Makes our own bathroom props for archive_build/props from game files turned into JSON with WolvenKit:
fh_dome_light.mesh (from kitsch_hanging_lamp_a) and fh_toilet.ent / fh_toilet.app (from the game's toilet).
Usage: python props_bathroom.py <kitsch_hanging_lamp_a.mesh.json> <toilet.app.json> <toilet.ent.json> <output folder>; then deserialize the output with WolvenKit."""
import base64,json,os,sys
import numpy as np
lamp,app,ent,out=sys.argv[1:5]; os.makedirs(out,exist_ok=True)

# --- Dome light: the hanging lamp's glowing bulb becomes a dome, its metal shade a thin plate behind it. Origin on the ceiling, dome hangs down.
R,DEPTH,PLATE,THICK=.15,.08,.175,.012
d=json.load(open(lamp)); root=d['Data']['RootChunk']; b=root['renderResourceBlob']['Data']; h=b['header']; buf=bytearray(base64.b64decode(b['renderBuffer']['Bytes']))
S=np.array([h['quantizationScale'][k] for k in 'XYZ']); O=np.array([h['quantizationOffset'][k] for k in 'XYZ'])
NS=np.array([.2,.2,.05]); NO=np.array([0,0,-.045])
for n,c in enumerate(h['renderChunkInfos']):
    vo=c['chunkVertices']['byteOffsets']['Elements'][0]; st=c['chunkVertices']['vertexLayout']['slotStrides']['Elements'][0]//2; nv=c['numVertices']
    a=np.frombuffer(buf,'<i2',nv*st,vo).reshape(nv,st).copy(); p=a[:,:3]/32767.*S+O
    if n%2:                                   # bulb
        z0,z1=p[:,2].min(),p[:,2].max(); r=np.hypot(p[:,0],p[:,1]).max(); q=np.c_[p[:,:2]*R/r,-THICK*.5+(p[:,2]-z1)*DEPTH/(z1-z0)]
    else:                                     # shade, with its cord pushed into the plate
        r=np.hypot(p[:,0],p[:,1]).max(); z=np.clip(p[:,2],p[:,2].min(),-.95); q=np.c_[p[:,:2]*PLATE/r,-THICK*(-.95-z)/(-.95-z.min())]
    a[:,:3]=np.round((q-NO)/NS*32767).clip(-32767,32767).astype('<i2'); buf[vo:vo+nv*st*2]=a.tobytes()
b['renderBuffer']['Bytes']=base64.b64encode(bytes(buf)).decode()
for i,k in enumerate('XYZ'): h['quantizationScale'][k]=float(NS[i]); h['quantizationOffset'][k]=float(NO[i])
lo,hi=(-PLATE,-PLATE,-DEPTH-THICK),(PLATE,PLATE,0.)
for i,k in enumerate('XYZ'): root['boundingBox']['Min'][k]=lo[i]; root['boundingBox']['Max'][k]=hi[i]
json.dump(d,open(f'{out}/fh_dome_light.mesh.json','w'))

# --- Toilet: the game keeps seat, lid and flush panel as physics parts. In our room (turned 180 degrees) their offsets were applied
# without the turn, which put the seat 22 cm too far back. Here they are plain mesh parts, which follow the toilet.
OLD='base\\\\gameplay\\\\devices\\\\home_appliances\\\\toilet\\\\appearances\\\\toilet.app'; NEW='fashion_house\\\\props\\\\fh_toilet.app'
DROP=('filterData','filterDataSource','simulationType','startInactive','useResourceSimulationType','visibilityAnimationParam')
d=json.load(open(app)); r=d['Data']['RootChunk']; r['appearances']=[a for a in r['appearances'] if a['Data']['name']['$value']=='rich']; assert len(r['appearances'])==1
A=r['appearances'][0]['Data']; n=0
for L in (A['components'],A['compiledData']['Data']['Chunks']):
    for c in L:
        nm=c.get('name',{}).get('$value')
        if nm in('seat','lid','panel'):
            c['$type']='entMeshComponent'; n+=1
            for k in DROP: c.pop(k,None)
            if nm=='panel': c['localTransform']['Position']['y']['Bits']=0   # on the wall, not 15 cm inside it
assert n==6,n
json.dump(d,open(f'{out}/fh_toilet.app.json','w'))
s=open(ent).read(); assert s.count(OLD)>=1; d=json.loads(s.replace(OLD,NEW)); r=d['Data']['RootChunk']
r['appearances']=[a for a in r['appearances'] if a['name']['$value']=='toilet_rich']; r['defaultAppearance']['$value']='toilet_rich'
json.dump(d,open(f'{out}/fh_toilet.ent.json','w'))
