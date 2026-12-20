"""Comet K7. Lofted panels with separate hardpoints for the folding mechanism."""
import sys,pathlib
sys.path.insert(0,str(pathlib.Path(__file__).parent))
from forge import *
paint=material('Paint','ff5b14',.26,.22)
glass=material('Glass','102842',.48,.12)
white=material('Pearl','fff3d1',.19,.26)
ice=material('Glint','c0fcff')
red=material('Ruby','ff263e')
cyan=material('Pulse','25eaff')
def mesh(name,pts,faces,m,smooth=False):
    data=b.data.meshes.new(name)
    data.from_pydata([xyz(v) for v in pts],[],faces)
    data.materials.append(m)
    obj=b.data.objects.new(name,data)
    b.context.collection.objects.link(obj)
    for f in data.polygons:f.use_smooth=smooth
    return obj
def loft(rows,m,power=.56):
    pts=[]
    n=40
    def signed(t):return math.copysign(abs(t)**power,t)
    for z,w,top,bot in rows:
        for i in range(n):
            t=i*2*pi/n
            pts.append((signed(cos(t))*w,(bot+top+(top-bot)*signed(sin(t)))/2,z))
    faces=[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(len(rows)-1) for j in range(n)]
    faces.extend([list(range(n))[::-1],list(range(len(pts)-n,len(pts)))])
    o=mesh('Panel',pts,faces,m,True)
    for f in list(o.data.polygons)[-2:]: f.use_smooth=False
    return o
def rod(a,c,r,m,n=10):
    a,c=xyz(a),xyz(c)
    b.ops.mesh.primitive_cylinder_add(vertices=n,radius=r,depth=(c-a).length,location=(a+c)/2)
    o=finish(m)
    o.rotation_euler=(c-a).to_track_quat('Z','Y').to_euler()
def hoop(points,r,m):
    curve=b.data.curves.new("Seam","CURVE")
    curve.dimensions='3D'
    curve.bevel_depth=r
    curve.bevel_resolution=2
    curve.use_fill_caps=True
    sp=curve.splines.new('POLY')
    sp.points.add(len(points)-1)
    for p,v in zip(sp.points,points):p.co=(*xyz(v),1)
    o=b.data.objects.new('Pipe',curve)
    b.context.collection.objects.link(o)
    curve.materials.append(m)
    b.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    b.context.view_layer.objects.active=o
    b.ops.object.convert(target='MESH')
    b.ops.object.shade_smooth()
# Body-coloured flying buttresses and razor cut lamps. All strips follow the panel.
def patch(points,m):
    o=mesh('Blade',points,[tuple(range(len(points)))],m)
    mod=o.modifiers.new('Shell','SOLIDIFY')
    mod.thickness=.009
    mod.offset=0
    return o
def ribbon(points,offset,m):
    for v,w in zip(points,points[1:]):
        patch([v,w,tuple(a+b for a,b in zip(w,offset)),tuple(a+b for a,b in zip(v,offset))],m)
def hood():
    return [(-2.41,.39,.417,.226),(-2.36,.72,.497,.209),(-2.25,.957,.571,.20),(-2.06,1.032,.664,.19),(-1.87,1.064,.725,.19),(-1.53,1.029,.792,.178),(-1.06,.956,.859,.18),(-.79,.93,.86,.21)]
loft(hood(),paint,.42)
loft([(-2.465,.489,.203,.16),(-2.42,.913,.236,.13),(-2.30,1.066,.255,.132),(-2.11,1.107,.253,.135),(-1.78,1,.227,.156)],dark,.37)
loft([(-2.43,.383,.379,.204),(-2.36,.508,.419,.198),(-2.22,.61,.451,.188)],dark,.39)
for j in range(3):
    hoop([(-.427,.232+j*.049,-2.392),(0,.232+j*.049,-2.442),(.427,.232+j*.049,-2.392)],.008,groove)
for s in [-1,1]:
    def side(points):return [(s*x,y,z) for x,y,z in points]
    scoop=[(.49,.201,-2.422),(.577,.436,-2.397),(.947,.478,-2.299),(1.05,.215,-2.264)]
    patch(side(scoop),dark)
    for j in range(3):
        hoop(side([(.592+j*.023,.264+.054*j,-2.411),(.94,.282+.055*j,-2.294)]),.011,groove)
    hoop(side([(.412,.181,-2.459),(.893,.189,-2.445),(1.062,.226,-2.317),(1.085,.247,-2.13)]),.012,paint)
    # long swept headlights with twin stepped daytime rails
    lens=[(.431,.535,-2.34),(.918,.533,-2.251),(1.019,.623,-2.072),(.987,.751,-1.845),(.731,.683,-2.069)]
    patch(side(lens),dark)
    hoop(side(lens+[lens[0]]),.016,dark)
    hoop(side([(.513,.552,-2.34),(.873,.561,-2.279),(.961,.631,-2.107),(.977,.717,-1.955)]),.018,ice)
    hoop(side([(.666,.608,-2.225),(.842,.619,-2.192),(.922,.678,-2.069)]),.012,ice)
    for j in range(3):
        z=-1.66+j*.122
        y=.782+j*.018
        hoop(side([(.306,y,z),(.547,y-.011,z+.09)]),.021,dark)
    ribbon([(s*.052,h+.006,z) for z,w,h,l in hood()[1:]],(s*.079,0,0),white)
    ribbon([(s*.152,h+.005,z) for z,w,h,l in hood()[2:]],(s*.019,0,0),dark)
