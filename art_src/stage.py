"""Workshop service robots, launch shaft and ABS toy pieces."""
import sys,pathlib
sys.path.insert(0,str(pathlib.Path(__file__).parent))
from forge import *
ivory=material('Porcelain','c6dfef',.29,.33)
slate=material('Gunmetal','293a58',.32,.39)
orange=material('Safety','ff7720',.17,.29)
aqua=material('Rim','76eeff')
ice=material('Accent','00bdf0')
navy=material('Indigo','132244')
violet=material('Amethyst','7e63ed')
def new():
    for o in list(b.context.scene.objects):b.data.objects.remove(o,do_unlink=True)
def spoke(a,r,h,w,d,t,m,bevel=.014):
    box((r*sin(a),h,r*cos(a)),(w,d,t),m,bevel,(0,a,0))
def plate(y,r,d,m):
    cyl((0,y,0),r,d,m,.012,(0,0,0),96)
def arm():
    plate(.075,.68,.27,slate)
    plate(.213,.612,.043,aqua)
    plate(.32,.53,.16,orange)
    for y,z,a in [(.541,0,.12),(2.134,-.52,-.21),(2.827,.679,.1)]:
        cyl((0,y,z),.34,.638,slate,.046,n=20)
        for k in [-1,1]:
            cyl((k*.307,y,z),.281,.099,ivory,.018,n=16)
            cyl((k*.363,y,z),.158,.036,dark,.008,n=16)
            cyl((k*.393,y,z),.097,.034,ice,n=12)
    for x in [-.185,.185]:
        box((x,1.35,-.258),(.197,1.496,.446),orange,.086,(-.314,0,0))
        box((x,2.49,.079),(.19,.424,1.332),ivory,.062,(-.52,0,0))
    box((0,1.41,-.146),(.367,1.28,.21),steel,.067,(-.314,0,0))
    box((0,2.643,.889),(.371,.739,.316),slate,.064,(-.782,0,0))
    for x in [-.171,.171]:box((x,2.236,1.19),(.205,.362,.133),gold,.037,(-.55,0,x))
    cyl((0,2.181,1.289),.102,.254,aqua,.016,(pi*.75,0,0),16)
    group('Service')
arm()
export('service')
new()
plate(-.24,13,.32,slate)
for y,r,m in [(-.068,5.66,navy),(-.061,4.24,ice),(-.054,4.18,dark),(-.05,3.78,steel),(-.042,3.71,slate),(-.036,3.175,navy),(-.03,3.145,ice),(-.023,3.109,slate)]:
    plate(y-.031,r,.062,m)
for i in range(48):
    a=i*pi/24
    spoke(a,3.444,-.015,.265,.024,.171,ivory if i%4 else gold)
    spoke(a,5.039,-.041,.511,.067,1.416,slate,.021)
    if i%2:spoke(a,5.039,0,.103,.031,.836,violet)
for i in range(16):
    a=i*pi/8
    spoke(a,9.765,5.4,3.983,11.49,.84,navy)
    spoke(a,9.21,4.394,3.116,8.894,.537,slate,.104)
    for j in range(3):
        y=.85+j*2.75
        spoke(a,8.829,y+.402,2.763,2.488,.27,dark,.089)
        spoke(a,8.637,y+.493,2.44,1.523,.151,navy,.061)
        spoke(a,8.505,y+1.26,2.236,.066,.077,ice)
        for k in [-1,1]:
            spoke(a+k*.133,8.527,y+.544,.092,1.225,.078,violet)
        for k in range(3):
            spoke(a-.094+k*.027,8.515,y-.465,.146,.111,.085,orange if k<2 else aqua)
    spoke(a+.196,8.897,4.946,.744,10.444,.991,steel,.093)
    spoke(a+.196,8.25,4.496,.624,9.454,.446,slate,.081)
    spoke(a+.196,8.011,4.568,.143,6.828,.074,aqua)
    for h in [.58,3.41,6.24,9.07]:
        spoke(a+.196,8.066,h,.881,.692,.611,orange,.082)
        spoke(a+.196,7.726,h,.526,.175,.097,dark)
    spoke(a,8.383,8.614,3.342,.196,.674,ivory,.061)
    spoke(a,8.113,8.418,2.99,.096,.071,aqua)
group('Launch')
export('launch')
new()
toy=material('Plastic','ee4b52',.08,.278)
box((0,0,0),(1.345,1.035,1.01),toy,.095)
for x in [-.323,.323]:cyl((x,.542,0),.216,.124,toy,.017,(0,0,0),24)
for side in [-1,1]:
    for x in [-.306,.306]:
        cyl((x,0,side*.511),.211,.076,toy,.021,(pi/2,0,0),20)
group('Snap')
export('snap')
