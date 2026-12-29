"""Makes the dark brown clothes rail in archive_build/props from the game's cloth_display_stand (JSON made with WolvenKit).
Usage: python props_rail.py <cloth_display_stand_a_wood.mesh.json> <cloth_display_stand.mlsetup.json> <output folder>; then deserialize the output with WolvenKit."""
import json,sys,os
mesh,setup,out=sys.argv[1:4]; os.makedirs(out,exist_ok=True); cn=lambda v:{"$type":"CName","$storage":"string","$value":v}
d=json.load(open(setup)); L=d['Data']['RootChunk']['layers']
PL='base\\surfaces\\materials\\plastic\\plastic_hq\\plastic_scraped_textured_hq_01_300.mltemplate'
for i in(0,2):   # 0 = the steel frame, 2 = its feet; layer 1 is the wooden shelf and stays as it is
    l=L[i]; l['material']['DepotPath']={"$type":"ResourcePath","$storage":"string","$value":PL}
    l.update(colorScale=cn('7835cc_69039f'),metalLevelsOut=cn('280c47'),roughLevelsOut=cn('6d8438'),normalStrength=cn('b778f4'),matTile=8)   # dark brown (0.10, 0.06, 0.02); 0.9.20 to 0.9.23 used 76bad3_69039f (0.19, 0.09, 0.04), which looked red-brown, not metal, satin, smooth
json.dump(d,open(f'{out}/fh_clothes_rail.mlsetup.json','w'))
s=open(mesh).read(); a='cloth_display_stand\\\\textures\\\\cloth_display_stand.mlsetup'; a='base\\\\environment\\\\decoration\\\\industrial\\\\equipment\\\\'+a; assert s.count(a)>=1
json.dump(json.loads(s.replace(a,'fashion_house\\\\props\\\\fh_clothes_rail.mlsetup')),open(f'{out}/fh_clothes_rail.mesh.json','w'))
