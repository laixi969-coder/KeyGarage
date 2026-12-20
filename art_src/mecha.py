"""Folding chassis in standing pose. Motion is driven by the runtime rig."""
import sys,pathlib
sys.path.insert(0,str(pathlib.Path(__file__).parent))
from forge import *
paint=material('Paint','ff5b14',.28,.22)
white=material('Pearl','e0f6ff',.16,.215)
eye=material('Eyes','4ffcff')
for side in [-1,1]:
    n='L' if side<0 else 'R'
    def piece(x,y,z,w,h,l,m,r=.04):
        return box((side*x,y,z),(w,h,l),m,r)
    piece(.54,.197,-.167,.773,.389,1.16,dark,.116)
    piece(.54,.293,-.297,.765,.308,.931,paint,.105)
    piece(.54,.356,-.749,.426,.071,.036,eye,.015)
    piece(.54,.18,-.75,.62,.088,.071,steel,.021)
    group('Foot'+n,(side*.54,.313,0))
    piece(.54,.812,0,.622,1.078,.666,steel,.095)
    piece(.54,.888,-.283,.651,.787,.254,paint,.092)
    for j in range(3):piece(.54,.702+j*.13,-.409,.424,.062,.038,dark,.018)
    cyl((side*.54,1.401,0),.293,.697,dark,.024,n=24)
    piece(.54,1.407,-.22,.531,.457,.34,white,.072)
    for x in [.27,.81]:
        piece(x,.812,-.274,.053,.8,.058,white,.014)
    piece(.54,1.412,-.398,.349,.144,.047,dark,.021)
    piece(.54,1.412,-.425,.22,.052,.02,eye,.008)
    group('Shin'+n,(side*.54,1.401,0))
    piece(.54,1.816,0,.481,.72,.51,groove,.082)
    piece(.54,1.969,-.22,.398,.397,.163,steel)
    for x in [.372,.712]:cyl((side*x,1.82,.199),.073,.68,steel,.014,(0,0,0),16)
    group('Leg'+n,(side*.54,2.1,0))
    piece(1.41,3.051,0,.538,1.077,.596,steel,.099)
    cyl((side*1.43,3.36,0),.472,.716,paint,.054,n=28)
    cyl((side*1.454,2.647,0),.356,.674,dark,.027,n=24)
    piece(1.462,3.379,-.433,.437,.352,.167,dark,.075)
    for i in range(3):piece(1.317+i*.132,3.38,-.523,.064,.196,.047,white,.012)
    group('Arm'+n,(side*1.41,3.36,0))
    piece(1.482,2.23,-.106,.744,.86,.726,paint,.126)
    piece(1.482,2.258,-.469,.52,.49,.081,white,.032)
    piece(1.482,1.807,-.068,.485,.315,.44,steel)
    cyl((side*1.48,2.26,-.534),.167,.076,dark,.015,(pi/2,0,0),12)
    cyl((side*1.48,2.26,-.58),.097,.031,eye,.012,(pi/2,0,0),12)
    group('Elbow'+n,(side*1.454,2.647,0))
    piece(1.482,1.584,-.133,.611,.462,.591,dark,.101)
    for i in range(3):piece(1.304+i*.182,1.566,-.416,.138,.287,.14,groove)
    piece(1.168,1.637,-.229,.18,.268,.26,steel)
    group('Hand'+n,(side*1.482,1.807,-.068))
# Build paired headset pieces together AFTER both hands and feet have been grouped.
for side in [-1,1]:
    piece(.607,4.135,.054,.28,.518,.453,steel,.075)
    piece(.683,4.576,.09,.107,.59,.183,paint)
    for x,r,m in [(.72,.253,dark),(.76,.198,steel),(.801,.124,eye)]:
        cyl((side*x,4.174,.023),r,.081,m,.015,n=18)
    piece(.422,4.55,-.413,.314,.068,.139,white,.023)
box((0,4.209,0),(1.212,1.01,1.081),paint,.261)
box((0,4.163,-.392),(1.203,.756,.439),dark,.173)
for s in [-1,1]:
    box((s*.263,4.191,-.621),(.153,.327,.073),eye,.05)
box((0,4.638,-.148),(.19,.186,.873),white,.072)
for s in [-1,1]:
    box((s*.074,3.926,-.612),(.162,.044,.045),eye,.015,(0,0,s*.33))
    for i in range(3):box((s*(.486-.05*i),3.992,-.59),(.02,.079,.044),steel,.009,(0,0,-s*.24))
group('Head',(0,3.776,0))
box((0,2.187,0),(1.411,.511,.955),dark,.167)
box((0,2.698,0),(1.179,1.076,.887),groove,.104)
for j in range(3):box((0,2.389+j*.235,-.428),(.861,.126,.1),steel,.041)
box((0,2.085,-.451),(.646,.344,.177),gold,.071)
box((0,3.378,0),(2.4,.771,.973),steel,.159)
for s in [-1,1]:
    for i in range(3):
        box((s*.491,2.48+.18*i,-.426),(.344,.139,.126),paint,.026,(0,0,s*.35))
    box((s*.252,2.091,-.552),(.081,.181,.038),dark,.013,(0,0,s*.234))
group('Frame',(0,2.23,0))
for node in b.context.scene.objects:
    if node.name.startswith(('Arm','Foot','Elbow','Hand','Leg','Shin')):
        assert max(v.co.length for v in node.data.vertices)<1.72, node.name + ' contains unparented parts'
export('mecha')
