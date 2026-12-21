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
    for o in items: o.select_set(True)
    b.context.view_layer.objects.active=items[0]
    b.ops.object.join()
    b.ops.object.transform_apply(location=False,rotation=True,scale=True)
    b.context.scene.cursor.location=xyz(pivot)
    b.ops.object.origin_set(type='ORIGIN_CURSOR')
    o=b.context.object
    o.name=name
    o['grouped']=True
    return o
def export(name):
    b.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',export_apply=True)
    print(name,sum(len(f.vertices)-2 for o in b.context.scene.objects for f in o.data.polygons),'triangles')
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
    cyl((0,0,0),.435,.34,tire,.052)
    for x in [-.063,.063]: ring((x,0,0),.432,.005,groove)
    ring((.162,0,0),.355,.012,groove)
    cyl((.17,0,0),.311,.018,dark)
    ring((.181,0,0),.309,.018,steel)
    rotor=material('Rotor','7f8894',.55,.42)
    cyl((.18,0,0),.263,.017,rotor)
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
    ring((.207,0,0),.293,.006,gold)
    for i in range(5):
        a=i*2*pi/5
        for k in [-1,1]:
            t=a+k*.146
            box((.202,.177*cos(t),.177*sin(t)),(.042,.256,.042),steel,.004,(t+k*.23,0,0))
    cyl((.21,0,0),.095,.047,dark,.008,n=20)
    cyl((.237,0,0),.056,.019,gold,.005,n=6)
    for i in range(5):
        a=i*pi*.4
        cyl((.235,.073*cos(a),.073*sin(a)),.012,.014,rotor,n=6)
    group('Turbine')
if __name__=='__main__':
    wheel()
    export('wheel')

def helmet(paint,eyes):
    """Helmet in neck space. The lower cheek vanes frame the twin optics."""
    casing=material('Graphite','292e3a',.68,.27)
    porcelain=material('Ceramic','ccdeee',.64,.22)
    box((0,.465,.019),(.907,.858,.857),paint,.257)
    box((0,.438,-.313),(.922,.513,.411),casing,.158)
    badge(1,[(-.37,.411),(.37,.411),(.24,.161),(.119,.062),(-.119,.062),(-.24,.161)],-.545,.232,porcelain,.044)
    badge(1,[(-.467,.611),(-.187,.573),(0,.543),(.187,.573),(.467,.611),(.412,.364),(0,.319),(-.412,.364)],-.555,.118,dark,.032)
    for s in (-1,1):
        for x,r,m in [(.462,.213,casing),(.524,.17,paint),(.568,.091,dark)]:
            cyl((s*x,.436,.01),r,.083,m,.013,n=24)
        hub(.192*s,.453,-.568,.117,.033,casing)
        hub(.192*s,.453,-.585,.087,.023,eyes)
        hub(.172*s,.478,-.598,.023,.012,porcelain)
        badge(s,[(0,.53),(.103,.962),(.299,.898),(.512,.69),(.495,.562),(.124,.521)],-.566,.386,paint,.044)
        badge(s,[(.218,.142),(.394,.385),(.512,.466),(.485,.258),(.284,.101)],-.564,.187,paint,.018)
        badge(s,[(.189,.862),(.334,.829),(.454,.717),(.389,.691)],-.589,.048,casing,.009)
        badge(s,[(.465,.495),(.722,.612),(.674,.462),(.459,.313)],-.035,.23,paint,.016)
    badge(1,[(-.109,.96),(.109,.96),(.084,.59),(0,.513),(-.084,.59)],-.592,.244,dark,.016)
    badge(1,[(-.16,.26),(0,.218),(.16,.26),(.083,.193),(0,.177),(-.083,.193)],-.559,.035,casing,.005)
