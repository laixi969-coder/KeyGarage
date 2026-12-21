"""Radial K7 workshop with an open hangar bay facing the sea."""
import sys,pathlib
sys.path.insert(0,str(pathlib.Path(__file__).parent))
from forge import *
floor=material('Resin','43526c',.45,.174)
base=material('Plinth','34405c',.36,.201)
light=material('Rim','d5faff')
ice=material('Accent','28dfee')
safety=material('Safety','ffaa19')
enamel=material('Ivory','bdcfe1',.16,.37)
tile=material('Plate','658099',.34,.36)
def disc(y,r,d,m):
    cyl((0,y,0),r,d,m,.012,(0,0,0),96)
def radial(a,r,h,w,d,t,m,bevel=.01):
    box((r*sin(a),h,r*cos(a)),(w,d,t),m,bevel,(0,a,0))
disc(-.469,9.02,.49,floor)
for y,r,m in [(-.21,4.52,base),(-.201,4.42,steel),(-.19,4.37,base),(-.175,3.91,ice),(-.161,3.875,dark),(-.092,3.69,steel),(-.069,3.626,dark),(-.036,3.551,ice),(-.026,3.523,floor)]:
    disc(y-.021,r,.042,m)
for i in range(48):
    a=2*pi*i/48
    radial(a,4.15,-.18,.04,.032,.18,steel if i%4 else light,.005)
    radial(a,6.66,-.226,.019,.016,4.15,base,.003)
group('Dock')
# A curved glazed wall. Slender mullions leave the bay and hills visible through it.
for i in range(12):
    a=pi*i/6
    radial(a,8.89,4.37,4.9,.34,.54,enamel,.054)
    radial(a,8.53,4.32,4.77,.056,.05,ice)
    radial(a,8.89,-.12,4.83,.24,.46,base,.045)
    radial(a,8.69,.017,4.71,.036,.068,steel)
    for h in [1.05,2.695]:
        radial(a,8.9,h,4.79,.039,.055,steel)
    for angle in [a-pi/24,a+pi/24]:radial(angle,8.98,2.1,.047,4.3,.058,steel)
    col=a+pi/12
    radial(col,9.14,2.2,.272,5.04,.355,enamel,.078)
    radial(col,8.96,2.14,.085,4.3,.088,steel,.016)
    radial(col,8.902,2.14,.038,4.3,.02,ice,.005)
    for j in range(4):
        radial(col,8.88-j*.286,4.34+j*.302,.29,.552,.482,enamel,.069)
    radial(a,6.55,4.68,2.71,.089,.23,light,.032)
group('Hangar')
export('hangar')
