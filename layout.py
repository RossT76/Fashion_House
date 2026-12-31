"""Fashion House layout 0.9.63. Rewrites the room pieces in worldbuilder\\FashionHouse_v1.json. Run, then run build_archive.py.
Kit pieces run along their own -X; wall faces: yaw 0 = south, 90 = east, 180 = north, -90 = west."""
import json,copy,math,sys
K='base\\environment\\architecture\\common\\int\\int_nkt_apartment_a\\int_nkt_apartment_a_'
D='base\\environment\\decoration\\'; LR=D+'furniture\\living_room\\'
M={'wall3':K+'wall_l300_aa.mesh','wall1':K+'wall_l100_aa.mesh','low3':K+'wall_l300_h100_aa.mesh','casing':D+'doors\\swinging\\door_swinging_casing_single_a.mesh','walldoor':K+'wall_door_single_l300_aa.mesh','floor6':K+'floor_l300_h600_aa.mesh','floor3':K+'floor_l300_h300_aa.mesh','floor2':K+'floor_l200_h300_aa.mesh',
'ceil6':K+'ceiling_l300_h600_aa.mesh','ceil3':K+'ceiling_l300_h300_aa.mesh','ceil2':K+'ceiling_l200_h300_aa.mesh','pillar':K+'deco_pillar_l60_h400_aa.mesh','panel':K+'ceiling_light_l300_bb.mesh',
'desk':D+'furniture\\office\\neokitsch_desk\\neokitsch_desk_a.mesh','chair':D+'furniture\\office\\rich_office_chair\\rich_office_chair_a.mesh','sofa':LR+'neokitsch_sofa\\neokitsch_sofa_a.mesh','sofa2':LR+'neokitsch_sofa\\neokitsch_sofa_b.mesh',
'table':LR+'neokitsch_low_table\\neokitsch_low_table_a.mesh','cab':LR+'rich_asian_wardrobe\\rich_asian_wardrobe_01_a.mesh','cabbig':LR+'rich_asian_wardrobe\\rich_asian_wardrobe_01_d.mesh','screen':LR+'rich_asian_screen_01\\rich_asian_screen_01_a.mesh','screenb':LR+'rich_asian_screen_01\\rich_asian_screen_01_b.mesh',
'vaseglow':D+'containers\\vases\\arasaka_vase_glow_01\\arasaka_vase_glow_01_a.mesh','vase':D+'containers\\vases\\rich_vase_large\\rich_vase_large_a.mesh','lamp_wide':D+'lighting\\residential\\neokitsch_lamp\\neokitsch_lamp_d.mesh','strip':D+'lighting\\residential\\neokitsch_lamp\\neokitsch_lamp_e.mesh','pendant':D+'lighting\\residential\\kitsch_hanging_lamp\\kitsch_hanging_lamp_a.mesh',
'ped':D+'furniture\\restaurant\\konpeki_plaza_reception_desk\\konpeki_plaza_reception_desk_a.mesh','tablet':D+'electronics\\devices\\tablet\\tablet_d_neo_kistch.mesh'}
BA=D+'furniture\\bathroom\\'
M.update({'toilet':BA+'rich_toilet\\rich_toilet_a.mesh','seat':BA+'rich_toilet\\rich_toilet_a_seat.mesh','lid':BA+'rich_toilet\\rich_toilet_a_cover.mesh','shower':BA+'neokitsh_shower\\neokitsch_shower_a.mesh','tap':BA+'taps\\kitsch_tap_sink_b.mesh',
'mirror':BA+'mirror\\mirror_a.mesh','rack':BA+'towel_rack\\towel_rack_b.mesh','towel':D+'textiles\\bathwear\\towel\\towel_a_hanging.mesh','basinl':'base\\environment\\architecture\\common\\int\\int_mlt_office_bathroom_a\\int_mlt_office_bathroom_sink_a_left.mesh','basinr':'base\\environment\\architecture\\common\\int\\int_mlt_office_bathroom_a\\int_mlt_office_bathroom_sink_a_right.mesh',
'glass':K+'glass_wall_end_a_h200.mesh','tray':K+'shower_floor_a_middle_w100.mesh','panel1':K+'ceiling_light_l100_bb.mesh'})
M.update({'counter':LR+'rich_asian_side_table\\rich_asian_side_table_b.mesh','mug':D+'dining_accessories\\tableware\\tableware_neokitsch\\tableware_neokitsch_a_mug_b.mesh'})
HG=D+'textiles\\clothes\\clothes_hanging_'
MA=D+'electronics\\attachments\\monitor_arm\\monitor_arm_'
M.update({'mon_bracket':MA+'s.mesh','mon_post':MA+'g.mesh','mon_foot':MA+'l.mesh','keyboard':D+'electronics\\hardware\\keyboard\\keyboard_a.mesh','trim':K+'frame_door_single_aa.mesh','rail':'fashion_house\\props\\fh_clothes_rail.mesh','dome':'fashion_house\\props\\fh_dome_light.mesh',**{x+c:f'{HG}{n}\\clothes_hanging_{n}_{c}.mesh' for x,n in(('f','female'),('m','male')) for c in 'abcde'}})
F,C=12.84,16.84                       # floor, ceiling
W,E,NE=-2336.92,-2321.92,-2324.92     # west edge, back wall, notch (gate shop) wall
S,NS,N=10.82,16.82,25.82              # south wall, notch north side, line between showroom and fitting room
NW=25.76                              # showroom side of the north wall, just in front of the building's own wall end
B1,B2=31.82,34.82                     # fitting room north wall, end of the bay
FRONT,POD=-2336.36,-2334.22           # inside face of shop front, room edge of the window display
CON=-2333.75                          # consoles
O=[]
def P(g,name,m,x,y,z,yaw=0,s=(1,1,1),app='default',pitch=0,roll=0): O.append((g,name,M[m],x,y,z,yaw,pitch,roll,s,app))
def turned(g,name,m,x,y,z,yaw,s,app='default'):
    # for 3 m kit walls that only show their far side: put that side at (x,y), facing the same way as a wall3 with this yaw
    a=math.radians(yaw); l=3*s[0]; t=.2*s[1]; P(g,name,m,x-l*math.cos(a)-t*math.sin(a),y-l*math.sin(a)+t*math.cos(a),z,(yaw+180+180)%360-180,s,app)
