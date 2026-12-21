"""Joint-local armour. Vertical shells are lofted around the mechanical links."""
import pathlib,sys
sys.path.insert(0,str(pathlib.Path(__file__).parent))
from forge import *
paint=material('Paint','ffb314',.41,.2)
eye=material('Eyes','65fbff')
smoke=material('Graphite','1b2533',.55,.27)
# Profiles go from top to bottom. cx and cz form the swept spine of the panel.
def shell(rows,m,side=1):
    v=[];faces=[];n=36
    for y,cx,cz,w,d in rows:
        for j in range(n):
            a=2*pi*j/n
            v.append((side*cx+w*cos(a),y,cz+d*sin(a)))
    for i in range(len(rows)-1):
        for j in range(n):
            a=i*n+j; c=i*n+(j+1)%n
            faces.append((a,c,c+n,a+n))
    faces.extend([list(reversed(range(n))),list(range(len(v)-n,len(v)))])
    o=mesh('Cowling',v,faces,m,True)
    for f in list(o.data.polygons)[-2:]:f.use_smooth=False

def joint(p,r,d):
    x,y,z=p
    cyl(p,r,d,groove,.018,n=32)
    for s in (-1,1):
        cyl((x+s*d/2,y,z),r*.74,.042,steel,.008,n=24)
        cyl((x+s*(d/2+.022),y,z),r*.44,.031,dark,.006,n=12)
        cyl((x+s*(d/2+.039),y,z),r*.19,.019,steel,n=6)

def piston(a,c,r):
    half=tuple(.4*x+.6*y for x,y in zip(a,c))
    rod(a,half,r,groove,20)
    rod(half,c,r*.68,steel,16)
    rod(half,tuple(x*.9+y*.1 for x,y in zip(half,c)),r*1.09,steel,20)

