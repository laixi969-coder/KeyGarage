"""Gold and porcelain spoon with an inset enamel handle. Pivot in the bowl."""
import sys,pathlib
sys.path.insert(0,str(pathlib.Path(__file__).parent))
from forge import *

rose=material('Enamel','ea90aa',.21,.23)
gilt=material('Gilt','edb876',.63,.18)
cream=material('Porcelain','fff5e9',.18,.21)
def oval(x,y,z,w,h,d,m):
    b.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=12,location=xyz((x,y,z)))
    o=b.context.object
    o.scale=Vector((w,d,h))
    b.ops.object.shade_smooth()
    finish(m)

oval(0,0,0,.175,.055,.16,gilt)
oval(0,.032,.011,.156,.036,.148,cream)
rod((.09,0,0),(.873,-.203,-.024),.031,gilt,18)
oval(.889,-.203,0,.106,.065,.052,gilt)
oval(.889,-.201,.041,.084,.045,.036,rose)
oval(.899,-.18,.079,.019,.017,.013,cream)
for j in range(4):
    oval(.519+.065*j,-.111-.017*j,.026,.019,.019,.018,cream)
group('Spoon')
export('palace')
