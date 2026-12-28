import json,copy,os,re,subprocess,shutil
D='fashion_house\\mannequins\\'; O='arc2/fashion_house/mannequins/'; os.makedirs('js',exist_ok=True)
cn=lambda v:{"$type":"CName","$storage":"string","$value":v}
rp=lambda v,f='Default':{"DepotPath":{"$type":"ResourcePath","$storage":"string","$value":v},"Flags":f}
FIN={'white':((.80,.79,.76),0.,.28),'black':((.018,.018,.02),0.,.42),'chrome':((.92,.94,.97),.80,.24),'gold':((.95,.68,.28),.80,.26)}   # not fully metal: the shop has no reflection probe, so pure metal looks black
BJ={'female':'x/base/characters/common/base_bodies/woman_average/t0_000_wa_base__full.mesh.json','male':'x/base/characters/common/base_bodies/man_average/t0_000_ma_base__full.mesh.json'}
hdr=json.load(open(BJ['female']))
lb=hdr['Data']['RootChunk']['localMaterialBuffer']; tpl=next(m for m in lb['materials'])
def save(doc,root,name):
    d={'Header':copy.deepcopy(doc['Header']),'Data':copy.deepcopy({k:v for k,v in doc['Data'].items() if k!='RootChunk'})}; d['Data']['RootChunk']=root
    d['Data']['EmbeddedFiles']=[]
    if 'ArchiveFileName' in d['Header']: d['Header']['ArchiveFileName']=''
    p=O+name+'.json'; json.dump(d,open(p,'w')); return p
files=[]
for f,(c,m,r) in FIN.items():
    mi=copy.deepcopy(tpl); mi['baseMaterial']=rp('engine\\materials\\metal_base.remt'); mi['resourceVersion']=4
    W='engine\\textures\\editor\\white.xbm'
    mi['values']=[{"$type":"rRef:ITexture","BaseColor":rp(W)},{"$type":"Vector4","BaseColorScale":{"$type":"Vector4","X":c[0],"Y":c[1],"Z":c[2],"W":1}},{"$type":"rRef:ITexture","Metalness":rp(W)},{"$type":"Float","MetalnessScale":m},{"$type":"rRef:ITexture","Roughness":rp(W)},{"$type":"Float","RoughnessScale":r}]
    files.append(save(hdr,mi,f'fh_mannequin_{f}.mi'))
for g in('female','male'):
    for part,src in(('body',BJ[g]),('head',O+f'fh_mannequin_{g}_head.mesh.json')):
        doc=json.load(open(src)); r=doc['Data']['RootChunk']; n=len(r['renderResourceBlob']['Data']['header']['renderChunkInfos']); a0=r['appearances'][0]['Data']; r['appearances']=[]
        for i,f in enumerate(FIN):
            a=copy.deepcopy(a0); a['name']=cn(f); a['chunkMaterials']=[cn(f)]*n
            if 'tags' in a: a['tags']=[]
            r['appearances'].append({"HandleId":str(9000+i),"Data":a})
        r['materialEntries']=[{"$type":"CMeshMaterialEntry","index":i,"isLocalInstance":0,"name":cn(f)} for i,f in enumerate(FIN)]
        r['externalMaterials']=[rp(f'{D}fh_mannequin_{f}.mi','Soft') for f in FIN]
        l=r['localMaterialBuffer']; l['materials']=[]; l['rawData']=None; l['rawDataHeaders']=[]; r['localMaterialInstances']=[]
        files.append(save(doc,r,f'fh_mannequin_{g}_{part}.mesh'))
