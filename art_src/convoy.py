"""Two companion bodies on Comet's 2.72 metre wheelbase."""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from forge import *

paint=material('Paint','25c3df',.27,.2)
cream=material('Cream','fff0d4',.13,.28)
glass=material('Glass','113452',.46,.15)
ruby=material('Ruby','ff1721')
lamp=material('Glint','e5feff')
apricot=material('Sunset','ff6b2e')

def chassis(camper):
    roof=2.09 if camper else 1.82
    trim=cream if camper else dark
    start=-2.015 if camper else -.98
    length=2.02-start
    center=start+length/2
    loft([(-2.18,.732,.782,.464),(-2.111,.921,.941,.394),(-1.78,1.003,1.161,.337),(-1.19,1.018,1.231,.342),(-.45,.978,1.214,.369),(.74,.998,1.222,.379),(1.43,1.023,1.217,.348),(1.89,.986,1.136,.403),(2.127,.916,1.08,.436)],paint,.27)
    box((0,1.08,0),(2.01,.094,4.26),trim,.048)
    box((0,1.146,center),(1.932,.197,length),paint,.084)
    loft([(start-.176,.739,1.23,1.113),(start,.862,roof-.281,1.119),(start+.302,.93,roof-.047,1.16),(start+.548,.944,roof,1.161),(1.47,.946,roof,1.161),(1.789,.911,roof-.029,1.152),(2.032,.862,roof-.11,1.15)],glass,.31)
    box((0,roof,center),(1.971,.17,length+.063),trim,.12)
    y=(roof+1.2)/2
    for side in [-1,1]:
        x=side*.935
        for k in range(1,4):
            z=start+length*k/3-.117
            box((x,y,z),(.062,roof-1.14,.095),trim,.024)
            box((x*1.073,.987,z-.231),(.044,.052,.175),steel,.016)
        for level in [.516,1.216]:
            box((x*1.064,level,center),(.044,.032,length),steel,.012)
        # Recessed tail gate, split LED strip, sill step and bumper insert.
        box((side*.419,.944,2.136),(.817,.124,.062),dark,.022)
        box((side*.556,.957,2.176),(.536,.035,.044),ruby,.011)
        box((side*.443,.432,2.195),(.689,.059,.065),groove,.018)
        box((side*.562,.331,2.204),(.228,.083,.118),steel,.033)
        box((side*.562,.331,2.261),(.191,.057,.019),dark,.017)
        box((side*.42,roof+.051,2.022),(.865,.061,.315),paint,.026)
        for j in range(5):
            box((side*(.239+j*.088),.779,-2.154),(.038,.138,.078),steel,.009)
        if side>0:box((0,y,2.021),(1.626,roof-1.378,.083),glass,.033)
        box((0,.415,side*2.096),(2.032,.192,.214),steel if camper else dark,.074)
        box((side*1.054,1.292,start+.29),(.264,.212,.18),paint,.081)
        box((side*.79,.792,2.109),(.241,.426,.093),dark,.05)
        for i,m in enumerate([ruby,lamp,ruby]):
            box((side*.79,.66+i*.126,2.142),(.191,.102,.066),m,.024)
        box((side*.69,.867,-2.126),(.416,.258,.101),lamp,.05)
        for z in [-1.36,1.36]:
            for k in range(9):
                angle=k*pi/8
                box((x,.431+.494*sin(angle),z+.494*cos(angle)),(.264,.115,.22),trim,.034,(-angle-pi/2,0,0))
        for z in [-.54,1.34]:box((x*.754,roof+.154,z),(.106,.174,.097),steel,.02)
        box((x*.754,roof+.223,.411),(.082,.091,2.366),steel,.026)
    box((0,.84,-2.142),(.782,.191,.041),dark,.035)
    box((0,.601,2.153),(.529,.186,.031),cream,.021)
    box((0,roof-.096,2.052),(.68,.079,.06),ruby,.017)

chassis(True)
for i,m in enumerate([apricot,gold]):
    x=(i-.5)*.72
    box((x,2.363,0),(.671,.124,3.21),m,.064)
    box((x,2.429,0),(.105,.015,3.018),cream,.007)
for k in [-.77,.86]:box((0,2.429,k),(1.416,.045,.065),dark,.013)
for s in [-1,1]:
    for j in range(2):box((s*(.5-j*.158),.857,2.124),(.048,.32,.062),cream,.016,(0,0,s*.358))
group('Camper')
chassis(False)
for z,r,m in [(2.198,.451,tire),(2.308,.327,steel),(2.331,.255,dark),(2.36,.173,paint)]:
    cyl((0,1.023,z),r,.187,m,.043,(pi/2,0,0),24)
for s in [-1,1]:
    box((s*.462,1.207,-1.56),(.131,.026,.837),dark,.011)
    box((s*.432,1.988,.391),(.665,.281,1.652),apricot if s>0 else gold,.103)
for z in [-.38,.28,.95]:box((0,2.103,z),(1.531,.084,.076),dark,.025)
group('Rover')
export('convoy')
