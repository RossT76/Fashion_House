"""Makes motionless copies of three of the game's standing animations, for women and men (archive_build/props/fh_<woman|man>_<name>.anims).
Every movement key is given the value of the first one, so nothing sways. Photo mode poses are single pictures already and are used as they are.
Usage: python build_pose_anims.py <folder with the game's interactive_scene .anims.json files, holding female_average/ and male_average/> <WolvenKit.CLI.dll> <work folder>"""
import base64,json,os,shutil,struct,subprocess,sys
SRC,WK,T=sys.argv[1:4]; H=os.path.dirname(os.path.abspath(__file__))
def P(s,p): return f'{SRC}/{s}_average/interactive_scene/generic_{s}_average__stand__{p}__01.anims.json'
JOBS=[('woman','natural',P('female','2h_on_sides'),'stand__2h_on_sides__01__shuffle__05'),('woman','hand_on_hip',P('female','rh_on_hip'),'stand__rh_on_hip__01'),('woman','hands_on_hips',P('female','2h_on_hip'),'stand__2h_on_hip__01'),
      ('man','natural',P('male','2h_on_sides'),'stand__2h_on_sides__01'),('man','hand_on_hip',P('male','rh_on_hip'),'stand__rh_on_hip__01'),('man','hands_on_hips',P('male','2h_on_hip'),'stand__2h_on_hip__01')]
def still(b,raw):
    raw=bytearray(raw); p=0; first={}
    for i in range(int(b['numAnimKeys'])):          # time, bone (13 bits) + kind (2) + sign (1), 3 packed values
        t,bone,*v=struct.unpack_from('<5H',raw,p); k=bone&0x7fff
        if k not in first: assert t==0,(k,t); first[k]=(bone,*v)
        struct.pack_into('<4H',raw,p+2,*first[k]); p+=10
    first={}
    for i in range(int(b['numAnimKeysRaw'])):       # the same with three plain numbers
        t,bone,x,y,z=struct.unpack_from('<HH3f',raw,p); k=bone&0x7fff
        if k not in first: assert t==0,(k,t); first[k]=(bone,x,y,z)
        struct.pack_into('<H3f',raw,p+2,*first[k]); p+=16
    p+=16*int(b['numConstAnimKeys']); first={}
    for i in range(int(b['numTrackKeys'])):         # weights
        t,tr,val=struct.unpack_from('<HHf',raw,p)
        assert tr<int(b['numTracks']) and -10<val<200,(i,t,tr,val)
        first.setdefault(tr,val); struct.pack_into('<f',raw,p+4,first[tr]); p+=8
    assert p+8*int(b['numConstTrackKeys'])==len(raw),(p,len(raw)); return bytes(raw)
shutil.rmtree(T,ignore_errors=True); os.makedirs(T)
for g,n,f,a in JOBS:
    d=json.load(open(f,encoding='utf-8')); r=d['Data']['RootChunk']
    keep=[x for x in r['animations'] if x['Data']['animation']['Data']['name']['$value']==a]; assert len(keep)==1
    an=keep[0]['Data']['animation']['Data']; b=an['animBuffer']['Data']; raw=still(b,base64.b64decode(b['tempBuffer']['Bytes'])); s=base64.b64encode(raw).decode()
    b['tempBuffer']['Bytes']=s; b['dataAddress'].update(fsetInBytes=0,unkIndex=0,zeInBytes=len(raw)); an['name']['$value']='fh_'+n; an['motionExtraction']=None; keep[0]['Data']['events']=None
    r['animations']=keep; c=r['animationDataChunks'][0]; c['buffer']['Bytes']=s; r['animationDataChunks']=[c]; d['Header']['ArchiveFileName']=''
    o=f'fh_{g}_{n}.anims'; json.dump(d,open(f'{T}/{o}.json','w'))
    q=subprocess.run(['dotnet',WK,'convert','deserialize',f'{T}/{o}.json','-v','Minimal'],capture_output=True,text=True); print(o,len(raw),q.stdout[-160:].strip())
    shutil.copy(f'{T}/{o}',f'{H}/archive_build/props/{o}')
