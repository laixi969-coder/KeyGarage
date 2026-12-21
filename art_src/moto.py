"""Spark, a two-wheel companion to Comet. Each moving part has a local pivot."""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from forge import *
paint=material('Paint','ff471a',.34,.23)
rim=material('MotoRim','00deff',.55,.23)
white=material('Ice','f5f8ff',.15,.22)
glass=material('Visor','123659',.56,.14)
lamp=material('Glint','c0fcff')
led=material('Ruby','ff1934')
cyan=material('Flash','20eeff',.22)
rubber=material('Seat','191c26',0,.6)

def oval(p,d,m,rot=0):
    b.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=14,location=xyz(p))
    o=b.context.object
    o.scale=[abs(v) for v in xyz(d)]
    b.ops.object.shade_smooth()
    return finish(m,0,(rot,0,0))

# Ten curved spokes, machined hubs, ventilated discs and rounded shoulders.
for z,width,name in [(-1.19,.32,'FrontTyre'),(1.19,.43,'RearTyre')]:
    mid=(0,.57,z)
    # Hollow tyre, so the background shows through the blades and brake disc.
    section=[(.398,.42),(.398,-.42),(.447,-.5),(.49,-.464),(.545,-.324),(.565,-.16),(.57,0),(.565,.16),(.545,.324),(.49,.464),(.447,.5)]
    loops=72
    pts=[(width*x,.57+r*cos(k*2*pi/loops),z+r*sin(k*2*pi/loops)) for r,x in section for k in range(loops)]
    def idx(row,k):return row%len(section)*loops+k%loops
    mesh("Tyre",pts,[(idx(i,k),idx(i,k+1),idx(i+1,k+1),idx(i+1,k)) for i in range(len(section)) for k in range(loops)],tire,True)
    # Open wheel spokes, outer bead, floating slotted rotors and hub bolts.
    cyl(mid,.117,width+.013,dark,.016)
    for k in range(5):ring((width*.21*(k-2),.57,z),.402,.037,dark)
    for i in range(26):
        a=i*pi/13
        for s in (-1,1):
            box((s*.049,.57+.568*cos(a),z+.568*sin(a)),(.098,.004,.017),groove,0,(a,s*.31,0))
    for s in (-1,1):
        x=s*(width*.5+.008)
        ring((x,.57,z),.405,.022,rim)
        ring((x,.57,z),.434,.008,paint)
        for i in range(10):
            a=i*pi/5
            sideplate(s,[(z+r*sin(a+t),.57+r*cos(a+t)) for r,t in [(.117,0),(.3,.135),(.407,.171),(.406,.256),(.256,.32),(.107,.269)]],abs(x)-.046,.045,rim,.007)
        # Recessed dark carrier behind a bright double row of drilled vents.
        face=x+s*.028
        cyl((face,.57,z),.274,.016,steel,.003,n=48)
        cyl((face+s*.01,.57,z),.176,.016,dark,n=32)
        for r in [.174,.268]:ring((face+s*.012,.57,z),r,.004,steel)
        for i in range(32):
            for r,t in [(.247,0),(.213,.092)]:
                a=i*pi/16+t
                cyl((face+s*.01,.57+r*cos(a),z+r*sin(a)),.010,.006,groove,n=7)
        for i in range(8):
            a=i*pi/4
            cyl((face+s*.024,.57+.143*cos(a),z+.143*sin(a)),.013,.019,steel,n=8)
        cyl((face+s*.034,.57,z),.107,.042,groove,.005,n=16)
        cyl((face+s*.085,.57,z),.064,.095,steel,.006,n=8)
        cyl((face+s*.135,.57,z),.038,.009,dark,n=16)
    group(name,mid)

# Each wheel travels with its own suspension and axle pivot.
for s in (-1,1):
    rod((s*.251,.57,-1.19),(s*.251,1.69,-.75),.067,gold,16)
    rod((s*.251,.56,-1.19),(s*.251,.94,-1.04),.084,steel,16)
    box((s*.228,.64,-1.00),(.089,.18,.102),brake,.027,(.31,0,0))
