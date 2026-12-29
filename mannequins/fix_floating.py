"""0.9.28: stops window models being drawn above their real position. Run on both mannequin .ent files as WolvenKit JSON:
python fix_floating.py <fh_mannequin_female.ent.json> <fh_mannequin_male.ent.json>   (edits them in place; then deserialize and pack)
The game drew the body higher than the entity (log: position exactly on the floor, yet it looked raised from the street). A display dummy needs none of this:
 - the skeleton hung from 'visualOffset', which moves the drawn body away from the entity: now it hangs from the entity itself
 - moveMotionPlanner 'snapToGround': off
 - skeleton detail forced to the near version at every distance, because it looked right from near by"""
import json,sys
for f in sys.argv[1:]:
    d=json.load(open(f)); R=d['Data']['RootChunk']; n=[0,0,0]
    lists=[R['compiledData']['Data']['Chunks'],R.get('components',[])]
    ids=set()
    for L in lists:
        for c in L:
            p=(c or {}).get('parentTransform') or {}
            if (p.get('Data') or {}).get('bindName',{}).get('$value')=='visualOffset': ids.add(p['HandleId'])
    for L in lists:
        for c in L:
            p=(c or {}).get('parentTransform') or {}
            if p.get('HandleId') in ids or p.get('HandleRefId') in ids: c['parentTransform']=None; n[0]+=1; print('  unhung',c['$type'],c['name']['$value'])
            if c['$type']=='moveMotionPlannerComponent': c['snapToGround']=0; n[1]+=1
            if c['$type']=='entAnimatedComponent' and c['name']['$value']=='root': c['clientForcedLod']=0; n[2]+=1
    assert min(n)>0,n
    s=json.dumps(d); assert all(f'"HandleRefId": "{i}"' not in s for i in ids); open(f,'w').write(s); print(f,n)