patch([(-.091,.467,-2.382),(.091,.467,-2.382),(0,.385,-2.432)],gold)
for z in [-1.36,1.36]:
    for s in [-1,1]:
        for radius,r,m,x in [(.469,.023,dark,1.091),(.506,.043,paint,1.066)]:
            hoop([(s*x,.435+radius*sin(i*pi/18),z+radius*cos(i*pi/18)) for i in range(-2,21)],r,m)
        # sculpted shoulder over each wheel
        o=loft([(z+v,.296*u,.646+.335*u,.433+.167*u) for v,u in [(-.616,.009),(-.482,.50),(-.26,.891),(0,1),(.29,.875),(.49,.57),(.647,.04)]],paint)
        o.location.x=s*.836
    if z<0:group('Nose',(0,.6,-.8))
# rear
loft([(.76,.947,.92,.23),(1.16,1.005,1.02,.205),(1.57,1.06,1.01,.2),(1.95,1.067,.96,.19),(2.158,.998,.906,.24),(2.19,.94,.814,.33)],paint)
box((0,.67,2.166),(1.946,.283,.115),dark,.057)
for s in [-1,1]:
    hoop([(s*.062,.788,2.235),(s*.901,.79,2.235),(s*.986,.735,2.188),(s*.79,.68,2.24),(s*.46,.682,2.24)],.021,red)
    for j in range(4):
        box((s*(.26+.181*j),.924,1.817),(.069,.189,.59),dark,.029,(.187,0,0))
box((0,.579,2.243),(.632,.198,.035),groove,.017)
for s in [-1,1]:
    box((s*.081,.59,2.267),(.175,.039,.014),cyan,.006,(0,0,s*.43))
box((0,.33,2.12),(1.88,.215,.206),dark,.065)
for i in range(-3,4):box((i*.161,.232,2.186),(.029,.233,.241),groove,.012)
for s in [-1,1]:
    for i in range(3):box((s*(.57+i*.127),.611,2.23),(.033,.079,.025),red,.012,(0,0,.32*s))
    for i in [0,1]:
        cyl((s*(.688+.19*i),.357,2.22),.092,.155,steel,.009,(pi/2,0,0),20)
        cyl((s*(.688+.19*i),.357,2.305),.07,.015,dark,0,(pi/2,0,0),20)
group('Tail',(0,.6,.8))
for s in [-1,1]:
    box((s*.682,1.078,1.865),(.054,.409,.139),dark,.027,(.254,0,0))
    box((s*1.032,1.256,1.924),(.06,.233,.586),paint,.02,(.084,0,0))
box((0,1.246,1.923),(2.088,.087,.389),dark,.041,(-.108,0,0))
box((0,1.301,2.093),(2.045,.032,.063),paint,.014)
group('Spoiler',(0,.93,1.86))
# monocoque, canopy, roof hoop and vents
loft([(-.84,.92,.86,.221),(-.52,.945,.908,.193),(.39,.945,.938,.184),(.828,1,.953,.232)],paint)
loft([(-1.214,.736,.856,.737),(-1.124,.797,.904,.739),(-.532,.769,1.223,.755),(-.212,.732,1.345,.79),(.343,.73,1.353,.804),(.692,.794,1.301,.805),(1.465,.857,.963,.871)],glass,.585)
roof=[(-.313,.467,1.325,1.297),(-.156,.578,1.376,1.301),(.343,.59,1.384,1.304),(.683,.616,1.327,1.247),(1.176,.611,1.092,1.039)]
loft(roof,paint,.46)
for s in [-1,1]:
    hoop([(s*.79,.871,-1.122),(s*.619,1.229,-.39),(s*.56,1.309,-.206),(s*.593,1.332,.31),(s*.646,1.272,.65),(s*.851,.969,1.451)],.035,paint)
    ribbon([(s*.052,h+.006,z) for z,w,h,l in roof],(s*.079,0,0),white)
    ribbon([(s*.152,h+.005,z) for z,w,h,l in roof],(s*.019,0,0),dark)
    hoop([(s*.763,.868,-1.087),(s*.812,.887,.43),(s*.781,1.133,.735)],.022,dark)
    hoop([(s*.831,.873,.431),(s*.779,1.067,.472),(s*.712,1.212,.495),(s*.609,1.324,.543)],.038,dark)
for i in range(4):box((0,1.287-.066*i,.859+.146*i),(1.145,.032,.121),dark,.014,(.421,0,0))
group('Cabin')
for s,n in [(-1,'L'),(1,'R')]:
    box((s*.918,.607,-.05),(.15,.534,1.557),paint,.074)
    box((s*1.003,.286,-.008),(.159,.159,1.793),dark,.049)
    box((s*1.086,.241,0),(.025,.043,1.62),gold,.011)
    patch([(s*1.006,.327,-.268),(s*1.055,.733,.471),(s*1.062,.798,.82),(s*1.064,.327,.808)],dark)
    hoop([(s*1.065,.334,-.385),(s*1.091,.372,.519),(s*1.095,.787,.878)],.031,paint)
    for j in range(3):box((s*1.074,.47+j*.09,.558-j*.029),(.021,.031,.288),groove,.009,(-.12,0,0))
    box((s*1.008,.78,.22),(.025,.044,.201),steel,.012)
    rod((s*.81,.852,-.586),(s*1.113,.98,-.57),.028,dark)
    box((s*1.17,1,-.56),(.283,.127,.156),paint,.057)
    box((s*1.17,1,-.482),(.212,.083,.012),steel,.005)
    cyl((s*1.002,.562,-.29),.201,.019,white,.006)
    box((s*1.019,.584,-.288),(.018,.194,.043),dark,.007,(-s*.29,0,0))
    box((s*1.019,.668,-.288+s*.03),(.018,.043,.138),dark,.007)
    group('Door'+n,(s*.918,.875,-.724))
export('comet')
