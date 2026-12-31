"""Makes the soil for the plant pots (archive_build/props/fh_soil.mesh and .mlsetup): the game's round mound of earth, with its dark potting peat all over.
Usage: python props_soil.py <planter_large_01_ground_b.mesh.json> <ml_planter_large_01_ground_all.mlsetup.json> <output folder>; then deserialize the output with WolvenKit."""
import copy,json,os,sys
mesh,setup,out=sys.argv[1:4]; os.makedirs(out,exist_ok=True)
d=json.load(open(setup)); L=d['Data']['RootChunk']['layers']; peat=[l for l in L if 'soil_peat_fine' in l['material']['DepotPath']['$value']]; assert len(peat)==1
for i in range(len(L)): L[i]=copy.deepcopy(peat[0]); L[i].update(matTile=.35,mbTile=.35,opacity=1)   # the mound is shrunk to about 16 cm, so the grain is made larger to match
json.dump(d,open(f'{out}/fh_soil.mlsetup.json','w'))
s=open(mesh).read(); a='base\\\\environment\\\\decoration\\\\containers\\\\planter\\\\planter_large\\\\textures\\\\ml_planter_large_01_ground_all_soil.mlsetup'; assert s.count(a)>=1
json.dump(json.loads(s.replace(a,'fashion_house\\\\props\\\\fh_soil.mlsetup')),open(f'{out}/fh_soil.mesh.json','w'))