def low(g,name,x,y,z,yaw,l,h,app='default',sy=.1): turned(g,name,'low3',x,y,z,yaw,(l/3,sy,h),app)
g='10_Floor_Ceiling'; FU=.012        # fitting room floor sits 12 mm higher: the pavement slab outside reaches z 12.847 in its south-west corner
TILT=math.degrees(math.asin(FU/3))   # the showroom's last 3 m of floor (y 22.82 to 25.82) rise by FU, so there is no step at the opening
for x in(-2333.92,-2330.92,-2327.92,-2324.92,-2321.92):
    for m,k,z in(('floor','Floor',F),('ceil','Ceiling',C)):
        if x!=E: P(g,f'{k}_S_{x:.0f}',m+'6',x,NS,z)
        P(g,f'{k}_M1_{x:.0f}',m+'6',x,22.82,z); P(g,f'{k}_M2_{x:.0f}',m+'3',x,N,z+FU*(k=='Floor'),0,(1,1,1),'default',TILT*(k=='Floor')); P(g,f'{k}_N_{x:.0f}',m+'6',x,B1,z+FU*(k=='Floor'))
        if W<x-3+.01 or 1:
            if x!=E: P(g,f'{k}_Bay_{x:.0f}',m+'3',x,B2,z+FU*(k=='Floor'))
g='11_Walls'
for x in(-2336.92,-2333.92,-2330.92,-2327.92): P(g,f'South_{x:.0f}','wall3',x,S,F,180)
for y,l in((10.82,3),(13.82,2.8)): P(g,f'Notch_West_{y:.0f}','wall3',NE,y,F,-90,(l/3,1,1))   # second one butts against Notch_North
P(g,'Notch_North','wall3',NE,NS,F,180)
for y in(16.82,19.82,22.82,25.82,28.82): P(g,f'Back_{y:.0f}','wall3',E,y,F,-90)
for a,y,yaw,t in(('Show',NW,0,1),('Fit',26.04,180,.4)):   # fitting room side is thinner, so the two wall ends meet and do not overlap
    o=lambda l,r:(r if yaw==0 else l)
    P(g,f'Mid_{a}_W1','wall3',o(W,-2333.92),y,F,yaw,(1,t,1)); P(g,f'Mid_{a}_W2','wall1',o(-2333.92,-2333.32),y,F,yaw,(.6,t,1))
    P(g,f'Mid_{a}_E0','wall1',o(-2328.52,-2327.92),y,F,yaw,(.6,t,1)); P(g,f'Mid_{a}_E1','wall3',o(-2327.92,-2324.92),y,F,yaw,(1,t,1)); P(g,f'Mid_{a}_E2','wall3',o(-2324.92,E),y,F,yaw,(1,t,1))
for y in(28.82,31.82): P(g,f'Fit_West_{y:.0f}','wall3',W,y,F,90)
P(g,'Fit_North_E','wall3',E,B1,F,0)
q=2**.5
P(g,'Bay_NW','wall3',-2333.92,B2,F,45,(q,1,1)); P(g,'Bay_NE','wall3',-2324.92,B1,F,-45,(q,1,1))
for x in(-2330.92,-2327.92): P(g,f'Bay_N_{x:.0f}','wall3',x,B2,F,0)
g='12_Front_Wall'
ED=15.54; DS,DN,DT=ED-1.39,ED+.03,12.826+2.46   # entrance hinge (frame fills the shopfront's own doorway, y 14.11 to 15.61); opening 4 cm inside the frame (hinged_e: -1.43 to 0.07 from the hinge, top 2.5)
# One panel with a door hole, so the wood grain runs unbroken round the door. Never stretch a wall much in one direction only: the grain tilts.
# Panel: 3 m wide, hole x -2.307 to -0.693, hole top 2.557. It starts below the floor so that the top still reaches the ceiling.
HX=(DN-DS)/1.614; HZ=1.09; HM=(DN+DS)/2; HL,HR=HM-1.5*HX,HM+1.5*HX
turned(g,'Front_Door_Panel','walldoor',FRONT,HR,DT-2.557*HZ,90,(HX,.1,HZ))
P(g,'Front_Door_Casing','casing',-2336.466,ED-.68,12.826,90)   # the game puts this door's own casing in the wrong place when the door is turned, so the script hides that one
P(g,'Front_South','wall3',FRONT,HL,F,90,((HL-S)/3,.1,1)); P(g,'Front_Door_To_Window','wall1',FRONT,17.0,F,90,(17.0-HR,.1,1))
g='13_Window_Display'; L=NW-16.80
for i in range(3):
    P(g,f'Soffit_{i}','ceil2',POD-.02,NW-i*L/3,15.905,0,((POD-.02-FRONT)/2,(L/3-.02*(i==2))/3,1)); low(g,f'Fascia_{i}',POD,NW-i*L/3,15.905,90,L/3,C-15.905)
    R=NW-16.29; low(g,f'Riser_{i}',POD,NW-i*R/3,F,90,R/3,.53,'marble')
