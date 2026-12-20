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
tire=material('Rubber','172039',0,.59)
groove=material('Tread','293047',0,.54)
dark=material('Carbon','101932',.3,.28)
steel=material('Alloy','a6c3d6',.7,.23)
gold=material('Hub','ffac28',.38,.23)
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
def wheel():
    cyl((0,0,0),.435,.34,tire,.052)
    for x in [-.063,.063]: ring((x,0,0),.432,.005,groove)
    ring((.162,0,0),.355,.012,groove)
    cyl((.17,0,0),.311,.018,dark)
    ring((.181,0,0),.309,.018,steel)
    cyl((.18,0,0),.225,.017,groove)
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
    group('Turbine')
if __name__=='__main__':
    wheel()
    export('wheel')