loft([(-1.69,.12,1.026,.991),(-1.49,.208,1.171,1.103),(-1.2,.225,1.236,1.155),(-.96,.206,1.19,1.104),(-.83,.154,1.091,1.066)],paint)
group('Fork',(0,.57,-1.19))
for s in (-1,1):
    rod((s*.29,.57,1.19),(s*.23,.75,.05),.092,dark)
    rod((s*.29,.57,1.19),(s*.27,.98,.37),.052,steel)
    rod((s*.26,.66,.67),(s*.26,1.24,.47),.063,brake,12)
    for i in range(7):
        rod((s*.26,.70+i*.062,.66-i*.021),(s*.26,.729+i*.062,.65-i*.021),.085,gold)
group('Swing',(0,.57,1.19))
for s in (-1,1):
    rod((s*.23,1.61,-.75),(s*.655,1.62,-.596),.052,dark)
    rod((s*.46,1.62,-.67),(s*.646,1.62,-.591),.066,rubber)
    oval((s*.66,1.62,-.59),(.045,.069,.065),gold)
    rod((s*.406,1.409,-1.026),(s*.692,1.829,-1.036),.027,dark)
    oval((s*.705,1.849,-1.025),(.149,.071,.058),dark)
    oval((s*.705,1.849,-.99),(.114,.048,.022),steel)
    rod((s*.526,1.639,-.672),(s*.74,1.623,-.723),.017,steel,12)
    for n in range(6):cyl((s*(.49+n*.026),1.627,-.629),.071,.007,groove,n=16)
group('Bars',(0,1.61,-.75))
for s in (-1,1):
    o=loft([(-1.04,.028,1.5,1.38),(-.702,.188,1.425,1.056),(-.52,.188,1.31,.61),(-.31,.163,1.26,.509),(-.23,.128,1.245,.813),(.147,.05,1.203,1.12)],paint,.38)
    o.location.x=s*.376
    # Each fairing is a curved, tapering surface; livery follows its bend.
    def fairing(coords,m,d=0.):
        def point(z,y):
            x=.618-.334*(y-1.04)**2-.172*(z+.415)**2+.009*sin(y*10+z*4)+d
            return (s*x,y,z)
        rows=[]
        for z,top,bottom in coords:
            for t in range(7):
                rows.append(point(z,bottom+(top-bottom)*t/6))
        faces=[]
        for i in range(len(coords)-1):
            for j in range(6):
                k=i*7+j
                f=(k,k+1,k+8,k+7)
                faces.append(f if s>0 else f[::-1])
        o=mesh('Fairing',rows,faces,m,True)
        shell=o.modifiers.new('Return lip','SOLIDIFY')
        shell.thickness=.024 if d==0 else .008
        shell.offset=-1
    fairing([(-1.318,1.543,1.508),(-1.108,1.573,1.346),(-.864,1.521,1.116),(-.645,1.482,.713),(-.496,1.42,.41),(-.299,1.368,.341),(-.055,1.306,.437),(.143,1.243,.966),(.344,1.27,1.221)],dark)
    fairing([(-1.301,1.585,1.521),(-1.09,1.589,1.467),(-.867,1.546,1.429),(-.549,1.473,1.395),(-.345,1.388,1.375)],paint,.023)
    fairing([(-.964,1.148,1.125),(-.774,1.252,1.031),(-.592,1.233,.645),(-.43,1.135,.378),(-.31,1.098,.326),(-.189,1.022,.621),(-.067,.98,.89)],paint,.036)
    fairing([(-.632,.786,.699),(-.477,.673,.286),(-.241,.563,.234),(.064,.416,.225),(.317,.423,.262),(.679,.537,.297)],paint,.012)
    # The red chevron is laminated along the fairing, not a flat side panel.
    for offset,m,width in [(0,white,.012),(.023,brake,.053),(.083,groove,.015)]:
        path=[(-.938,1.185,.005),(-.747,1.269,.68),(-.613,1.277,1),(-.521,1.245,1.1),(-.417,1.128,1.42),(-.32,1.072,1),(-.038,1.061,.075)]
        fairing([(z,y-offset*t,y-(offset+width)*t) for z,y,t in path],m,.056)
    fairing([(-.544,.632,.601),(-.46,.88,.684),(-.328,.971,.847),(-.226,.986,.969)],dark,.048)
    fairing([(-.461,.533,.49),(-.379,.64,.614),(-.213,.753,.741)],dark,.049)
    sideplate(s,[(-.473,.341),(.541,.274),(.653,.335),(-.173,.406)],.453,.023,dark)
    sideplate(s,[(-.42,.332),(.363,.301),(.526,.322),(-.212,.369)],.48,.007,brake,.002)
    group('CowlL'  if s<0 else 'CowlR',(s*.38,1.105,-.51))