low(g,'Fascia_End',POD-.02,16.80,15.905,0,POD-.02-FRONT,C-15.905); low(g,'Riser_End',POD-.02,16.29,F,0,POD-.02-FRONT,.53,'marble')
P(g,'Window_Infill','wall1',-2336.21,NW+.01,F,90,(NW+.01-25.40,.1,1),'marble')   # closes the slit between the window column (ends y 25.47) and the side wall
P(g,'Podium_End','floor2',POD,NW,13.42,0,(1,(NW-25.29)/3,1),'black_marble')
g='20_Showroom'
for i,x in enumerate((-2333.84,-2330.64,-2327.44)): P(g,f'Cabinet_{i+1}','cab',x,11.23,F)
DX=-2327.05; P(g,'Desk','desk',DX,14.3,F,0); P(g,'Desk_Chair','chair',-2325.55,14.75,F,70)   # room for V to stand up between chair and desk (0.9 m), turned 20 degrees
MX,MH=DX-.46,F+.80+.33             # monitor: 12 cm clear of the desk top
P(g,'Desk_Monitor_Bracket','mon_bracket',MX-.055,14.75,MH,180); P(g,'Desk_Monitor_Post','mon_post',MX-.10,14.75,F+.80+.19,0,(1,1.45,1),'default',90); P(g,'Desk_Monitor_Foot','mon_foot',MX-.06,14.75,F+.80,0)
P(g,'Desk_Keyboard','keyboard',DX-.22,14.75,F+.80,90,(1,1,1),'kitsch')   # the computer itself is a device: see X
for i,y in enumerate((11.95,16.05)): P(g,f'Pillar_Desk_{i+1}','pillar',NE-.15,y,F,-90)
for i,y in enumerate((20.1,22.8)): P(g,f'Pillar_Back_{i+1}','pillar',E-.15,y,F,-90)
P(g,'Back_Sofa_1','sofa2',E-.5,18.6,F,90); P(g,'Back_Sofa_2','sofa2',E-.5,21.75,F,90)
for i,y in enumerate((20.4,23.1)): P(g,f'Vase_{i+1}','vase',E-.33,y,F+FU*max(0,(y-22.82)/3))   # in front of the two pillars (user, 29 Dec)
# Coffee corner: a side table raised to 1 m, its closed back towards the room. The coffee action needs machine and mug at these exact places from where V stands
# (0.511 m and 0.192 m ahead, 1.0 m up; the same in two working mods), see interactions/FashionHouse.json
KY=24.75; KF=F+FU*(KY-22.82)/3; KX=E-.17; P(g,'Coffee_Counter','counter',E-.302,KY,KF,90,(.75,.9,1.25))
for i,(dx,dy,a) in enumerate(((.10,.42,20),(.21,.50,75),(.09,.56,140))): P(g,f'Coffee_Cup_{i+1}','mug',E-dx-.06,KY+dy,KF+1.0,a)
# Paintings (user, 30 Dec): the game's own, with its gold frames. The picture side is local +Y. frame: a wide, b narrow, c portrait, d tall, e square
PT=D+'misc\\painting\\rich_painting\\rich_painting_'; AP=D+'apparel\\'
def art(g,name,p,fr,x,y,z,yaw,s=1):
    M.setdefault('art_'+p,PT+p+'.mesh'); M.setdefault('art_frame_'+fr,PT+'frame_'+fr+'.mesh')
    a=math.radians(yaw); P(g,f'Art_{name}','art_'+p,x-.015*math.sin(a),y+.015*math.cos(a),z,yaw,(s,1,s)); P(g,f'Art_{name}_Frame','art_frame_'+fr,x,y,z,yaw,(s,1,s),'gold')
AX=E-.012
art(g,'Moon','ah','a',AX,18.6,15.15,90,.9)                                                          # over the right sofa; same size as Gold. All on this wall have their middle at z 15.15 (user, 30 Dec)
for i,p in enumerate(('ak','al','am')): art(g,f'Thread_{i+1}',p,'b',AX,21.75+.66*(1-i),15.15,90,.95)   # three narrow ones over the left sofa: gold threads, like the lines on the pillars
art(g,'Gold','aj','a',AX,24.62,15.15,90,.9)                                                       # over the coffee machine
art(g,'Kimono','aq','d',-2323.4,16.82+.012,15.15,0)                                              # tall one on the side wall next to the right sofa (raised above console lamp, level with back-wall art)
# Goods on the shelves (user, 30 Dec). A cabinet's open side is local +Y; its shelves are at 0.21, 1.0 and 1.68 m (the big one: 0.21, 1.03 and 2.08)
REST={'Goods_1a_L':-0.005,'Goods_1a_R':-0.005,'Goods_1c_L':-0.005,'Goods_1c_R':-0.005,'Goods_1d_L':-0.046,'Goods_1d_R':-0.023,'Goods_1e_L':-0.01,'Goods_1e_R':-0.008,'Goods_1f_L':-0.011,'Goods_1f_R':-0.014,'Goods_1g_L':-0.016,'Goods_1g_R':-0.04,'Goods_1h_L':-0.004,'Goods_1h_R':-0.004,'Goods_1i_L':0.002,'Goods_1i_R':0.002,'Goods_1j_L':-0.005,'Goods_1j_R':-0.005,'Goods_2a':-0.002,'Goods_2c':-0.019,'Goods_2d':-0.003,'Goods_2e':-0.012,'Goods_2f1':-0.006,'Goods_2f2':-0.005,'Goods_2f3':-0.006,'Goods_2h':-0.023,'Goods_2i':-0.002,'Goods_2j':-0.003,'Goods_3a_L':0.003,'Goods_3a_R':0.003,'Goods_3b_L':0.004,'Goods_3b_R':0.004,'Goods_3c_L':-0.004,'Goods_3c_R':-0.004,'Goods_3d_L':-0.04,'Goods_3d_R':-0.021,'Goods_3e_L':-0.006,'Goods_3e_R':-0.006,'Goods_3f_L':-0.021,'Goods_3f_R':-0.04,'Goods_3h_L':-0.005,'Goods_3h_R':-0.005,'Goods_E1':-0.021,'Goods_E2':-0.002,'Goods_E3_L':-0.039,'Goods_E3_R':-0.014,'Goods_E4_L':-0.008,'Goods_E4_R':-0.01,'Goods_E5':-0.018,'Goods_E6':-0.002,'Goods_W1':-0.002,'Goods_W2':-0.021,'Goods_W3':-0.004,'Goods_W4':-0.002,'Goods_W7':-0.002,'Goods_W8':-0.002,'Goods_W9':0.002}   # metres each item is moved to stand exactly on its shelf (measured from the models; the middle shelves are curved)
def put(g,name,mesh,cab,lx,ly,z,a=0,app='default',s=1):
    cx,cy,cz,cyaw=cab; z+=REST.get(name,0); r=math.radians(cyaw); M.setdefault(mesh,AP+mesh+'.mesh' if not mesh.startswith('base') else mesh)
    P(g,name,mesh,cx+lx*math.cos(r)-ly*math.sin(r),cy+lx*math.sin(r)+ly*math.cos(r),cz+z,cyaw+a,(s,s,s),app)
