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
        ring((x,.57,z),.434,.013,paint)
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
# A thin rolled fender concentric to the tyre rather than a solid cap.
for s in (-1,1):
    for inner,outer,m in [(0,.23,paint),(.185,.226,dark)]:
        rows=[]
        faces=[]
        for i in range(25):
            a=-1.097+i*1.84/24
            w=(.6+.4*sin(pi*i/24))
            for j in range(6):
                x=(inner+(outer-inner)*j/5)*w
                r=.644-.062*(x/.23)**3+(.008 if inner else 0)
                rows.append((s*x,.57+r*cos(a),-1.19+r*sin(a)))
                if i and j:
                    k=i*6+j
                    faces.append((k,k-6,k-7,k-1) if s>0 else (k,k-1,k-7,k-6))
        obj=mesh('Fender',rows,faces,m,True)
        obj.modifiers.new("Edge","SOLIDIFY").thickness=.012
    sideplate(s,[(-1.38,1.103),(-1.09,1.16),(-1.03,1.058),(-1.128,.816)],.2,.054,paint,.012)
    sideplate(s,[(-1.303,1.082),(-1.201,1.082),(-1.134,.923)],.251,.008,dark,.003)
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
    rod((s*.406,1.409,-1.026),(s*.751,1.814,-1.036),.027,dark)
    oval((s*.773,1.844,-1.025),(.149,.071,.058),dark)
    oval((s*.773,1.844,-.99),(.114,.048,.022),steel)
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
    # One large aerodynamic flank, split by the rising red and ivory
    # boomerang. A return at the knee leaves the clutch cover exposed.
    fairing([(-1.39,1.521,1.503),(-1.173,1.588,1.348),(-.839,1.526,1.072),(-.63,1.479,.682),(-.44,1.412,.361),(-.256,1.35,.331),(-.056,1.281,.452),(.125,1.254,.985),(.406,1.241,1.187)],dark)
    fairing([(-1.373,1.558,1.513),(-1.146,1.629,1.526),(-.94,1.583,1.481),(-.742,1.531,1.416),(-.412,1.43,1.414)],paint,.022)
    fairing([(-1.127,1.318,1.305),(-.867,1.441,1.122),(-.713,1.448,.946),(-.516,1.396,.427),(-.325,1.321,.31),(-.159,1.217,.337),(.041,1.156,.914),(.301,1.214,1.168)],paint,.03)
    fairing([(-.841,1.188,1.143),(-.731,1.185,.973),(-.501,.74,.479),(-.428,.432,.387),(-.372,.319,.308)],dark,.044)
    fairing([(-.749,1.141,1.089),(-.588,1.16,.594),(-.479,.796,.376),(-.361,.612,.29),(-.169,.496,.225),(.155,.397,.223),(.51,.433,.277),(.738,.511,.355)],paint,.054)
    fairing([(-.54,.423,.396),(-.34,.35,.271),(-.066,.321,.183),(.347,.303,.179),(.702,.393,.333)],dark,.061)
    for offset,m,width in [(0,white,.026),(.028,led,.073),(.106,dark,.047)]:
        path=[(-.971,1.418,.12),(-.714,1.447,.51),(-.433,1.408,.84),(-.133,1.314,1.),(.24,1.241,.009)]
        fairing([(z,y-offset*t,y-(offset+width)*t) for z,y,t in path],m,.064)
    # Steep diagonal twin slash from the tank to the containment pan.
    for coords,m,d in [
        ([(-.653,.623,.57),(-.482,.871,.608),(-.257,1.18,.84),(-.036,1.246,1.052),(.235,1.173,1.123)],dark,.067),
        ([(-.631,.627,.62),(-.419,.903,.745),(-.181,1.167,1.006),(.212,1.192,1.185)],white,.073),
        ([(-.612,.649,.64),(-.388,.901,.802),(-.158,1.163,1.076),(.187,1.19,1.183)],led,.083),
        ([(-.441,.461,.447),(-.245,.617,.501),(-.074,.655,.601)],dark,.072),
        ([(-.455,.326,.306),(-.21,.346,.315),(.171,.318,.291),(.447,.33,.314)],led,.074)]:
        fairing(coords,m,d)
    for k in range(3):
        z=-.875+k*.082
        fairing([(z,1.353,1.311),(z+.058,1.362,1.321),(z+.148,1.234,1.223)],groove,.071)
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
loft([(-.9,.179,1.426,1.231),(-.692,.373,1.68,1.172),(-.53,.441,1.73,1.162),(-.29,.478,1.717,1.135),(-.141,.473,1.676,1.116),(.065,.408,1.49,1.091),(.275,.276,1.342,1.106)],paint,.74)
cyl((0,1.732,-.401),.113,.027,steel,rot=(0,0,0),n=32)
cyl((0,1.749,-.401),.072,.012,dark,rot=(0,0,0),n=24)
for s in (-1,1):
    for k in range(3):
        sideplate(s,[(-.5+k*.062,1.606),(-.456+k*.062,1.584),(-.377+k*.062,1.456),(-.431+k*.062,1.471)],.416,.014,dark)
    rod((s*.341,.504,.83),(s*.46,.602,.236),.026,steel)
    for k in range(8):
        rod((s*.365,.72+k*.031,.11),(s*.488,.736+k*.031,.204),.013,steel)