# Central frame
for s in (-1,1):
    rod((s*.32,.61,.46),(s*.34,1.39,-.66),.062,steel)
    rod((s*.23,.82,.32),(s*.204,1.45,1.23),.055,dark)
    rod((s*.24,1.17,-.2),(s*.29,1.28,.76),.076,dark)
    rod((s*.22,.64,.39),(s*.52,.64,.39),.044,steel)
    # Exposed clutch case, cooling fins, silver rear set and trellis.
    for i in range(6):
        box((s*.452,.911+.039*i,.087),(.16,.014,.323),steel,.006)
    for x,r,length,m in [(.425,.262,.221,dark),(.532,.237,.064,groove),(.569,.199,.036,dark),(.591,.141,.018,groove),(.604,.045,.014,steel)]:
        cyl((s*x,.764,.195),r,length,m,.007,n=32)
    ring((s*.579,.764,.195),.19,.009,steel)
    for k in range(9):
        a=k*2*pi/9
        cyl((s*.575,.764+.215*cos(a),.195+.215*sin(a)),.014,.034,steel,n=6)
    rod((s*.433,1.19,.07),(s*.48,.694,.577),.044,dark,16)
    rod((s*.435,.748,.529),(s*.39,1.403,1.122),.032,steel,16)
    rod((s*.44,1.19,.17),(s*.39,1.37,1.1),.041,dark,16)
    sideplate(s,[(.39,.893),(.418,.66),(.817,.811),(.521,.793)],.48,.044,steel)
    for i in range(4):
        rod((s*.33,.474+i*.012,-.257),(s*.352,.323,.407-.047*i),.022,steel)
    rod((s*.25,.45,-.35),(s*.34,.45,.56),.055,steel)
    rod((s*.32,.45,.52),(s*.404,.74,.93),.055,steel)
box((0,.82,-.03),(.69,.76,1.1),dark,.17)
for i in range(6):
    box((0,.8+i*.063,-.399),(.85,.032,.277),steel,.01)
# Belly pan
loft([(-.681,.196,.686,.423),(-.506,.405,.578,.282),(.09,.41,.5,.327),(.49,.3,.492,.405)],paint,.38)
# Fuel tank, seat and rising tail
loft([(-.9,.179,1.426,1.231),(-.594,.35,1.666,1.172),(-.29,.443,1.685,1.135),(.018,.419,1.527,1.091),(.275,.276,1.342,1.106)],paint,.74)
cyl((0,1.674,-.401),.113,.027,steel,rot=(0,0,0),n=32)
cyl((0,1.691,-.401),.072,.012,dark,rot=(0,0,0),n=24)
for s in (-1,1):
    for k in range(3):
        sideplate(s,[(-.5+k*.062,1.606),(-.456+k*.062,1.584),(-.377+k*.062,1.456),(-.431+k*.062,1.471)],.416,.014,dark)
    rod((s*.341,.504,.83),(s*.46,.602,.236),.026,steel)
    for k in range(8):
        rod((s*.365,.72+k*.031,.11),(s*.488,.736+k*.031,.204),.013,steel)
