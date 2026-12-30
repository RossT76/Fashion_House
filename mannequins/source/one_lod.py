"""0.9.52: gives a mannequin body one version for every distance, as V's own body has.
Clothing mods hide body pieces by number (ArchiveXL tags such as hide_Feet = piece 7). The NPC body has 11 pieces for near by and 33 more
for further away, so a hidden foot came back from a distance and its raised heel stuck out of flat boots.
python one_lod.py <fh_mannequin_X_body.mesh.json>   edits it in place; then deserialize and pack"""
import json,sys
for f in sys.argv[1:]:
    d=json.load(open(f)); R=d['Data']['RootChunk']; h=R['renderResourceBlob']['Data']['header']; C=h['renderChunkInfos']
    n=sum(c['lodMask']==1 for c in C); N=len(C); assert all(c['lodMask']==1 for c in C[:n]) and n<N
    h['renderChunkInfos']=C[:n]; h['renderLODs']=h['renderLODs'][:1]; assert len(h['topology'])==N; h['topology']=h['topology'][:n]
    R['lodLevelInfo']=R['lodLevelInfo'][:1]
    for a in R['appearances']: assert len(a['Data']['chunkMaterials'])==N; a['Data']['chunkMaterials']=a['Data']['chunkMaterials'][:n]
    for p in R['parameters']: assert p['Data']['$type']=='meshMeshParamGarmentSupport'; p['Data']['chunkCapVertices']=p['Data']['chunkCapVertices'][:n]
    json.dump(d,open(f,'w')); print(f,N,'->',n)
