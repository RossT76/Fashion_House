"""Build FashionHouse.archive on any machine: runs build_archive.py with templates taken from the current packed sector, then converts and packs with WolvenKit 9.1.1.
Usage: python pack.py <repo folder> <WolvenKit.CLI.dll> <work folder>"""
import copy,hashlib,importlib.util,json,os,shutil,subprocess,sys
R,WK,T=[os.path.abspath(a) for a in sys.argv[1:4]]; V=['-v','Minimal']
def wk(*a):
    o=subprocess.run(['dotnet',WK,*a],capture_output=True,text=True); 
    if o.returncode or 'Error' in o.stdout: print(o.stdout[-1500:],o.stderr[-500:]); sys.exit('WolvenKit failed')
def load(p): return json.load(open(p,encoding='utf-8'))
shutil.rmtree(T,ignore_errors=True); os.makedirs(T)
src=os.path.join(R,'archive_build','raw','fashion_house'); cur=os.path.join(T,'cur'); shutil.copytree(src,cur); wk('convert','serialize',cur,*V)
S='sectors/studio.streamingsector.json'; B='all.streamingblock.json'; D='custom_devices.devices.json'
sec=load(f'{cur}/{S}'); rc=sec['Data']['RootChunk']; old={}
for x in rc['nodeData']['Data']: old.setdefault(rc['nodes'][x['NodeIndex']]['Data']['$type'],x)
tpl=copy.deepcopy(sec); tpl['Data']['RootChunk']['nodeData']={'Data':[{'globalNodeId':{}}]}; json.dump(tpl,open(f'{T}/tpl.json','w'))
spec=importlib.util.spec_from_file_location('ba',os.path.join(R,'build_archive.py')); ba=importlib.util.module_from_spec(spec); spec.loader.exec_module(ba)
ba.WB_JSON=os.path.join(R,'worldbuilder','FashionHouse_v1.json'); ba.BREW_SECTOR=f'{T}/tpl.json'; ba.BREW_BLOCK=f'{cur}/{B}'; ba.BREW_DEVICES=f'{cur}/{D}'; ba.STAGE_DIR=f'{T}/raw'; ba.OUT_ARCHIVE_DIR=f'{T}/out'; ba.main()
P=f'{T}/raw/fashion_house'; new=load(f'{P}/{S}'); nr=new['Data']['RootChunk']; refs={ba.fnv1a64(r['$value']):r['$value'] for r in nr['nodeRefs']}; out=[]
for nd in nr['nodeData']['Data']:
    i=int(nd['nodeIdx']); ty=nr['nodes'][i]['Data']['$type']; e=copy.deepcopy(old.get(ty) or old['worldDeviceNode']); tr=nd['transform']; h=nd['globalNodeId']['hash']
    e.update(NodeIndex=i,Position=tr['position'],Orientation=tr['orientation'],Scale=nd['scale'],Pivot=nd['streamingRefPoint'],MaxStreamingDistance=nd['secondaryRefPointDistance'],UkFloat1=nd['streamingDistance'])
    e['Bounds']={'$type':'Box','Max':tr['position'],'Min':tr['position']}
    e['QuestPrefabRefHash']={'$type':'NodeRef','$storage':'string','$value':refs[h]} if h in refs else {'$type':'NodeRef','$storage':'uint64','$value':h}
    if h in refs: e['Uk10']=1040 if ty=='worldMeshNode' else 1056
    out.append(e)
nr['nodeData']={**rc['nodeData'],'Data':out} if isinstance(rc['nodeData'],dict) else out; nr['persistentNodes']=rc['persistentNodes']
json.dump(new,open(f'{P}/{S}','w')); wk('convert','deserialize',P,*V)
js=[os.path.join(d,f) for d,_,fs in os.walk(P) for f in fs if f.endswith('.json')]
for f in js: os.remove(f)
shutil.copytree(os.path.join(R,'archive_build','props'),f'{P}/props')   # our own models
wk('pack',f'{T}/raw','-o',f'{T}/out',*V); print(os.listdir(f'{T}/out'))
