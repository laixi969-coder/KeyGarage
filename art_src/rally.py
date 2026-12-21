"""Track-to-rally conversion, separate kit mounted on the same K7 chassis."""
import pathlib,sys
sys.path.insert(0,str(pathlib.Path(__file__).parent))
from forge import *
lamp=material('Lens','fffbd1',.05,.1)
blue=material('Team','08bddd',.26,.23)
ice=material('Pearl','f1f7ff',.15,.21)
# roof scoop and four rally spotlights
box((0,1.478,.205),(1.139,.246,.685),dark,.115)
box((0,1.573,.196),(.762,.173,.521),blue,.079)
box((0,1.567,-.058),(.536,.104,.046),groove,.02)
for i in range(4):
    x=(i-1.5)*.32
    for r,z,c in [(.15,-.187,dark),(.135,-.248,steel),(.107,-.282,lamp)]:
        cyl((x,1.53,z),r,.102,c,.011,(pi/2,0,0),20)
group('Pod')
for side in [-1,1]:
    box((side*1.095,.212,0),(.171,.18,1.814),dark,.054)
    box((side*1.17,.265,0),(.038,.052,1.81),gold,.014)
    for i in range(4):
        box((side*1.025,.538,.145-i*.178),(.049,.526,.108),ice if i%2 else blue,.023,(.24,0,0))
    plate([(side*x,y,z) for x,y,z in [(.671,.184,-2.49),(1.141,.17,-2.351),(1.095,.161,-2.093),(.738,.166,-2.228)]],(0,-.037,0),dark,.009)
    rod((side*.674,.171,-2.501),(side*1.133,.16,-2.371),.012,gold,12)
    box((side*.884,.895,1.589),(.281,.472,.805),blue,.119)
    box((side*.869,1.013,1.609),(.302,.119,.611),groove,.052)
    rod((side*.884,.95,1.921),(side*1.078,1.372,1.931),.042,steel,16)
    box((side*1.078,1.345,1.942),(.106,.346,.659),dark,.048)
    box((side*1.081,1.442,1.941),(.127,.071,.593),gold,.029)
    for i in [0,1]:
        box((side*(.586+i*.214),.684,2.241),(.154,.227,.041),brake,.019)
group('Flare')
box((0,1.377,1.998),(2.166,.094,.442),ice,.036)
box((0,1.438,2.171),(2.175,.054,.136),blue,.018)
box((0,.221,-2.296),(1.692,.16,.163),dark,.05)
for x in [-.361,0,.361]:
    box((x,.276,-2.386),(.261,.06,.025),steel,.012)
box((0,.652,2.234),(.704,.238,.068),ice,.031)
for i in range(4):
    box(((i-1.5)*.14,.65,2.277),(.095,.163,.031),dark,.012,(0,0,-.27))
group('Aero')
export('rally')
