"""Makes motionless copies of three of the game's standing animations, for women and men (archive_build/props/fh_<woman|man>_<name>.anims).
Every movement key is given the value of the first one, so nothing sways.
Also copies the photo mode poses (fh_<woman|man>_photo.anims), which are single pictures already.
In all of them the game's foot-to-ground correction is off (footSnapIkEnabled and the three foot weights): it holds the feet in their first
direction, which twisted the ankles when a model was turned (0.9.38).
The lowest point of the shoes is set level with the floor line in every photo mode pose (LIFT, in mm, worked out from the models: 0.9.53).
Usage: python build_pose_anims.py <folder with the game's interactive_scene .anims.json files, holding female_average/ and male_average/> <folder with photomode__*__idle.anims.json and __action> <WolvenKit.CLI.dll> <work folder>"""
import base64,copy,json,os,shutil,struct,subprocess,sys
SRC,PH,WK,T=sys.argv[1:5]; H=os.path.dirname(os.path.abspath(__file__))
def P(s,p): return f'{SRC}/{s}_average/interactive_scene/generic_{s}_average__stand__{p}__01.anims.json'
PHOTO=['idle_stand_01','idle_stand_03','idle_stand_04','idle_stand_05','idle_stand_06','idle_stand_08','idle_stand_09','idle_posing_01','idle_posing_02']
def photo(s): return {n:'fh_'+n[5:] for n in PHOTO}   # fh_stand_01 ... fh_posing_02
JOBS=[('woman','natural',P('female','2h_on_sides'),{'stand__2h_on_sides__01__shuffle__05':'fh_natural'}),('woman','hand_on_hip',P('female','rh_on_hip'),{'stand__rh_on_hip__01':'fh_hand_on_hip'}),('woman','hands_on_hips',P('female','2h_on_hip'),{'stand__2h_on_hip__01':'fh_hands_on_hips'}),
      ('man','natural',P('male','2h_on_sides'),{'stand__2h_on_sides__01':'fh_natural'}),('man','hand_on_hip',P('male','rh_on_hip'),{'stand__rh_on_hip__01':'fh_hand_on_hip'}),('man','hands_on_hips',P('male','2h_on_hip'),{'stand__2h_on_hip__01':'fh_hands_on_hips'}),
      ('woman','photo',f'{PH}/photomode__female__idle.anims.json',photo('f')),('man','photo',f'{PH}/photomode__male__idle.anims.json',photo('m'))]
# 0.9.53: our name, female source, male source (0 = the same)
MORE=[('thinking','idle_cigarette_03','idle_stand_05'),('hand_at_waist','idle_stand_02','idle_cigarette_02'),('poised','idle_cigarette_02','idle_cigarette_03'),('hand_on_heart','idle_giant_salute',0),('wide_stance','idle__showtime',0),
      ('legs_crossed','idle___mariner_moon',0),('side_stride','idle_planet_mars',0),('looking_out','idle_bizzare_josi',0),('vogue','idle_bizzare_look_at_me',0),('hand_to_head','idle_planet_moon',0),('hand_to_temple','idle_smart',0),
      ('arm_up','idle_planet_venus',0),('arms_overhead','idle_from_nc_with_love',0),('twirl','idle_nighticty_with_love',0),('dancing','idle_dance',0),('pointing','idle_show_off',0),('hand_up','idle_live_v_and_prosper',0),
      ('salute','idle___military_salute',0),('kneeling','idle_cp2020_alt',0)]
for g,s,k in(('woman','female',1),('man','male',2)):
    JOBS+=[(g,'more',f'{PH}/photomode__{s}__idle.anims.json',{m[k] or m[1]:'fh_'+m[0] for m in MORE}),(g,'walk',f'{PH}/photomode__{s}__action.anims.json',{'action_walk':'fh_walking'})]
