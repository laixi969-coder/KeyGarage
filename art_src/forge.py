"""Build parts in game coordinates, metres. Blender runs in background with factory startup."""
import bpy as b, math, pathlib
from math import pi,sin,cos
from mathutils import Vector
b.ops.wm.read_factory_settings(use_empty=True)
out=pathlib.Path(__file__).resolve().parents[1]/'game/assets/comet'
def xyz(v): return Vector((v[0],-v[2],v[1]))
def color(h):
    return [((int(h[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)]+[1]
def material(name,h,metal=0,rough=.3):
    m=b.data.materials.new(name)
    m.diffuse_color=color(h)
    m.metallic=metal
    m.roughness=rough
    return m
tire=material('Rubber','14171b',0,.53)
groove=material('Tread','262b32',0,.52)
dark=material('Carbon','111521',.43,.25)
steel=material('Alloy','afbdc4',.72,.24)
gold=material('Hub','f5ac21',.38,.23)
brake=material('Caliper','ff4220')
def finish(m,r=0,rot=(0,0,0)):
    o=b.context.object
    o.data.materials.append(m)
    if r:
        o.data.use_auto_smooth=True; bevel=o.modifiers.new('Fillet','BEVEL')
        bevel.width=r
        bevel.segments=2
        bevel.harden_normals=True
        b.ops.object.modifier_apply(modifier=bevel.name)
        b.ops.object.modifier_add(type='WEIGHTED_NORMAL')
        b.ops.object.modifier_apply(modifier=o.modifiers[-1].name)
    o.rotation_euler=xyz(rot)
    return o
def box(pos,size,m,r=0,rot=(0,0,0)):
    b.ops.mesh.primitive_cube_add(size=1,location=xyz(pos))
    o=b.context.object
    o.dimensions=[abs(i) for i in xyz(size)]
    b.ops.object.transform_apply(location=False,rotation=False,scale=True)
    return finish(m,r,rot)
def cyl(pos,radius,depth,m,r=0,rot=(0,0,pi/2),n=48):
    b.ops.mesh.primitive_cylinder_add(vertices=n,radius=radius,depth=depth,location=xyz(pos))
    return finish(m,r,rot)
def ring(pos,major,minor,m,n=56):
    b.ops.mesh.primitive_torus_add(major_segments=40,minor_segments=6,major_radius=major,minor_radius=minor,location=xyz(pos))
    b.ops.object.shade_smooth()
    return finish(m,0,(0,0,pi/2))
def group(name,pivot=(0,0,0)):
    b.ops.object.select_all(action='DESELECT')
    items=[o for o in b.context.scene.objects if not o.get('grouped')]
    # Joining keeps only the active object's modifiers. Bake each curved
    # plate first so the thickness and rounded edge survive export.
    for o in items:
        o.select_set(True)
        if o.modifiers:
            b.context.view_layer.objects.active=o
            for mod in list(o.modifiers):
                b.ops.object.modifier_apply(modifier=mod.name)
    b.context.view_layer.objects.active=items[0]
    b.ops.object.join()
    b.ops.object.transform_apply(location=False,rotation=True,scale=True)
    b.context.scene.cursor.location=xyz(pivot)
    b.ops.object.origin_set(type='ORIGIN_CURSOR')
    o=b.context.object
    o.name=name
    o['grouped']=True
    return o
def socket(parent,name,position):
    """Named attachment in game coordinates, travelling with its parent part."""
    point=b.data.objects.new(name,None)
    point['grouped']=True
    b.context.collection.objects.link(point)
    point.parent=parent
    point.location=xyz(position)-parent.location
    return point

def export(name):
    b.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',export_apply=True)
    print(name,sum(len(f.vertices)-2 for o in b.context.scene.objects if o.type=='MESH' for f in o.data.polygons),'triangles')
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
    for face in o.data.polygons:face.use_smooth=len(face.vertices)==4
    o.rotation_euler=(c-a).to_track_quat('Z','Y').to_euler()
def plate(outline,depth,m,bevel=.012):
    """A chamfered panel cut to an outline, with its own finished edges."""
    n=len(outline)
    pts=list(outline)+[tuple(a+d for a,d in zip(p,depth)) for p in outline]
    f=[tuple(reversed(range(n))),tuple(range(n,2*n))]
    f.extend((i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n))
    o=mesh("Armour",pts,f,m)
    import bmesh
    bm=bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    if bevel:
        bmesh.ops.bevel(bm,geom=list(bm.edges),offset=bevel,segments=3,affect="EDGES",clamp_overlap=True)
    bm.to_mesh(o.data)
    bm.free()
    return o
def badge(s,shape,z,h,m,bevel=.012):
    return plate([(s*x,y,z) for x,y in shape],(0,0,h),m,bevel)
def sideplate(s,shape,x,w,m,bevel=.008):
    return plate([(s*x,y,z) for z,y in shape],(s*w,0,0),m,bevel)
def hub(x,y,z,r,d,m,n=20):
    cyl((x,y,z),r,d,m,0,(pi/2,0,0),n)

def wheel():
    cyl((0,0,0),.435,.331,tire,.048,n=72)
    for x in [-.063,.063]: ring((x,0,0),.432,.005,groove)
    ring((.162,0,0),.355,.012,groove)
    cyl((.17,0,0),.311,.018,dark)
    ring((.17,0,0),.386,.004,groove)
    ring((.177,0,0),.332,.006,groove)
    ring((.181,0,0),.309,.016,steel)
    ring((.19,0,0),.334,.009,material('Pinstripe','ffc21a',.27,.18))
    rotor=material('Rotor','7f8894',.55,.42)
    cyl((.18,0,0),.268,.017,rotor,n=64)
    for i in range(30):
        a=i*pi/15
        r=.219+.018*(i%2)
        cyl((.19,r*cos(a),r*sin(a)),.0095,.006,dark,n=8)
    cyl((.191,0,0),.122,.019,groove,n=24)
    ring((.188,0,0),.204,.005,steel)
    box((.192,.01,-.2),(.026,.22,.081),brake,.012)
    for i in range(36):
        a=i*pi/18
        for k in [-1,1]:
            box((k*.072,.433*cos(a),.433*sin(a)),(.123,.005,.014),groove,0,(a,k*.34,0))
    ring((.207,0,0),.293,.006,steel)
    for i in range(5):
        a=i*2*pi/5
        for k in [-1,1]:
            def spoke(r,offset):
                t=a+offset*k+.12*r
                return (r*sin(t), r*cos(t))
            blade=[spoke(r,v) for r,v in [(.068,-.07),(.181,.055),(.313,.19),(.308,.288),(.164,.156),(.075,.339)]]
            sideplate(1,blade,.195,.033,steel,.004)
            rod((.231,.158*cos(a+k*.092),.158*sin(a+k*.092)),(.231,.312*cos(a+k*.249),.312*sin(a+k*.249)),.006,rotor,8)
            rod((.23,.095*cos(a),.095*sin(a)),(.23,.296*cos(a+k*.22),.296*sin(a+k*.22)),.004,rotor,6)
    cyl((.21,0,0),.095,.047,dark,.008,n=20)
    cyl((.237,0,0),.056,.019,gold,.005,n=6)
    for i in range(5):
        a=i*pi*.4
        cyl((.235,.073*cos(a),.073*sin(a)),.012,.014,rotor,n=6)
    group('Turbine')
if __name__=='__main__':
    wheel()
    export('wheel')


def helmet(paint,eyes,bike=False,racing=None):
    """Swept shell, wraparound visor and articulated jaw in neck coordinates."""
    jaw=material('Titanium','b2c3cf',.64,.31)
    smoke=material('FaceShield','07101a',.48,.155)
    core=material('Gunmetal','313846',.79,.266)
    # Height, half-width, front, rear. Smooth transverse sections follow
    # the face from the chin over the crown into the occipital housing.
    def volume(profile,m):
        pts=[];faces=[];n=48
        for y,w,front,back in profile:
            for j in range(n):
                t=j*2*pi/n
                pts.append((w*math.copysign(abs(sin(t))**.83,sin(t)),y,(back+front)/2-(back-front)*.5*math.copysign(abs(cos(t))**.77,cos(t))))
        for k in range(len(profile)-1):
            for j in range(n):
                a=k*n+j;c=k*n+(j+1)%n
                faces.append((a,a+n,c+n,c))
        faces+=[list(range(n)),list(reversed(range(len(pts)-n,len(pts))))]
        o=mesh("Cast",pts,faces,m,True)
        for f in list(o.data.polygons)[-2:]:f.use_smooth=False
    volume([(.04,.178,-.342,.175),(.124,.293,-.416,.246),(.288,.377,-.441,.363),(.49,.407,-.454,.425),(.663,.397,-.372,.437),(.84,.321,-.274,.339),(.923,.197,-.146,.235),(.949,.051,-.044,.134)],core)
    volume([(.302,.347,-.467,.157),(.366,.413,-.513,.192),(.489,.429,-.534,.214),(.625,.418,-.505,.182),(.69,.357,-.42,.132)],smoke)
    volume([(.524,.412,-.483,.445),(.656,.439,-.484,.442),(.803,.374,-.393,.383),(.932,.267,-.222,.285),(.977,.161,-.109,.188),(.986,.046,-.068,.089)],paint)
    # The cheek plates turn into the ear hinge. Each vertex carries real
    # depth; no decal or billboard is used at the front or in profile.
    def facet(s,rows,m,thickness=.028):
        verts=[];faces=[]
        for row in rows:verts.extend([(s*x,y,z) for x,y,z in row])
        for i in range(len(rows)-1):
            q=i*2
            f=(q,q+1,q+3,q+2)
            faces.append(f if s>0 else f[::-1])
        o=mesh("Shield",verts,faces,m,True)
        shell=o.modifiers.new("Wall","SOLIDIFY")
        shell.offset=0
        shell.thickness=thickness
        lip=o.modifiers.new("Bullnose","BEVEL")
        lip.width=min(thickness*.41,.009)
        lip.segments=3
    optic=material("Optic","baffff",.09,.155)
    for s in (-1,1):
        # Hinges with inset fasteners, tucked behind the visor edge.
        for x,r,l,m in [(.383,.204,.126,core),(.45,.171,.043,paint),(.477,.112,.021,smoke),(.487,.079,.017,steel),(.5,.04,.021,dark)]:
            cyl((s*x,.422,.017),r,l,m,.007,n=32)
        # Continuous V brow and the lacquered crown.
        facet(s,[[(0,.556,-.571),(0,.691,-.535)],[(.133,.578,-.566),(.129,.789,-.481)],[(.291,.636,-.504),(.289,.852,-.357)],[(.432,.709,-.333),(.391,.785,-.276)],[(.48,.782,-.171),(.463,.808,-.157)]],paint,.048)
        facet(s,[[(.004,.554,-.577),(.009,.606,-.578)],[(.063,.573,-.565),(.099,.741,-.529)],[(.138,.773,-.493),(.196,.868,-.39)],[(.157,.928,-.292),(.216,.929,-.269)],[(.151,.981,-.103),(.174,.98,-.096)]],racing if bike else smoke,.023)
        # Rounded, inclined luminous lenses embedded into a single black band.
        lens=[(.099,.459,.471,-.544),(.12,.418,.50,-.549),(.173,.39,.521,-.545),(.216,.389,.534,-.535),(.26,.417,.54,-.514),(.283,.458,.529,-.499),(.299,.509,.516,-.485)]
        if bike:lens=[(.072,.426,.445,-.55),(.165,.405,.487,-.543),(.238,.433,.523,-.525),(.32,.508,.55,-.497),(.362,.561,.564,-.446)]
        # Lens, retaining ring and inner light guide share a curved surface.
        for k,m,depth,t in [(1.37,core,.003,.027),(1.18,smoke,.018,.018),(1.,eyes,.034,.017),(.62,optic,.048,.012)]:
            rows=[]
            for x,y0,y1,z in lens:
                dx=(x-.19)*(k-1)
                px=x+dx
                pz=z+dx*.42-depth
                rows.append([(px,.47+(y-.47)*k,pz) for y in (y0,y1)])
            facet(s,rows,m,t)
        # Dark gasket at the forehead, bright cheek rail under the lens.
        facet(s,[[(.008,.544,-.591),(.009,.559,-.59)],[(.145,.559,-.579),(.147,.58,-.575)],[(.288,.601,-.505),(.294,.641,-.509)],[(.429,.657,-.349),(.432,.694,-.336)]],core,.019)
        facet(s,[[(.042,.32,-.592),(.049,.354,-.588)],[(.14,.305,-.564),(.159,.342,-.566)],[(.25,.331,-.531),(.256,.359,-.538)],[(.352,.387,-.427),(.383,.468,-.402)],[(.431,.46,-.278),(.442,.5,-.269)]],paint if bike else steel,.027)
        # Silver jaw with a central ridge, deep side recesses and a narrow chin.
        facet(s,[[(0,.071,-.494),(0,.326,-.589)],[(.093,.069,-.453),(.129,.318,-.561)],[(.19,.128,-.402),(.244,.331,-.521)],[(.255,.237,-.346),(.308,.351,-.451)]],jaw,.041)
        facet(s,[[(.117,.062,-.432),(.154,.151,-.469)],[(.236,.123,-.371),(.264,.298,-.498)],[(.388,.235,-.205),(.383,.4,-.379)],[(.434,.396,-.071),(.434,.502,-.211)]],core,.034)
        facet(s,[[(.176,.074,-.381),(.221,.142,-.43)],[(.302,.133,-.326),(.322,.324,-.44)],[(.449,.274,-.192),(.435,.492,-.257)],[(.485,.441,-.094),(.504,.538,-.164)]],paint,.036)
        facet(s,[[(.289,.261,-.454),(.314,.312,-.462)],[(.431,.384,-.269),(.445,.463,-.267)],[(.487,.423,-.108),(.473,.486,-.125)],[(.479,.47,-.052),(.477,.479,-.054)]],core,.014)
        facet(s,[[(.311,.18,-.323),(.311,.246,-.437)],[(.445,.263,-.223),(.443,.366,-.271)],[(.475,.34,-.148),(.477,.381,-.152)]],paint,.021)
        # Split breather with inset diagonal grilles. Keep the narrow chin
        # behind the seam so it can still tuck between the collar plates.
        facet(s,[[(.009,.101,-.514),(.006,.302,-.617)],[(.065,.099,-.502),(.084,.302,-.599)],[(.139,.151,-.485),(.173,.283,-.565)]],jaw,.022)
        facet(s,[[(.082,.085,-.486),(.113,.144,-.522)],[(.142,.1,-.468),(.204,.253,-.553)],[(.214,.166,-.458),(.261,.288,-.517)],[(.251,.22,-.432),(.291,.311,-.485)]],smoke,.017)
        for i in range(3):
            y=.118+.036*i
            x=.10+.038*i
            rod((s*x,y,-.495+i*.009),(s*(x+.104),y+.102,-.551+i*.017),.0085,steel,10)
        # The bike fins point back, not sideways across the silhouette.
        tip=.645 if bike else .483
        facet(s,[[(.286,.596,-.516),(.332,.695,-.493)],[(.427,.566,-.338),(.429,.736,-.33)],[(.489,.548,-.118),(.456,.74,-.126)],[(tip-.035,.702,.228),(tip-.039,.806,.23)],[(tip,.901 if bike else .799,.542),(tip,.909 if bike else .81,.552)]],paint,.047)
        if bike:
            facet(s,[[(.394,.511,-.377),(.381,.54,-.38)],[(.472,.516,-.228),(.481,.557,-.237)],[(.582,.622,.277),(.58,.659,.279)],[(.607,.689,.429),(.602,.697,.443)]],racing,.019)
        for j in range(2):
            rod((s*(.364+j*.031),.261+j*.063,.152),(s*(.261+j*.032),.203+j*.061,.342),.022,steel,12)
    badge(1,[(-.139,.114),(0,.071),(.139,.114),(.102,.037),(0,.009),(-.102,.037)],-.493,.164,core,.012)
    badge(1,[(-.064,.083),(0,.061),(.064,.083),(.046,.037),(0,.023),(-.046,.037)],-.506,.031,paint,.005)
    # Meet at a folded centreline running from the crown to the visor.
    for s in (-1,1):
        facet(s,[[(0,.559,-.597),(.008,.571,-.595)],[(0,.726,-.559),(.067,.755,-.552)],[(0,.856,-.473),(.083,.865,-.457)],[(0,.975,-.237),(.093,.972,-.216)],[(0,1.006,.021),(.082,.997,.025)],[(0,.942,.268),(.091,.94,.257)],[(0,.719,.452),(.072,.716,.45)]],paint if bike else smoke,.026)