T={'female':('wa','t0_000_pwa_base__full','h0_000_pwa_c__basehead'),'male':('ma','t0_000_pma_base__full','h0_000_pma_c__basehead')}
for g,(s,bn,hn) in T.items():
    doc=json.load(open(f'x/base/characters/appearances/citizen/citizen__nightlife_{s}.app.json')); r=doc['Data']['RootChunk']
    src=None
    for a in sorted(r['appearances'],key=lambda a:len(json.dumps(a))):
        ch=a['Data']['compiledData']['Data']['Chunks']; bod=[c for c in ch if re.search(r'base_bodies.*__full',(c.get('mesh')or{}).get('DepotPath',{}).get('$value') or '') and c['$type']=='entGarmentSkinnedMeshComponent' and c['skinning']['Data']['bindName']['$value']=='root' and c['parentTransform']]
        vc=[c for c in ch if c['$type']=='entVisualControllerComponent']
        if bod and vc: src=(a['Data'],bod[0],vc[0]); break
    d0,b0,v0=src; print(g,'template',d0['name']['$value'],b0['name']['$value'],b0['mesh']['DepotPath']['$value'])
    apps=[]; hid=100
    for i,f in enumerate(FIN):
        def comp(name,mesh,k):
            global_h=hid+i*20+k*4
            c=copy.deepcopy(b0); c['name']=cn(name); c['mesh']=rp(D+mesh); c['meshAppearance']=cn(f); c['chunkMask']='18446744073709551615'; c['id']=str(int(b0['id'])+k*4096+16+i*65536); c['autoHideDistance']=0
            c['parentTransform']['HandleId']=str(global_h); c['skinning']['HandleId']=str(global_h+1); return c
        B=comp(bn,f'fh_mannequin_{g}_body.mesh',0); H=comp(hn,f'fh_mannequin_{g}_head.mesh',1)
        v=copy.deepcopy(v0); v['appearanceDependency']=[{"$type":"entVisualControllerDependency","appearanceName":cn(f),"componentName":x['name'],"mesh":x['mesh']} for x in(B,H)]
        if 'cookedAppearanceData' in v: v['cookedAppearanceData']=rp_none=copy.deepcopy(v['cookedAppearanceData']); 
        v['meshProxy']={"DepotPath":{"$type":"ResourcePath","$storage":"uint64","$value":"0"},"Flags":"Soft"}
        a=copy.deepcopy(d0); a['name']=cn(f); a['partsValues']=[];a['partsOverrides']=[];a['partsMasks']=[]; a['resolvedDependencies']=[rp(D+f'fh_mannequin_{g}_{p}.mesh','Soft') for p in('body','head')]; a['looseDependencies']=[]
        a['proxyMesh']={"DepotPath":{"$type":"ResourcePath","$storage":"uint64","$value":"0"},"Flags":"Soft"}; a['visualTags']={"$type":"redTagList","tags":[cn('Female' if g=='female' else 'Male'),cn('Average')]}; a['inheritedVisualTags']={"$type":"redTagList","tags":[]}
        a['parametersBuffer']={"$type":"entEntityParametersBuffer","parameterBuffers":[]}
        P=a['compiledData']['Data']; P['Chunks']=[B,H,v]; P['CruidDict']={str(j):x['id'] for j,x in enumerate(P['Chunks'])}
        a['compiledData']['BufferId']=str(500+i)
        a['components']=copy.deepcopy(P['Chunks'])
        for x in a['components']:
            for k in('parentTransform','skinning'):
                if isinstance(x.get(k),dict): x[k]['HandleId']=str(int(x[k]['HandleId'])+2)
        apps.append({"HandleId":str(2000+i),"Data":a})
        if i==0: print({k:(v if not isinstance(v,(list,dict)) else (json.dumps(v)[:120])) for k,v in v0.items() if k!='appearanceDependency'},list(a['compiledData']['Data']['CruidDict'].items())[:2])
    r['appearances']=apps; r['commonCookData']={"DepotPath":{"$type":"ResourcePath","$storage":"uint64","$value":"0"},"Flags":"Soft"}
    files.append(save(doc,r,f'fh_mannequin_{g}.app'))
    doc=json.load(open(f'x/base/characters/entities/citizen/citizen__nightlife_{s}.ent.json')); r=doc['Data']['RootChunk']; e0=r['appearances'][0]; r['appearances']=[]
    for f in FIN:
        e=copy.deepcopy(e0); e['name']=cn(f); e['appearanceName']=cn(f); e['appearanceResource']=rp(D+f'fh_mannequin_{g}.app','Soft'); r['appearances'].append(e)
    r['defaultAppearance']=cn('white'); files.append(save(doc,r,f'fh_mannequin_{g}.ent'))
open('files.txt','w').write('\n'.join(files))