for s,n in [(-1,'L'),(1,'R')]:
    # All limb origins coincide with the pivots used by vehicle.gd.
    joint((0,.0,.0),.145,.389)
    box((0,-.24,-.138),(.512,.142,.891),dark,.062)
    loft([(-.657,.137,-.166,-.277),(-.606,.24,-.073,-.273),(-.29,.26,.032,-.264),(-.15,.234,.039,-.243),(.122,.214,-.019,-.251),(.241,.151,-.098,-.252)],paint,.53)
    loft([(-.656,.124,-.151,-.244),(-.577,.13,-.071,-.204),(-.334,.124,.017,-.069),(-.13,.122,.093,.018)],steel,.44)
    box((0,-.174,-.606),(.231,.114,.134),smoke,.019)
    # A split toe cap wraps the sole and leaves the dark tread exposed.
    badge(s,[(-.223,-.195),(-.13,-.108),(.093,-.084),(.236,-.161),(.232,-.224),(-.19,-.228)],-.617,.234,paint,.018)
    sideplate(s,[(-.483,-.129),(-.109,.048),(.144,-.114),(.128,-.185),(-.158,-.128)],.19,.067,paint,.014)
    group('Foot'+n)
    joint((0,0,0),.165,.449)
    shell([(.047,0,0,.191,.186),(-.318,.025,0,.234,.221),(-.59,.046,0,.187,.186),(-.991,.006,0,.125,.16)],smoke,s)
    for k in (-1,1):piston((.105*k,-.162,-.123),(.09*k,-1.,-.154),.049)
    shell([(-.063,.014,-.034,.148,.21),(-.204,.052,0,.231,.274),(-.405,.089,.012,.247,.286),(-.749,.094,-.017,.171,.219),(-.978,.037,-.026,.131,.187)],paint,s)
    badge(s,[(-.117,-.19),(.10,-.294),(.12,-.446),(-.053,-.932),(-.118,-.765)],-.271,.172,smoke,.026)
    piston((.041*s,-.32,-.271),(-.085*s,-.878,-.244),.037)
    badge(s,[(-.214,.048),(-.093,.159),(.134,.14),(.214,-.04),(.088,-.24),(-.106,-.212)],-.299,.239,steel,.041)
    badge(s,[(-.185,.021),(-.077,.118),(.117,.102),(.187,-.016),(.04,-.161)],-.313,.095,groove,.019)
    shell([(-.894,0,0,.13,.19),(-1.004,.003,0,.193,.214),(-1.083,0,0,.152,.181)],paint)
    # The upper greave runs behind the knee and along the inboard ram.
    shell([(-.114,-.071,-.075,.121,.144),(-.251,-.071,-.084,.201,.229),(-.479,-.094,-.066,.163,.207),(-.837,-.103,-.106,.046,.111)],paint,s)
    badge(s,[(-.239,-.168),(-.066,-.239),(.065,-.251),(.156,-.152),(.125,-.303),(-.037,-.425),(-.177,-.327)],-.31,.112,paint,.021)
    badge(s,[(-.14,.064),(-.062,.132),(.146,.086),(.081,-.098),(-.047,-.158)],-.333,.063,steel,.013)
    group('Shin'+n)
    joint((0,0,0),.18,.326)
    shell([(.01,0,0,.146,.18),(-.166,0,0,.213,.23),(-.387,.014,0,.189,.214),(-.621,0,0,.123,.133)],groove,s)
    shell([(-.035,.092,0,.074,.125),(-.162,.125,-.025,.152,.217),(-.349,.14,-.01,.135,.224),(-.554,.134,-.02,.062,.13)],paint,s)
    for k in (-1,1):piston((s*k*.067,-.094,-.184),(s*k*.062,-.591,-.096),.043)
    group('Leg'+n)
    joint((0,0,0),.218,.444)
    shell([(.282,.01,0,.076,.11),(.196,.038,.02,.237,.268),(.017,.048,0,.292,.309),(-.173,.091,.032,.223,.239),(-.266,.086,0,.11,.151)],paint,s)
    badge(s,[(-.222,.116),(.086,.275),(.431,.198),(.219,.024),(.019,-.183)],-.214,.296,paint,.024)
    for k in (-1,1):piston((s*k*.087,-.145,-.003),(s*k*.062,-.701,-.043),.071)
    rod((0,-.125,.047),(0,-.707,.059),.107,dark,16)
    joint((.044*s,-.713,0),.129,.271)
    group('Arm'+n)
    # Car-only wheel arches rise on the same telescoping shoulder mounts
    # as the front hubs. The bike retains its separate swept vanes.
    steps=23
    def arch(r,w,offset,m):
        pts=[]
        for i in range(steps):
            t=i/(steps-1)
            a=-1.12+2.195*t
            span=w*(.58+.42*sin(pi*t))
            for lateral,rad in [(-span,r),(-span*.74,r+.058),(span*.74,r+.058),(span,r),(span,r-.029),(-span,r-.029)]:
                pts.append((s*(lateral+offset),rad*cos(a),rad*sin(a)))
        quads=[(6*j+k,6*j+(k+1)%6,6*(j+1)+(k+1)%6,6*(j+1)+k) for j in range(steps-1) for k in range(6)]
        quads.extend([tuple(reversed(range(6))),tuple(range(len(pts)-6,len(pts)))])
        if s>0:quads=[f[::-1] for f in quads]
        mesh("Arch",pts,quads,m,True)
    arch(.425,.241,0,paint)
    sideplate(s,[(-.298,.312),(-.116,.459),(.203,.441),(.437,.268),(.145,.362),(-.088,.394)],.203,.048,paint,.009)
    group('Arch'+n)
    piston((0,-.018,.014),(0,-.83,-.01),.129)
    shell([(-.061,.085,.002,.083,.12),(-.198,.049,0,.219,.224),(-.354,.046,0,.212,.221),(-.614,.045,-.011,.163,.181),(-.824,.104,0,.082,.091)],paint,s)
    badge(s,[(.032,-.089),(.269,-.207),(.255,-.499),(.123,-.752),(.132,-.41)],-.181,.22,paint,.024)
    badge(s,[(-.141,-.193),(.01,-.276),(.065,-.482),(-.075,-.694),(-.051,-.435)],-.223,.129,smoke,.012)
    for k in (-1,1):piston((s*k*.058,-.538,-.119),(s*k*.072,-.858,-.124),.032)
    cyl((0,-.786,-.04),.118,.154,steel,.019,(0,0,0),24)
    shell([(-.101,-.006,-.059,.026,.092),(-.281,-.049,-.076,.15,.194),(-.459,-.063,-.098,.153,.16),(-.767,-.049,-.129,.058,.068)],paint,s)
    badge(s,[(-.147,-.304),(-.077,-.331),(-.025,-.423),(-.088,-.652)],-.256,.108,smoke,.009)
    # Split gauntlet and recessed black cuff, articulated with the elbow.
    badge(s,[(.199,-.162),(.308,-.226),(.247,-.494),(.131,-.677),(.214,-.354)],-.18,.11,paint,.019)
    badge(s,[(.138,-.264),(.249,-.207),(.162,-.453),(.098,-.53)],-.225,.067,smoke,.009)
    badge(s,[(.116,-.592),(.17,-.527),(.13,-.677),(.081,-.724)],-.186,.074,steel,.008)
    group('Elbow'+n)
    joint((0,0,0),.089,.161)
    box((.013*s,-.117,0),(.157,.207,.261),smoke,.043)
    box((.087*s,-.113,.017),(.064,.167,.225),paint,.023)
    # Curved, separated phalanges and an opposing thumb.
    for j in range(4):
        z=(j-1.5)*.072
        a=(s*.043,-.207,z)
        for dy,x in [(.117-abs(j-1)*.013,.011),(.073,-.048),(.037,-.119)]:
            c=(s*x,a[1]-dy,z*1.126)
            rod(a,c,.035,groove,12)
            cyl(a,.034,.077,steel,.005,(pi/2,0,0),12)
            a=c
    rod((0,-.066,-.118),(-s*.12,-.157,-.156),.048,steel,12)
    rod((-s*.12,-.157,-.156),(-s*.15,-.247,-.124),.041,dark,12)
    group('Hand'+n)