group('Chassis',(0,.95,0))
loft([(-.049,.215,1.351,1.264),(.153,.296,1.345,1.202),(.549,.314,1.384,1.151),(.863,.256,1.526,1.298),(1.1,.23,1.554,1.38)],rubber)
loft([(.32,.258,1.214,1.014),(.774,.369,1.428,1.155),(1.112,.32,1.579,1.276),(1.739,.125,1.741,1.62)],paint,.43)
for s in (-1,1):
    sideplate(s,[(.526,1.221),(.765,1.352),(1.104,1.522),(1.323,1.525),(.936,1.319)],.339,.019,dark)
    sideplate(s,[(.771,1.351),(1.175,1.547),(1.309,1.545),(.899,1.385)],.362,.009,white,.003)
    sideplate(s,[(1.102,1.569),(1.411,1.568),(1.287,1.54),(1.07,1.533)],.36,.011,brake,.003)
    plate([(s*x,y,z) for x,y,z in [(.164,1.661,1.755),(.431,1.583,1.132),(.382,1.441,1.158),(.051,1.511,1.753)]],(0,-.035,0),dark,.009)
    plate([(s*x,y,z) for x,y,z in [(.123,1.672,1.719),(.395,1.601,1.201),(.411,1.636,1.137),(.136,1.728,1.694)]],(0,-.047,0),paint,.012)
    plate([(s*x,y,z) for x,y,z in [(0,1.512,1.798),(.162,1.525,1.764),(.411,1.552,1.245),(.046,1.389,1.637)]],(0,-.044,-.014),dark,.006)
    for i in range(2):
        y=1.535-.089*i
        rod((0,y,1.792-i*.069),(s*(.285-.047*i),y+.11,1.59-i*.063),.031-i*.007,led,16)
        rod((s*(.285-.047*i),y+.11,1.59-i*.063),(s*.38,y+.033,1.276-i*.062),.029-i*.006,led,16)