SH={'conv':('s1_002_ma_shoe__converse_high_simple',.19),'sneak':('s1_004_ma_shoe__sneakers_high_simple',.18),'sport':('s1_005_ma_shoe__sport_high_simple',.185),'oxford':('s1_010_ma_shoe__elegant_simple',.19),'cowboy':('s1_024_wa_boot__cowboy_dakota_simple',.145),
    'point':('s1_027_wa_shoe__heel_pointy_simple',.16),'heel':('s1_041_wa_shoe__high_heels_simple',.16),'boot':('s1_042_wa_boot__high_simple',.15),'glam':('s1_047_wa_sandal__glamour_simple',.16),'heel2':('s1_073_wa_shoe__high_heels_simple',.16),'plat':('s1_074_wa_shoe__platform_shoe_simple',.155),
    'race':('s1_057_pma_shoe__racing_simple',.19),'mex':('s1_063_pma_shoe__mexican_simple',.185),'ankle':('s1_065_ma_shoe__ankle_simple',.19),'thick':('s1_038_waf_shoe__thick_sole_simple',.155),'hanako':('s1_079_wa_shoe__hanako_simple',.16)}
def shoes(g,name,k,cab,lx,z,app='default',ly=.05,a=0):
    """A pair, toes to the front. The two models stand 2 x off apart, as on a person: bring them together"""
    f,off=SH[k]; gap={'cowboy':.082,'boot':.075,'plat':.075,'sport':.085,'race':.074,'conv':.073,'sneak':.073}.get(k,.065)
    for side,sg in(('left',-1),('right',1)):
        r=math.radians(a); dx=-sg*(off-gap); put(g,f'{name}_{side[0].upper()}','accessories\\shoes\\'+f+'_'+side,cab,lx+dx*math.cos(r),ly+dx*math.sin(r),z+.008,a,app)
CF='base\\environment\\decoration\\textiles\\clothes\\clothes_folded\\clothes_folded_'
FOLD={'a':.08,'b':.09,'c':.11,'d':.09,'e':.10,'f':.09,'jacket_a':0,'jacket_b':0,'pants':.03,'polo':.04,'poncho':0,'shorts':0,'skirt':0,'tshirt':0}   # height of each model's middle above its underside
def fold(g,name,k,cab,lx,z,ly=.02,a=0): put(g,name,CF+k+'.mesh',cab,lx,ly,z+FOLD[k]+.004,a)
PU='base\\environment\\decoration\\misc\\shops\\int_accessories_001_purse_deco\\int_accessories_001_purse_deco_a.mesh'
def purse(g,name,cab,lx,z,app,ly=.05,a=0): put(g,name,PU,cab,lx,ly,z+.055,a,app)
def scent(g,name,k,cab,lx,z,ly=.12,a=0): put(g,name,'cosmetics\\perfume_bottle\\perfume_bottle_'+k,cab,lx,ly,z+.004,a)
C1,C2,C3=[(x,11.23,F,0) for x in(-2333.84,-2330.64,-2327.44)]; Z1,Z2,Z3=.21,1.01,1.68
# Cabinet 1: women's shoes
shoes(g,'Goods_1a','boot',C1,-.34,Z1,'gold'); shoes(g,'Goods_1b','cowboy',C1,0,Z1,'red_01'); shoes(g,'Goods_1c','boot',C1,.34,Z1,'black_gold')
shoes(g,'Goods_1d','heel',C1,-.36,Z2,'gold'); shoes(g,'Goods_1e','glam',C1,-.12,Z2,'red'); shoes(g,'Goods_1f','heel2',C1,.12,Z2,'silver'); shoes(g,'Goods_1g','point',C1,.36,Z2,'violet')
shoes(g,'Goods_1h','plat',C1,-.34,Z3,'pink'); shoes(g,'Goods_1i','hanako',C1,0,Z3,'white_gold'); shoes(g,'Goods_1j','thick',C1,.34,Z3,'black_gold')
# Cabinet 2: folded clothes, purses, scents
fold(g,'Goods_2a','b',C2,-.29,Z1); fold(g,'Goods_2b','d',C2,.25,Z1,.0,8)
fold(g,'Goods_2c','jacket_a',C2,-.32,Z2); purse(g,'Goods_2d',C2,0,Z2,'rose_gold',.02); purse(g,'Goods_2e',C2,.33,Z2,'black',.02)
for i,(k,x) in enumerate((('a',-.10),('d',.03),('c',.14))): scent(g,f'Goods_2f{i+1}',k,C2,x,Z2,.20,(10,-8,5)[i])
fold(g,'Goods_2g','tshirt',C2,-.32,Z3); fold(g,'Goods_2h','polo',C2,-.32,Z3+.05,.02,4); fold(g,'Goods_2i','jacket_b',C2,.05,Z3); fold(g,'Goods_2j','skirt',C2,.38,Z3)
# Cabinet 3: men's shoes
shoes(g,'Goods_3a','sneak',C3,-.34,Z1,'tyger_claw'); shoes(g,'Goods_3b','sport',C3,0,Z1,'black_gold'); shoes(g,'Goods_3c','race',C3,.34,Z1,'red')
shoes(g,'Goods_3d','oxford',C3,-.34,Z2,'black_gold'); shoes(g,'Goods_3e','mex',C3,0,Z2,'croc'); shoes(g,'Goods_3f','oxford',C3,.34,Z2,'croc_brown')
shoes(g,'Goods_3g','conv',C3,-.34,Z3,'red_stripes'); shoes(g,'Goods_3h','ankle',C3,0,Z3,'gold'); shoes(g,'Goods_3i','conv',C3,.34,Z3,'white')
# Books on the shelves under the coffee counter (0.26 m up after stretching, seen from the room side)
KC=(E-.302,KY,KF,90)
# Books (user, 30 Dec, instead of folded clothes). Spines and the readable side of the covers face the room; each shelf space is 0.29 m wide
BK='base\\environment\\decoration\\misc\\paper\\book\\'
def book(n,k,x,z=0,a=0,app='default',y=.03): put(g,'Goods_K'+n,BK+k+'.mesh',KC,x,y,.290+z,a,app)
book('a','generic_book_e_set_b',-.470)                                                                    # upright row, one leaning
for n,k,z,a in(('b1','book_k',0,0),('b2','book_l',.033,3),('b3','book_g',.066,-7)): book(n,k,-.165,z,a)     # covers: big ones at the bottom
book('c1','generic_book_f_set_c',.0715,app='c'); book('c2','generic_book_f_set_c',.2005,app='d')             # two upright rows
book('d','generic_book_d_set_a',.477,app='b')                                                             # a stack
# Fitting room
W1=(W+.58,28.93,F,-90); E1=(E-.42,27.385,F,90); G2='30_Fitting_Room'; Y2=1.03
for i,(k,x,z) in enumerate((('a',-1.1,Z1),('c',-.45,Z1),('e',.35,Z1),('b',1.05,Z1),('f',-.72,Y2),('jacket_a',-.32,Y2),('d',.36,Y2),('jacket_b',.74,Y2))): fold(G2,f'Goods_W{i+1}',k,W1,x,z,.12,(0,5,-6,4)[i%4])
purse(G2,'Goods_W9',W1,.0,Y2,'red',.15)
fold(G2,'Goods_E1','c',E1,-.28,Z1); fold(G2,'Goods_E2','a',E1,.28,Z1); shoes(G2,'Goods_E3','boot',E1,-.30,Z2,'white_pristine'); shoes(G2,'Goods_E4','heel',E1,.08,Z2,'black'); purse(G2,'Goods_E5',E1,.38,Z2,'white',.02); fold(G2,'Goods_E6','jacket_b',E1,-.25,Z3); fold(G2,'Goods_E7','pants',E1,.25,Z3)
t=math.radians(35); sc=1.7
# tablet lies face up, picture-top away from the room: turn -90, then tip -35 (yaw, pitch)
for i in range(4):
    y=18.6+1.8*i; top=F+1.12*.9
    P(g,f'Console_{i+1}','ped',CON,y,F,-90,(1,1,.9))
    P(g,f'Console_{i+1}_Stand','ped',CON-.03,y,top-.06,-90,(.6,.34,.115/1.12+.05))
    P(g,f'Console_{i+1}_Screen','tablet',CON+.15,y,top+.02,-90,(sc,sc,sc),'screen_fluff_horizontal',-math.degrees(t))