helmet(paint,eye)
group('Head')
# Pelvis, narrow waist, paired abdominal rams and articulated breastplate.
shell([(-.189,0,0,.227,.217),(-.018,0,0,.43,.277),(.15,0,0,.388,.23),(.38,0,0,.286,.213),(.728,0,0,.481,.374),(1.05,0,0,.677,.369),(1.26,0,0,.471,.29)],smoke)
for s in (-1,1):
    badge(s,[(.044,.116),(.346,.244),(.52,.184),(.386,.044),(.092,-.047)],-.291,.208,paint,.026)
    for i in range(2):
        piston((s*(.115+.116*i),.133,-.19),(s*(.207+.211*i),.814,-.315),.052)
    badge(s,[(.086,.577),(.471,.924),(.86,1.017),(.661,.718),(.32,.51)],-.366,.335,paint,.042)
    # Interleaved rib plates have a dark gap at the waist. These stay
    # behind the headlamp assembly and above the hip joint.
    for j in range(3):
        y=.211+j*.109
        w=.269+.047*j
        badge(s,[(0,y),(.087,y-.005),(w,y+.093),(w+.035,y+.19),(.099,y+.079),(0,y+.079)],-.447-.018*j,.182,groove,.016)
        rod((s*.071,y+.043,-.457-.018*j),(s*w,y+.14,-.457-.018*j),.013,steel,10)
    badge(s,[(.09,.424),(.243,.528),(.73,.701),(.51,.438),(.316,.361)],-.485,.166,paint,.021)
    badge(s,[(.206,.066),(.45,.186),(.538,.029),(.337,-.136)],-.308,.127,smoke,.012)
    # Folded rocker panels bridge the air intake to the waist.
    plate([(s*x,y,z) for x,y,z in [(.036,.537,-.495),(.277,.631,-.51),(.766,.821,-.425),(.52,.558,-.424),(.221,.443,-.396)]],(0,0,.152),paint,.02)
    plate([(s*x,y,z) for x,y,z in [(.181,.422,-.352),(.436,.483,-.337),(.351,.343,-.296),(.206,.287,-.302)]],(0,0,.103),steel,.013)
    rod((s*.377,1.036,.036),(s*1.147,1.11,.017),.144,groove,24)
    piston((s*.192,.77,.036),(s*.96,1.185,.034),.064)
badge(1,[(-.164,.115),(.164,.115),(.134,-.134),(0,-.272),(-.134,-.134)],-.335,.253,paint,.034)
cyl((0,1.371,0),.153,.404,groove,.011,(0,0,0),24)
for s in (-1,1):
    piston((s*.261,1.15,-.155),(s*.119,1.525,-.078),.054)
    badge(s,[(.242,1.221),(.441,1.471),(.803,1.303),(.565,1.171)],-.099,.419,paint,.033)
# Spinal carrier for the folded rear deck, hinge brackets and hard lines.
for s in (-1,1):
    piston((s*.123,.082,.218),(s*.557,1.25,.355),.064)
    rod((s*.321,.296,.212),(s*.922,1.117,.34),.048,steel,20)
    plate([(s*x,y,z) for x,y,z in [(.105,.292,.45),(.402,.471,.401),(.686,1.343,.372),(.411,1.384,.468),(.199,1.112,.532)]],(0,0,-.158),paint,.029)
    for i in range(4):rod((s*.211,.753+i*.088,.526),(s*.436,.821+i*.088,.466),.021,groove)
    cyl((s*.576,1.173,.287),.15,.256,dark,.018,n=24)
group('Frame')
export('mecha')