group('Chassis',(0,.95,0))
loft([(-.049,.215,1.351,1.264),(.153,.296,1.345,1.202),(.549,.314,1.384,1.151),(.863,.256,1.526,1.298),(1.1,.23,1.554,1.38)],rubber)
loft([(.32,.258,1.214,1.014),(.774,.369,1.428,1.155),(1.112,.32,1.579,1.276),(1.526,.216,1.599,1.474)],paint,.43)
for s in (-1,1):
    sideplate(s,[(.526,1.221),(.765,1.352),(1.104,1.522),(1.323,1.525),(.936,1.319)],.339,.019,dark)
    sideplate(s,[(.771,1.351),(1.175,1.547),(1.309,1.545),(.899,1.385)],.362,.009,white,.003)
    sideplate(s,[(1.102,1.569),(1.411,1.568),(1.287,1.54),(1.07,1.533)],.36,.011,brake,.003)
    box((s*.176,1.495,1.424),(.304,.085,.085),led,.029,(0,-s*.32,s*.16))
box((0,1.518,1.528),(.364,.073,.059),led,.02)
loft([(.73,.244,1.501,1.42),(1.061,.281,1.634,1.527),(1.349,.174,1.68,1.54),(1.49,.092,1.676,1.603)],rubber)
for s in (-1,1):
    rod((0,1.508,1.566),(s*.272,1.583,1.394),.019,led,10)
    rod((0,1.449,1.565),(s*.202,1.471,1.443),.021,dark,10)
group('Tail',(0,1.32,.28))
# Twin headlamps and fairing
loft([(-1.602,.134,1.386,1.33),(-1.419,.406,1.506,1.292),(-1.179,.477,1.634,1.253),(-.948,.39,1.677,1.305),(-.721,.285,1.486,1.23)],paint,.43)
loft([(-1.672,.071,1.35,1.258),(-1.528,.278,1.438,1.183),(-1.339,.432,1.536,1.152),(-1.064,.481,1.59,1.112),(-.867,.421,1.47,.992)],dark,.64)
for s in (-1,1):
    # Split projector eyes with a continuous LED eyebrow and deep smoked sockets.
    def mask(points,m,d):
        plate([(s*x,y,-1.753+.554*x+.813*(y-1.32)+d) for x,y in points],(0,0,.064),m,.009)
    mask([(.011,1.282),(.126,1.496),(.412,1.623),(.567,1.581),(.443,1.326),(.243,1.269)],paint,.016)
    mask([(.039,1.303),(.107,1.464),(.301,1.531),(.541,1.578),(.411,1.352),(.198,1.308)],dark,-.013)
    mask([(.107,1.346),(.167,1.449),(.49,1.539),(.383,1.399),(.186,1.351)],glass,-.031)
    mask([(.106,1.416),(.152,1.468),(.484,1.54),(.426,1.497),(.219,1.437)],lamp,-.049)
    for i in range(2):
        x=.206+.109*i
        z=-1.82+.554*x+.813*(.065+i*.04)
        hub(s*x,1.385+i*.04,z,.048,.029,steel)
        hub(s*x,1.385+i*.04,z-.016,.032,.023,lamp)
    mask([(.018,1.347),(.149,1.495),(.269,1.649),(.053,1.56)],dark,.009)
    mask([(.011,1.308),(.068,1.323),(.126,1.572),(.042,1.647)],paint,-.042)
    mask([(.087,1.531),(.181,1.664),(.306,1.68),(.223,1.638)],brake,-.006)
    rod((s*.114,1.486,-1.579),(s*.254,1.619,-1.333),.027,paint,12)
    rod((s*.254,1.619,-1.333),(s*.353,1.756,-1.075),.024,dark,12)