g='30_Fitting_Room'; SX,SY=-2330.92,32.6
P(g,'Stage_Top','floor3',SX+1.5,SY+1.5,13.06)
for n,x,y,yaw,l in(('S',SX+1.5,SY-1.5,0,3),('N',SX-1.5,SY+1.5,180,3),('W',SX-1.5,SY-1.48,-90,2.96),('E',SX+1.5,SY+1.48,90,2.96)): low(g,f'Stage_Side_{n}',x,y,F,yaw,l,.17,'marble')
P(g,'Fit_Sofa','sofa',SX,28.0,F,0); P(g,'Fit_Table','table',SX,29.65,F)
P(g,'Fit_Cabinet_W','cabbig',W+.58,28.93,F,-90); P(g,'Fit_Cabinet_E','cab',E-.42,27.385,F,90)   # centred between the dividing wall (y 26.04) and the bathroom (y 28.73)
P(g,'Glow_Vase_1','vaseglow',SX-2.45,32.3,F); P(g,'Glow_Vase_2','vaseglow',SX+2.25,32.3,F)
x,y=-2334.4,31.0                      # folding screen 1 (south side of changing corner)
for i,a in enumerate((18,-18,18)):
    P(g,f'Changing_Screen_{i+1}','screen' if i%2==0 else 'screenb',x,y,F+FU,a); x-=.86*math.cos(math.radians(a)); y-=.86*math.sin(math.radians(a))
x,y=-2334.40,31.00                    # folding screen 2: joins Screen 1 at the corner and wraps north-east, leaving a 1.4 m walk-in entry behind Glow_Vase_1
for i,a in enumerate((-115,-80,-115)):
    P(g,f'Changing_Screen_{i+4}','screen' if i%2==0 else 'screenb',x,y,F+FU,a); x-=.86*math.cos(math.radians(a)); y-=.86*math.sin(math.radians(a))
# Full-length boutique mirror mounted flush on the angled Bay_NW wall inside the changing corner (mirror_a front is local +Y; yaw -135 faces SE into the booth)
# 0.9.63 (user, 31 Dec): 1.04 m further left, to the middle of the booth, with a lamp above it. Its light is FH_Light_Mirror in build_archive.py
P(g,'Changing_Mirror','mirror',-2336.125,32.555,F+FU+1.08,-135,(1.65,1.0,1.25))
P(g,'Changing_Mirror_Lamp','lamp_wide',-2336.133,32.565,14.955,45,(1.15,1,1),'gold_on')   # glowing side is local -Y; 0.80 m wide, 8 cm above the frame
# Clothes rails. The stand runs along its own Y and hangers hook on at the top. Clothes stick out 0.36 m each side, so keep the rail 0.42 m from a wall
RZ=.9                                 # stand height scale: rail at 1.8 m
def rail(g,name,x,y,yaw,clothes):
    up=FU*min(1,max(0,(y-22.82)/3))   # follows the floor
    P(g,name,'rail',x,y,F+up,yaw,(1,1,RZ)); a=math.radians(yaw); n=len(clothes)
    for i,c in enumerate(clothes):
        d=(i-(n-1)/2)*1.12/(n-1); P(g,f'{name}_{i+1}_{c}',c,x-d*math.sin(a),y+d*math.cos(a),F+up+2.012*RZ,yaw+90+(5,-4,2,-6,4,-2,3)[i%7])
