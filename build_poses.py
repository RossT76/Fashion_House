"""Makes the two files that let a mannequin hold a pose (archive_build/props/fh_poses.workspot and .ent). The poses are the game's own.
Usage: python build_poses.py <any base game .workspot as WolvenKit json> <a small base .ent as WolvenKit json> <WolvenKit.CLI.dll> <work folder>
The list of names in scripts/FashionHouse/FashionHouse_Poses.reds must match POSES."""
import copy,json,os,shutil,subprocess,sys
WS,ENT,WK,T=sys.argv[1:5]; H=os.path.dirname(os.path.abspath(__file__))
# all poses are our own copies, motionless and without foot-to-ground correction (build_pose_anims.py)
def sets(g): return ['fashion_house\\props\\fh_%s_%s.anims'%(g,p) for p in('natural','hand_on_hip','hands_on_hips','photo','more','walk')]
RIGS={'base\\characters\\base_entities\\woman_base\\woman_base.rig':sets('woman'),'base\\characters\\base_entities\\man_base\\man_base.rig':sets('man')}
POSES=['fh_natural','fh_hand_on_hip','fh_hands_on_hips','fh_stand_01','fh_stand_03','fh_stand_04','fh_stand_05','fh_stand_06','fh_stand_08','fh_stand_09','fh_posing_01','fh_posing_02',
 'fh_thinking','fh_hand_at_waist','fh_poised','fh_hand_on_heart','fh_wide_stance','fh_legs_crossed','fh_walking','fh_side_stride','fh_looking_out','fh_vogue','fh_hand_to_head','fh_hand_to_temple','fh_arm_up','fh_arms_overhead',
 'fh_twirl','fh_dancing','fh_pointing','fh_hand_up','fh_salute','fh_kneeling']   # 0.9.53
cn=lambda s:{'$type':'CName','$storage':'string','$value':s}
ref=lambda p,f:{'DepotPath':{'$type':'ResourcePath','$storage':'string','$value':p},'Flags':f}
def fnv(a):   # any unique number, 0 may be read as 'no animations'
    x=0xcbf29ce484222325
    for c in ''.join(a).encode(): x=((x^c)*0x100000001b3)&(2**64-1)
    return str(x)
no=lambda f:{'DepotPath':{'$type':'ResourcePath','$storage':'uint64','$value':'0'},'Flags':f}
d=json.load(open(WS,encoding='utf-8')); t=d['Data']['RootChunk']['workspotTree']['Data']; h=[1000]; i=[1]
def hid(): h[0]+=1; return str(h[0])
def eid(): i[0]+=1; return {'$type':'workWorkEntryId','id':i[0]}
def seq(name,lst,loop,me=None): return {'HandleId':hid(),'Data':{'$type':'workSequence','category':'Any','disableAutoTransition':0,'flags':0,'id':me or eid(),'idleAnim':cn(name),'list':lst,'loopInfinitely':loop,'previousLoopInfinitely':0}}
root=seq('None',[seq(n,[{'HandleId':hid(),'Data':{'$type':'workAnimClip','animName':cn(n),'blendOutTime':0.2,'flags':2,'id':eid()}}],1) for n in POSES],0,{'$type':'workWorkEntryId','id':1})
t.update(autoTransitionBlendTime=0.2,blendOutTime=0,customTransitionAnims=[],globalProps=[],initialActions=[],initialCanUseExits=1,idCounter=i[0]+1,rootEntry=root,workspotRig=no('Soft'),snapToTerrain=0,
  inertializationDurationEnter=0.2,inertializationDurationExitNatural=0.2,inertializationDurationExitForced=0.2,
  finalAnimsets=[{'$type':'workWorkspotAnimsetEntry','animations':{'$type':'animAnimSetup','cinematics':[{'$type':'animAnimSetupEntry','animSet':ref(p,'Default'),'priority':128,'variableNames':[]} for p in a],'gameplay':[],'hash':fnv(a)},'loadingHandles':[ref(p,'Default') for p in a],'rig':ref(r,'Soft')} for r,a in RIGS.items()])
for k in('blacklistVisualTags','whitelistVisualTags','tags'): t[k]={'$type':'redTagList','tags':[]}
e=json.load(open(ENT,encoding='utf-8')); r=e['Data']['RootChunk']; obj={'$type':'gameObject'}
z={'$type':'FixedPoint','Bits':0}; ID='772031000000000001'
comp={'$type':'workWorkspotResourceComponent','deviceWorkspotResourceSync':no('Default'),'npcWorkspotResourceSync':no('Default'),'id':ID,'isReplicable':0,'name':cn('fh_poses'),'parentTransform':None,'shouldCrouch':0,'syncSlotName':cn('None'),
 'localTransform':{'$type':'WorldTransform','Orientation':{'$type':'Quaternion','i':0,'j':0,'k':0,'r':1},'Position':{'$type':'WorldPosition','x':z,'y':z,'z':z}},'workspotResource':ref('fashion_house\\props\\fh_poses.workspot','Default')}
r['entity']={'HandleId':'0','Data':obj}; r['components']=[comp]; p=r['compiledData']['Data']; p['Chunks']=[copy.deepcopy(obj),copy.deepcopy(comp)]; p['CruidDict']={'0':'0','1':ID}
shutil.rmtree(T,ignore_errors=True); os.makedirs(T)
for n,x in(('fh_poses.workspot',d),('fh_poses.ent',e)):
    x['Header']['ArchiveFileName']=''; json.dump(x,open(f'{T}/{n}.json','w'))
    o=subprocess.run(['dotnet',WK,'convert','deserialize',f'{T}/{n}.json','-v','Minimal'],capture_output=True,text=True); print(o.stdout[-300:])
    shutil.copy(f'{T}/{n}',f'{H}/archive_build/props/{n}')