loft([(.69,.244,1.498,1.433),(1.006,.286,1.615,1.513),(1.344,.229,1.696,1.551),(1.637,.111,1.766,1.664)],rubber)
group('Tail',(0,1.32,.28))
# Twin headlamps and fairing
loft([(-1.602,.134,1.386,1.33),(-1.419,.406,1.506,1.292),(-1.179,.477,1.634,1.253),(-.948,.39,1.677,1.305),(-.721,.285,1.486,1.23)],paint,.43)
loft([(-1.672,.071,1.35,1.258),(-1.528,.278,1.438,1.183),(-1.339,.432,1.536,1.152),(-1.064,.481,1.59,1.112),(-.867,.421,1.47,.992)],dark,.64)
for s in (-1,1):
    # Race nose. The split shields wrap into the dark cowl, leaving a
    # sharp centre and luminous blades like the two sides of a wing.
    def mask(points,m,depth):
        plate([(s*x,y,-1.819+.624*x+.714*(y-1.322)+depth) for x,y in points],(0,0,.059),m,.006)
    mask([(.003,1.261),(.084,1.474),(.279,1.632),(.579,1.568),(.548,1.373),(.337,1.235),(.105,1.189)],dark,.012)
    mask([(.016,1.314),(.071,1.481),(.213,1.637),(.572,1.601),(.594,1.522),(.236,1.41)],paint,-.006)
    mask([(.044,1.311),(.169,1.502),(.55,1.633),(.522,1.516),(.374,1.349),(.221,1.303)],dark,-.034)
    mask([(.103,1.35),(.222,1.479),(.517,1.598),(.414,1.422),(.278,1.354)],glass,-.053)
    mask([(.117,1.369),(.23,1.471),(.512,1.592),(.4,1.45),(.278,1.391)],lamp,-.071)
    mask([(.104,1.353),(.276,1.368),(.409,1.426),(.367,1.377),(.299,1.352)],white,-.075)
    for x in [.297,.353,.409]:
        mask([(x,1.392+(x-.284)*.52),(x+.005,1.444+(x-.242)*.45),(x+.021,1.451+(x-.242)*.45),(x+.012,1.389+(x-.284)*.52)],steel,-.08)
    mask([(.004,1.278),(.017,1.582),(.123,1.663),(.273,1.688),(.14,1.498)],dark,-.061)
    mask([(.03,1.359),(.224,1.608),(.451,1.735),(.323,1.592),(.153,1.477)],paint,-.092)
    mask([(.109,1.517),(.253,1.671),(.397,1.74),(.284,1.637)],led,-.099)
    mask([(.12,1.526),(.283,1.673),(.38,1.718),(.239,1.656)],white,-.105)
    mask([(.006,1.246),(.208,1.218),(.406,1.296),(.243,1.211),(.062,1.187)],paint,-.009)
    rod((s*.254,1.619,-1.333),(s*.353,1.756,-1.075),.024,dark,12)
group('Mask' ,(0,1.41,-1.19))
loft([(-1.601,.103,1.553,1.445),(-1.37,.302,1.698,1.516),(-1.154,.356,1.841,1.629),(-.969,.359,1.927,1.724),(-.877,.323,1.967,1.812),(-.785,.223,2.001,1.902)],glass,.88)
group('Windshield',(0,1.49,-1.3))
for s in (-1,1):
    # Continuous collector, polished sleeve, pair of retaining bands, hollow tip.
    def at(t):return (s*(.48+.176*t),.436+.708*t,.334+1.168*t)
    rod((s*.376,.36,.148),at(.15),.065,steel,24)
    for a,c,r,m in [(0,.24,.076,steel),(.14,.23,.097,dark),(.21,.29,.126,steel),(.284,.912,.156,steel),(.301,.421,.162,dark),(.443,.751,.158,groove),(.829,.875,.163,dark),(.90,.977,.14,groove),(.97,1.,.108,steel),(.995,1.005,.088,dark)]:
        rod(at(a),at(c),r,m,40)
    pipe=group('PipeL' if s<0 else 'PipeR',(s*.431,.735,1.02))
    socket(pipe,'OutletL' if s<0 else 'OutletR',at(1.005))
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
    # Matching swept pinstripes and rear vent on the helmet.
    for h,m in [(0,white),(.041,led)]:
        path=[(.11,2.565,.133),(.191,2.476,.195),(.318,2.381,.138),(.405,2.305,-.008)]
        plate([(s*x,y+h,z) for x,y,z in path]+[(s*x,y+h-.025,z) for x,y,z in path[::-1]],(0,.005,-.022),m,.003)
    rod((s*.053,2.123,.258),(s*.281,2.213,.188),.022,cyan)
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