rail('20_Showroom','Rail_1',-2327.7,NW-.42,90,('fa','fe','fc','fb','fd','fe'))
rail('20_Showroom','Rail_2',-2325.2,NW-.42,90,('ma','me','mc','md','mb'))
rail(g,'Rail_3',-2326.6,26.04+.42,90,('fd','mc','fb','me','fa'))
g='35_Bathroom'                       # north-east corner: x -2324.92 to -2321.92, y 28.82 to 31.82. Wood outside, white marble inside
BX,BY=-2324.70,29.13; IE,IN=E-.02,B1-.02; BD=-2322.67; BC=15.64; wm='white_marble'   # inside faces, door hinge, ceiling
# The door is made for a 40 cm wall (casing y +-0.2, frame to +-0.231), so the wall is that thick: faces y 28.73 and 29.13.
# Each face is one flat 3 m panel with a door hole. When open, the door leaf slides through the back wall into the empty shell (to x -2321.17).
OY=28.73; BZ=1.03; bz=15.37-2.557*BZ
turned(g,'Bath_Door_Panel','walldoor',E,OY,bz,0,(1,.1,BZ)); turned(g,'Bath_Door_Panel_In','walldoor',NE+.015,BY,bz,180,(.99,.1,BZ),wm)
# The panel's hole is 1.6 m wide with rounded top corners, the door's casing 1.5 m and square. The kit's own trim closes the gap: opening 1.5 m, outside 1.65 m.
# One on each side, standing 2 cm out from the wall. Its opening is centred 0.8 m from its origin, the door's 0.75 m from the hinge.
for n,y in(('Out',OY-.02+.108),('In',BY+.02-.108)): P(g,f'Bath_Door_Trim_{n}','trim',BD+.05,y,12.83,0,(1,.9,1))
P(g,'Bath_West','wall3',NE,OY+.02,F,-90,((B1-OY-.02)/3,1,1))
sk=lambda l:(l/3,.1,1)               # inner skin and ceiling stop 1 cm inside the wood walls, so no edge shows outside
P(g,'Bath_In_West','wall3',BX,B1,F,90,sk(B1-BY+.01),wm); P(g,'Bath_In_East','wall3',IE,BY-.01,F,-90,sk(B1-BY+.01),wm); P(g,'Bath_In_North','wall3',E,IN,F,0,sk(E-BX+.01),wm)
P(g,'Bath_Floor','floor3',E,B1,F+.022,0,((E-BX+.01)/3,(B1-28.93)/3,1),'black_marble'); P(g,'Bath_Ceiling','ceil3',E,B1,BC,0,((E-BX+.01)/3,(B1-BY+.01)/3,1))
SG=-2323.45                           # shower: north-west corner of the bathroom, open on its south side
TX=(SG+IE)/2                          # toilet: centred between the shower glass and the wall
# the toilet, tap and shower are game devices: see X below
# two closed ends make a whole sink; the l100 piece is an open-ended middle section
P(g,'Basin_L','basinl',IE,29.85,F+.88,90,(.88,.6,1)); P(g,'Basin_R','basinr',IE,29.85,F+.88,90,(.88,.6,1)); MZ=F+1.70; MR=IE-.045                 # working mirror: frame, then the game's mirror device and reflection just in front of the frame's own dark glass (0.035 out)
P(g,'Basin_Mirror','mirror',IE,29.85,MZ,90,(2.1,1,.8),'default',0,90)
# The game's standard computer with its standard monitor (computer_1). Its origin is the middle of the back of the screen; the screen faces its own -X, so yaw 180 faces the chair.
# It has no foot of its own: Desk_Monitor_* above are the game's monitor arm parts. MX, MH = back of the screen, height of its middle.
# Not the neo-kitsch monitor (computer_4): in game (0.9.26) its frame was missing and its screen stood sideways with the text turned.
# Do not use ep1 computer_oa.ent: it looks the same but always shows Orbital Air's baggage retrieval
X=[dict(name='Coffee_Machine',data='dlc\\dlc6_apart\\loc_dlc6_apart_cct_dtn\\quest\\entities\\dlc6_apart_cct_dtn_coffee_machine.ent',app='default',ref='$/fashion_house/coffee_machine',pos=(KX,KY,KF+1.002),yaw=180,pitch=0,scale=(1,1,1),kind='Entity Template'),
   dict(name='Coffee_Mug',data='dlc\\dlc6_apart\\loc_dlc6_apart_cct_dtn\\quest\\entities\\dlc6_apart_cct_dtn_coffee_mug.ent',app='item_appearance_0',ref='$/fashion_house/coffee_mug',pos=(KX-.319,KY-.043,KF+1.002),yaw=82,pitch=0,scale=(1,1,1),kind='Entity Template'),
   dict(name='Desk_Computer',data='base\\gameplay\\devices\\masters\\computers\\computer_1.ent',app='computer_computer_1',ref='$/fashion_house/desk_computer',pos=(MX,14.75,MH),yaw=180,pitch=0,scale=(1,1,1),kind='Device',ps='ComputerControllerPS'),
   dict(name='Bath_Mirror_Device',data='base\\gameplay\\devices\\mirrors\\smart_mirror.ent',app='default',ref='$/fashion_house/bathroom_mirror_device',pos=(MR,29.85,MZ),yaw=-90,pitch=0,scale=(1,1,1),kind='Entity Template'),
   dict(name='Bath_Mirror_Reflection',data='base\\items\\quest\\q000__misc\\q000_miror_plane.mesh',app='mirror_clear',ref='$/fashion_house/bathroom_mirror_mesh',pos=(MR+.004,29.85,MZ),yaw=-90,pitch=90,scale=(1.29,1.0,1),kind='Static Mesh'),
   # flushing toilet (our copy, see props_bathroom.py: the game's own put its seat 22 cm too far back here), tap with running water (its back plate is 5 cm behind its origin), shower with water.
   # The shower's origin is 1.69 m above the shower floor; Native Interactions Framework runs it (interactions/FashionHouse.json)
   dict(name='Bath_Toilet_Device',data='fashion_house\\props\\fh_toilet.ent',app='toilet_rich',ref='$/fashion_house/bathroom_toilet',pos=(TX,IN,F),yaw=180,pitch=0,scale=(1,1,1),kind='Device',ps='ToiletControllerPS'),
   dict(name='Bath_Tap_Device',data='base\\gameplay\\devices\\custom\\tap_modern.ent',app='default',ref='$/fashion_house/bathroom_tap',pos=(IE-.05,29.85,F+1.02),yaw=90,pitch=0,scale=(1,1,1),kind='Device',ps='ToiletControllerPS'),
   dict(name='Bath_Shower_Device',data='base\\quest\\main_quests\\epilogue\\q203\\entities\\q203_shower.ent',app='default',ref='$/fashion_house/bathroom_shower',pos=(BX,30.95,F+.046+1.69),yaw=-90,pitch=0,scale=(1,1,1),kind='Entity Template'),
   # Working radio on the top shelf of Fit_Cabinet_W (shelf at F + 2.08 = 14.92, front edge at x -2335.843). Its front is 1 cm behind the edge (user, 31 Dec).
   # The game only offers the action if nothing solid is between V's eyes and the radio: keep the cabinet's collision (build_archive.py) clear of it
   dict(name='Fit_Radio',data='base\\gameplay\\devices\\home_appliances\\radio_sets\\radio_kitsch_1.ent',app='radio_kitsch',ref='$/fashion_house/fitting_radio',pos=(-2335.958,28.93,F+2.085),yaw=-90,pitch=0,scale=(1,1,1),kind='Device',ps='RadioControllerPS')]