LIFT={'woman':dict(stand_01=3,stand_03=1,stand_04=1,stand_05=1,stand_06=-2,stand_08=5,stand_09=2,posing_01=5,posing_02=-1,thinking=5,hand_at_waist=6,poised=2,hand_on_heart=10,wide_stance=11,legs_crossed=3,walking=13,side_stride=-2,
                   looking_out=10,vogue=10,hand_to_head=3,hand_to_temple=10,arm_up=10,arms_overhead=10,twirl=-1,dancing=10,pointing=10,hand_up=7,salute=1,kneeling=3),
      'man':dict(stand_01=2,stand_03=5,stand_04=10,stand_05=3,stand_06=2,stand_08=3,stand_09=3,posing_01=17,posing_02=2,thinking=3,hand_at_waist=2,poised=7,hand_on_heart=12,wide_stance=12,legs_crossed=6,walking=9,side_stride=0,
                 looking_out=12,vogue=12,hand_to_head=2,hand_to_temple=12,arm_up=12,arms_overhead=12,twirl=7,dancing=12,pointing=12,hand_up=9,salute=3,kneeling=29)}
HIPS=2         # bone number in both skeletons; its parent stands upright on the floor, so its third number is height
FEET=(7,8,9)   # allowFeetIk, enableLeftFootIk, enableRightFootIk
def nosnap():
    n=lambda x:{'$type':'CName','$storage':'string','$value':x}
    return {'$type':'animAdditionalFloatTrackContainer','entries':[{'$type':'animAdditionalFloatTrackEntry','name':n('None'),'trackInfo':{'$type':'animFloatTrackInfo','name':n('footSnapIkEnabled'),'referenceValue':0},
      'values':{'InterpolationType':'Linear','LinkType':'ESLT_Normal','Elements':[{'Point':0,'Value':0}]}}],'overwriteExistingValues':1}
def lift(b,raw,mm):
    raw=bytearray(raw); p=10*int(b['numAnimKeys']); n=0
    for i in range(int(b['numAnimKeysRaw'])+int(b['numConstAnimKeys'])):
        bone=struct.unpack_from('<H',raw,p+(2 if i<int(b['numAnimKeysRaw']) else 0))[0]
        if bone&0x7fff==HIPS: struct.pack_into('<f',raw,p+12,struct.unpack_from('<f',raw,p+12)[0]+mm/1000); n+=1
        p+=16
    assert n,'no height found'; return bytes(raw)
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
        first.setdefault(tr,0.0 if tr in FEET else val); struct.pack_into('<f',raw,p+4,first[tr]); p+=8
    for i in range(int(b['numConstTrackKeys'])):    # weights that never change
        tr,t,val=struct.unpack_from('<HHf',raw,p); assert tr<int(b['numTracks']),(tr,t,val)
        if tr in FEET: struct.pack_into('<f',raw,p+4,0.0)
        p+=8
    assert p==len(raw),(p,len(raw)); return bytes(raw)
shutil.rmtree(T,ignore_errors=True); os.makedirs(T)
for g,n,f,names in JOBS:
    d=json.load(open(f,encoding='utf-8')); r=d['Data']['RootChunk']; keep=[]; chunks=[]
    for x in r['animations']:
        an=x['Data']['animation']['Data']; old=an['name']['$value']
        if old not in names: continue
        b=an['animBuffer']['Data']; raw=still(b,base64.b64decode(b['tempBuffer']['Bytes'])); mm=LIFT[g].get(names[old][3:],0); raw=lift(b,raw,mm) if mm else raw; s=base64.b64encode(raw).decode()
        b['tempBuffer']['Bytes']=s; b['dataAddress'].update(fsetInBytes=0,unkIndex=len(chunks),zeInBytes=len(raw)); an['name']['$value']=names[old]
        an['motionExtraction']=None; an['additionalTracks']=nosnap(); x['Data']['events']=None
        c=copy.deepcopy(r['animationDataChunks'][0]); c['buffer']['Bytes']=s; c['buffer']['BufferId']=str(9000+len(chunks)); keep.append(x); chunks.append(c)
    assert len(keep)==len(names),(f,len(keep)); r['animations']=keep; r['animationDataChunks']=chunks; d['Header']['ArchiveFileName']=''
    o=f'fh_{g}_{n}.anims'; json.dump(d,open(f'{T}/{o}.json','w'))
    q=subprocess.run(['dotnet',WK,'convert','deserialize',f'{T}/{o}.json','-v','Minimal'],capture_output=True,text=True); print(o,len(keep),'Success' in q.stdout)
    shutil.copy(f'{T}/{o}',f'{H}/archive_build/props/{o}')
