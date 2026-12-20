"""Radial K7 workshop with an open hangar bay facing the sea."""
import sys,pathlib
sys.path.insert(0,str(pathlib.Path(__file__).parent))
from forge import *
floor=material('Resin','344e6e',.21,.31)
base=material('Plinth','253651',.32,.36)
light=material('Rim','d5faff')
ice=material('Accent','28dfee')
safety=material('Safety','ffaa19')
enamel=material('Ivory','bdcfe1',.16,.37)
tile=material('Plate','658099',.34,.36)
def disc(y,r,d,m):
    cyl((0,y,0),r,d,m,.012,(0,0,0),96)
def radial(a,r,h,w,d,t,m,bevel=.01):
    box((r*sin(a),h,r*cos(a)),(w,d,t),m,bevel,(0,a,0))
disc(-.469,13,.49,floor)
for y,r,m in [(-.212,4.59,base),(-.201,4.42,tile),(-.194,4.384,base),(-.174,3.91,ice),(-.153,3.848,dark),(-.092,3.65,steel),(-.069,3.61,dark),(-.036,3.451,ice),(-.025,3.424,base),(-.018,3.088,tile),(-.01,3.053,floor)]:
    disc(y-.021,r,.042,m)
for i in range(48):
    a=2*pi*i/48
    radial(a,3.247,-.023,.038,.016,.205,tile if i%4 else light,.005)
    radial(a,4.15,-.18,.24,.032,.35,safety if i%4<2 else groove)
    radial(a,6.66,-.226,.029,.016,4.15,base,.003)
    radial(a,5.72,-.221,.552,.016,.058,steel,.003)
group('Dock')
# rear gantry and segmented shutters
for i in range(12):
    a=pi*i/6
    radial(a,8.9,3.22,4.85,.627,.81,base,.075)
    radial(a,8.45,3.13,3.58,.071,.071,light)
    radial(a,8.34,3.51,4.645,.228,.19,tile)
    radial(a,8.89,.085,4.83,.625,.67,base,.076)
    radial(a,8.52,.345,4.7,.047,.093,ice)
    b1=a+pi/12
    radial(b1,8.936,1.904,.634,4.51,.883,tile,.097)
    radial(b1,8.39,1.74,.472,4.009,.249,base,.046)
    radial(b1,8.246,1.94,.091,1.838,.054,light)
    radial(b1,8.242,.33,.526,1.041,.331,safety,.064)
    for j in range(3):
        radial(b1,8.065,.225+.16*j,.446,.079,.036,dark)
    if i in [10,11]:continue
    radial(a,8.914,1.62,4.756,2.91,.449,base)
    for j in range(6):
        radial(a,8.598,.642+j*.38,4.056,.358,.19,floor,.033)
    for s in [-1,1]:
        for j in range(2):
            radial(a+s*.191,8.318,1.15+j*.81,.19,.755,.281,steel,.035)
    radial(a,8.43,1.855,2.88,1.233,.179,dark,.044)
    radial(a,8.322,2.345,2.396,.066,.042,ice)
    for j in range(3):
        radial(a-.115+.026*j,8.291,1.65,.104,.562,.08,ice if j<2 else safety)
    radial(a,8.018,.389,3.673,1.146,.873,tile,.067)
    radial(a,7.542,.967,3.738,.14,.31,enamel,.041)
    for j in range(4):
        radial(a,7.565,.012+j*.226,3.245,.201,.114,base)
        radial(a,7.501,.055+j*.226,.768,.043,.036,steel)
group('Hangar')
export('hangar')