group('Mask' ,(0,1.41,-1.19))
loft([(-1.589,.113,1.485,1.465),(-1.312,.304,1.637,1.528),(-1.019,.323,1.789,1.71),(-.791,.296,1.911,1.837),(-.729,.23,1.934,1.892)],glass,.88)
group('Windshield',(0,1.49,-1.3))
for s in (-1,1):
    # Continuous collector, polished sleeve, pair of retaining bands, hollow tip.
    def at(t):return (s*(.493+.11*t),.484+.504*t,.4+1.139*t)
    rod((s*.376,.36,.148),at(.15),.065,steel,24)
    for a,c,r,m in [(0,.24,.076,steel),(.14,.23,.097,dark),(.21,.29,.126,steel),(.284,.912,.156,steel),(.305,.349,.164,dark),(.829,.875,.163,dark),(.90,.977,.14,groove),(.97,1.,.108,steel),(.995,1.005,.088,dark)]:
        rod(at(a),at(c),r,m,40)
    group('PipeL'  if s<0 else 'PipeR',(s*.431,.735,1.02))
for s in (-1,1):
    box((s*.602,1.219,-.615),(.414,.071,.28),dark,.023,(.12,-s*.37,s*.14))
    box((s*.776,1.286,-.53),(.05,.145,.33),paint,.019,(.19,-s*.32,s*.19))
    box((s*.342,1.51,1.217),(.321,.063,.418),white,.029,(-.25,-s*.25,s*.24))
    box((s*.492,1.596,1.259),(.031,.193,.388),paint,.015,(-.24,0,s*.13))
    group('WingL' if s<0 else 'WingR',(s*.535,1.37,.28))
# Helmeted robot. Feet meet the pegs and both hands rest on the grips.
oval((0,1.453,.414),(.337,.217,.305),dark)
oval((0,1.76,.224),(.374,.461,.265),white,-.53)
oval((0,1.802,.374),(.304,.322,.224),paint,-.56)
# Recessed battery pack with a running light and twin chevrons.
box((0,1.786,.571),(.411,.421,.109),dark,.052,(-.49,0,0))
for s in (-1,1):
    for y in (1.745,1.85):
        box((s*.074,y,.644-(y-1.786)*.51),(.166,.04,.032),cyan if y<1.8 else white,.011,(-.49,0,s*.39))
for s in (-1,1):
    rod((s*.207,1.452,.424),(s*.478,1.106,-.036),.14,dark)
    oval((s*.484,1.106,-.036),(.143,.16,.166),white)
    rod((s*.47,1.085,-.022),(s*.461,.739,.394),.117,white)
    oval((s*.46,.743,.279),(.122,.117,.216),dark)
    oval((s*.32,1.95,.081),(.17,.154,.166),paint)
    rod((s*.329,1.945,.081),(s*.575,1.667,-.084),.114,dark)
    oval((s*.575,1.668,-.084),(.121,.117,.115),paint)
    rod((s*.57,1.676,-.083),(s*.535,1.62,-.602),.097,white)
    oval((s*.548,1.637,-.616),(.124,.117,.116),dark)
oval((0,2.288,-.153),(.423,.41,.435),paint)
oval((0,2.298,-.278),(.43,.298,.401),glass)
for s in (-1,1):
    oval((s*.134,2.313,-.647),(.038,.08,.031),cyan)
    cyl((s*.408,2.276,-.112),.135,.083,dark,n=24)
    cyl((s*.452,2.276,-.112),.097,.03,paint,n=24)
oval((0,2.325,-.104),(.115,.389,.412),dark)
for s in (-1,1):
    box((s*.093,2.241,.276),(.19,.057,.04),dark,.016,(0,s*.25,s*.39))
group('Pilot')
# Recessed glass face and swept cheek fins. Pivot at the shared neck joint.
eye=material('Eyes','7cf6ff')
helmet(paint,eye,True,led)
group('SparkHead')
for s in [-1,1]:
    badge(s,[(.192,.988),(.466,.746),(.887,1.435),(.933,.947),(.57,.291),(.434,.293)],-.497,.204,paint,.038)
    badge(s,[(.43,.675),(.885,1.18),(.868,.934),(.548,.51)],-.521,.061,dark,.017)
    badge(s,[(.566,.704),(.87,1.112),(.826,.965)],-.536,.035,led,.007)
    group('BladeL' if s<0 else 'BladeR',(s*.54,1.401,0))
export('moto')