# tray: drain along the open edge; glass: high end against the wall
P(g,'Shower_Tray','tray',BX,IN,F+.046,180,(SG-BX,(IN-30.45)/3,1)); P(g,'Shower_Glass','glass',SG,IN,F+.02,180,(1,(IN-30.45)/2,.7))
P(g,'Towel_Rack','rack',BX,29.79,F+1.35,-90); P(g,'Towel','towel',BX+.10,29.79,F+1.52,-90)   # wall between the door and the shower
# Boutique interior polish (0.9.57): rugs, glowing stage branches, indoor plants in luxury ceramic vessels, VIP table, desk & console accents, bathroom spa touches
M.update({
    'rug_a':D+'textiles\\carpet\\neokitsch_carpet\\neokitsch_carpet_a.mesh',
    'rug_b':D+'textiles\\carpet\\neokitsch_carpet\\neokitsch_carpet_b.mesh',
    'branch_a':D+'containers\\vases\\arasaka_vase_glow_01\\arasaka_branch_glow_01_a.mesh',
    'branch_b':D+'containers\\vases\\arasaka_vase_glow_01\\arasaka_branch_glow_01_b.mesh',
    'pot_vase':D+'containers\\vases\\rich_vase_large\\rich_vase_large_d.mesh',
    'desk_vase':D+'containers\\vases\\rich_vase_small\\rich_vase_small_a.mesh',
    'ficus':'base\\environment\\vegetation\\trees\\ficus\\ficus_low.mesh',
    'soil':'fashion_house\\props\\fh_soil.mesh',   # a round mound of earth, 1 m radius (props_soil.py)
    'bamboo':'base\\environment\\vegetation\\shrubs\\bamboo\\bamboo_konpeki_single_a.mesh',
    'sidetable':LR+'rich_asian_side_table\\rich_asian_side_table_a.mesh',
    'mag_c':D+'misc\\paper\\magazine\\magazine_c.mesh',
    'mag_i':D+'misc\\paper\\magazine\\magazine_i.mesh',
    'champagne':D+'food\\drinks\\drink_bottle\\drink_bottle_d_champagne.mesh',
    'flute':D+'dining_accessories\\tableware\\tableware_neokitsch\\tableware_neokitsch_a_glass_champagne_a.mesh',
    'candle':D+'lighting\\candles\\nkts_candle\\nkts_candle_a.mesh',
    'desk_lamp':D+'lighting\\residential\\corpo_lamp_desk\\corpo_lamp_desk_a.mesh',
    'desk_org':D+'misc\\office\\desk_organizer\\desk_organizer_a.mesh',
    'crane':D+'misc\\sculptures\\crane_sculpture_01\\crane_sculpture_01_a.mesh',
    'nkt_lamp':D+'lighting\\residential\\neokitsch_lamp\\neokitsch_lamp_a.mesh',
    'towel_rolls':D+'textiles\\bathwear\\towel\\towel_d_roll_pile.mesh',
})
# Showroom additions
P('20_Showroom','Rug_Showroom_Sofas','rug_b',-2324.20,20.20,12.845,90)
P('20_Showroom','Pot_Showroom_N1','pot_vase',-2333.20,25.25,12.850,0,(1.25,1.25,1.25))
P('20_Showroom','Plant_Showroom_N1','ficus',-2333.20,25.25,13.180,20,(.22,.22,.22))
P('20_Showroom','Pot_Entrance','pot_vase',-2335.60,12.00,12.840,0,(1.05,1.05,1.05))
# The pot's neck is only 7.3 cm in radius (times its scale). The bamboo's stems stand within 27 cm (times its scale) of a point at (-0.01, 0.035)
BS=.225; ba=math.radians(15); bx,by=-.01*BS,.035*BS
P('20_Showroom','Bamboo_Entrance','bamboo',-2335.60-(bx*math.cos(ba)-by*math.sin(ba)),12.00-(bx*math.sin(ba)+by*math.cos(ba)),12.840+1.05*.4355-.005,15,(BS,BS,BS))
# Soil: fills the neck 2 cm below the lip. The edge sits inside the thickness of the pot's wall
for n,x,y,z,s in(('N1',-2333.20,25.25,12.850,1.25),('Entrance',-2335.60,12.00,12.840,1.05)): P('20_Showroom',f'Soil_{n}','soil',x,y,z+s*.4355,0,(.0748*s,.0748*s,.09*s),'soil')
P('20_Showroom','Desk_Vase','desk_vase',-2326.45,13.05,13.515,0)
P('20_Showroom','Desk_Lamp','desk_lamp',-2327.35,13.75,13.640,-115)
P('20_Showroom','Desk_Organizer','desk_org',-2327.40,15.65,13.640,-135)
# Console table centred beneath Art_Kimono on the notch wall (y 16.82), clear of Back_Sofa_1
P('20_Showroom','Kimono_Console','sidetable',-2323.40,17.16,12.835,0)
P('20_Showroom','Crane_Sculpture','crane',-2322.90,17.16,13.641,0,(.55,.55,.55))
P('20_Showroom','Console_Lamp','nkt_lamp',-2323.90,17.16,13.640,0)
# Fitting room additions
P('30_Fitting_Room','Rug_FittingRoom','rug_a',-2330.92,29.10,12.855,0,(1.35,1.35,1.0))
P('30_Fitting_Room','Stage_Branch_L','branch_a',-2333.37,32.30,13.224,25)
P('30_Fitting_Room','Stage_Branch_R','branch_b',-2328.67,32.30,13.207,-35)
P('30_Fitting_Room','Mag_Future','mag_c',-2331.22,29.55,13.302,18)
P('30_Fitting_Room','Mag_Fashion','mag_i',-2331.12,29.62,13.317,-12)
P('30_Fitting_Room','Champagne_Bottle','champagne',-2330.65,29.72,13.302,0)
P('30_Fitting_Room','Champagne_Glass_1','flute',-2330.52,29.58,13.302,0)
P('30_Fitting_Room','Champagne_Glass_2','flute',-2330.62,29.50,13.302,45)
P('30_Fitting_Room','Table_Candle','candle',-2330.90,29.76,13.460,0)
# Bathroom spa additions (aligned cleanly on left and right counter ledges, clear of mirror & sink cutout)
P('35_Bathroom','Bath_Towels','towel_rolls',-2322.23,29.27,13.717,90)
P('35_Bathroom','Bath_Candle','candle',-2322.28,30.40,13.878,0)
g='40_Lights'
P(g,'Dome_Bath','dome',(BX+IE)/2,(BY+IN)/2,BC-.001,0,(1,1,1),'on')   # our own small dome, in the middle of the bathroom ceiling; FH_Light_Bath in build_archive.py goes with it
for n,x,y in(('A1',-2331.2,14.9),('A2',-2331.2,20.0),('A3',-2331.2,24.6),('B2',-2325.4,20.0),('B3',-2325.4,24.6),('F1',-2334.9,30.3),('F2',SX,30.3),('Stage',SX,34.1)): P(g,f'Panel_{n}','panel',x+.265,y,C-.01,0,(1,1,1),'gold')
P(g,'Panel_F3','panel',-2324.2+.265,27.385+.9,C-.01,0,(1,.6,1),'gold')   # 1.8 m, centred: only 2.7 m between the dividing wall (y 26.04) and the bathroom (28.73)
for i,y in enumerate((13.6,15.0)): P(g,f'Desk_Pendant_{i+1}','pendant',DX-.40,y,C)
# the strip's glowing face is local -Y; from 3 m away the game shows only that side, so it must face the room
for n,x,y,yaw in(('S1',-2332.24,S+.03,180),('S2',-2329.04,S+.03,180),('N1',-2326.7,NW-.03,0),('N2',-2323.7,NW-.03,0)): P(g,f'Wall_Strip_{n}','strip',x,y,14.0,yaw,(1,1,1),'gold_on')
def apply(src,dst):
    raw=open(src,encoding='utf-8').read(); w=json.loads(raw); old=w['childs'][0]; leaf=old['childs'][0]; door=[c for c in w['childs'] if c['name']=='02_Working_Door']
    G={}
    for g,n,m,x,y,z,yaw,pi,ro,s,app in O:
        if g not in G: G[g]={**{k:copy.deepcopy(v) for k,v in old.items() if k!='childs'},'name':g,'childs':[]}
        c=copy.deepcopy(leaf); r5=lambda v:round(v,5); c['name']='FH_'+n; c['pos']=dict(x=r5(x),y=r5(y),z=r5(z),w=0); p=c['spawnable']; p.update(spawnData=m,app=app,position=dict(c['pos']),rotation=dict(pitch=r5(pi),yaw=r5(yaw),roll=r5(ro)),scale=dict(x=r5(s[0]),y=r5(s[1]),z=r5(s[2]))); G[g]['childs'].append(c)
    kids=door[0]['childs']; bd=[k for k in kids if k['name']!='FashionHouse_Entrance_Door']; ent=[k for k in kids if k['name']=='FashionHouse_Entrance_Door'][0]
    ent['spawnable']['app']='doors_single_hinged_e_frosted'; ent['pos']['y']=ED; ent['spawnable']['position']['y']=ED   # glass; clear in game despite the name
    # sliding door: opens 1.5 m along its own +X (east), into the bathroom's south wall
    d=copy.deepcopy(ent); d['name']='FashionHouse_Bathroom_Door'; d['pos']=dict(x=BD,y=28.93,z=12.83,w=0); d['spawnable'].update(spawnData='base\\gameplay\\devices\\doors\\final\\single_door.ent',app='doors_single_neokitsch_l',nodeRef='$/fashion_house/bathroom_door',position=dict(d['pos']),rotation=dict(pitch=0.0,yaw=0.0,roll=0.0)); door[0]['childs']=[ent,d]
    for q in X:   # pieces that the mirror action switches on and off, so they carry a node ref
        c=copy.deepcopy(leaf if q['kind']=='Static Mesh' else ent); x,y,z=q['pos']; c['name']='FH_'+q['name']; c['pos']=dict(x=x,y=y,z=z,w=0); p=c['spawnable']
        p.update(spawnData=q['data'],app=q['app'],nodeRef=q['ref'],dataType=q['kind'],position=dict(c['pos']),rotation=dict(pitch=float(q['pitch']),yaw=float(q['yaw']),roll=0.0),scale=dict(zip('xyz',q['scale'])))
        if q['kind']=='Static Mesh': p.update(castShadows=0,castLocalShadows=0,castRayTracedGlobalShadows=0,castRayTracedLocalShadows=0)
        elif q['kind']=='Device': p.update(deviceClassName=q['ps'])
        else: p.update(modulePath='entity/entityTemplate',deviceClassName='GenericDeviceControllerPS')
        G['35_Bathroom']['childs'].append(c)
    w['childs']=[G[k] for k in sorted(G)]+door; json.dump(w,open(dst,'w',encoding='utf-8'),indent=2); return w
if __name__=='__main__':
    a=sys.argv[1:] or [r"N:\Mods\Cyberpunk 2077\Fashion House\worldbuilder\FashionHouse_v1.json"]; apply(a[0],a[-1]); names=[q[0]+q[1] for q in O]; assert len(set(names))==len(names); print(len(O),'pieces')
