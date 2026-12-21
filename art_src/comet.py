"""Solar coupe: continuous shoulder surfaces split at the original rig pivots."""
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from forge import *

paint=material('Paint','ffbd06',.38,.21)
glass=material('Glass','101929',.57,.12)
stripe=material('Graphite','171921',.45,.22)
ice=material('Glint','d6fbff')
red=material('Ruby','ff263e')
grille=material('Honeycomb','343a42',.62,.3)

# Longitudinal measurements: station, half width, centre height, fender crown.
body=[(-2.49,.46,.433,.445),(-2.43,.845,.465,.5),(-2.31,1.064,.506,.575),
      (-2.16,1.117,.563,.671),(-1.93,1.163,.623,.794),(-1.66,1.176,.698,.929),
      (-1.36,1.185,.763,.982),(-1.05,1.148,.803,.932),(-.82,1.094,.813,.889),
      (-.48,1.049,.816,.832),(.03,1.021,.807,.82),(.41,1.064,.829,.89),
      (.85,1.166,.887,1.01),(1.3,1.202,.958,1.088),(1.7,1.198,.94,1.063),
      (2.,1.15,.912,1.),(2.189,1.061,.922,.962),(2.237,.972,.902,.919)]

def section(z):
    i=next((i for i in range(len(body)-1) if z<=body[i+1][0]),len(body)-2)
    p,q=body[i:i+2]
    prev=body[max(0,i-1)]
    post=body[min(len(body)-1,i+2)]
    d=q[0]-p[0]
    t=max(0,min(1,(z-p[0])/d))
    def cubic(k):
        a=(q[k]-prev[k])/(q[0]-prev[0])
        c=(post[k]-p[k])/(post[0]-p[0])
        return p[k]+(q[k]-p[k])*t*t*(3-2*t)+d*t*(1-t)*((1-t)*a-t*c)
    return [cubic(k) for k in (1,2,3)]

def skin(rows,m,s):
    n=len(rows[0])
    faces=[]
    for i in range(len(rows)-1):
        for j in range(n-1):
            k=i*n+j
            f=(k,k+n,k+n+1,k+1)
            faces.append(f if s>0 else f[::-1])
    return mesh('Skin',sum(rows,[]),faces,m,True)

def crown(z,u,s,extra=0):
    w,mid,peak=section(z)
    rise=sin(min(1,u/.78)*pi/2)**2.7
    y=mid+(peak-mid)*rise-.087*(max(0,u-.78)/.22)**2
    return (s*w*u,y+extra,z)

def arch(z):
    dx=abs(abs(z)-1.36)
    if dx<.48:return .435+math.sqrt(.48**2-dx**2)
    return max(.193,.435-(dx-.48)*14)

def panel(lo,hi,n):
    stations=[lo+(hi-lo)*i/n for i in range(n+1)]
    for s in (-1,1):
        rows=[]
        for z in stations:
            w=section(z)[0]
            row=[crown(z,k/24,s) for k in range(24)]
            top=row[-1][1]
            sill=arch(z)
            waist=max(0,1-abs(z))
            for f,t in [(1.,.07),(1.009,.18),(1.007,.3),(.995,.43),(.991,.49),(.988,.53),(.981,.61),(.953,.84),(.972,.94),(.974,1)]:
                row.append((s*(w*f-waist*.066*sin(t*pi)),top+(sill-top)*t,z))
            rows.append(row)
        skin(rows,paint,s)
        for x,width in [(.024,.128),(.164,.009)]:
            skin([[crown(z,(x+width*k/5)/section(z)[0],s,.005) for k in range(6)] for z in stations],stripe,s)
        if lo<-.9 or hi>.9:
            z0=-1.36 if lo<0 else 1.36
            # Rolled arch and the dark inside lip above the tyre.
            for a,c,m in [(.469,.479,dark),(.479,.508,paint)]:
                rows=[]
                for k in range(61):
                    t=-.255+k*(pi+.51)/60
                    row=[]
                    for r in [a,(a+c)*.5,c]:
                        z=z0-r*cos(t)
                        row.append((s*(section(z)[0]+(.018 if r not in (a,c) else .004)),.435+r*sin(t),z))
                    rows.append(row)
                skin(rows,m,-s)

panel(-2.49,-.846,110)
# Arrowhead nose with a swept central keel. The three intake recesses and
# the carbon return wrap around the corners of the splitter.
loft([(-2.571,.512,.157,.116),(-2.523,.917,.158,.104),(-2.385,1.118,.164,.105),(-1.933,1.137,.18,.125)],dark,.39)
loft([(-2.492,.421,.427,.155),(-2.45,.865,.442,.14),(-2.322,1.023,.47,.152),(-2.068,1.097,.511,.169)],dark,.43)
for s in (-1,1):
    def cut(points,m,depth=.028):
        plate([(s*x,y,z) for x,y,z in points],(0,0,depth),m,.006)
    cut([(0,.443,-2.501),(.407,.45,-2.498),(.966,.498,-2.389),(1.064,.564,-2.31),
         (.926,.421,-2.425),(.456,.382,-2.514),(0,.385,-2.523)],paint,.09)
    cut([(.537,.379,-2.511),(.947,.44,-2.431),(1.026,.214,-2.445),(.406,.166,-2.548)],dark)
    cut([(.416,.387,-2.533),(.575,.401,-2.506),(.421,.169,-2.555),(.314,.145,-2.563)],paint,.08)
    cut([(.936,.432,-2.436),(1.055,.532,-2.339),(1.117,.372,-2.238),
         (1.126,.161,-2.321),(.993,.203,-2.466)],paint,.114)
    cut([(.303,.145,-2.561),(.927,.199,-2.495),(1.104,.233,-2.389),(.931,.153,-2.502)],paint)
    cut([(1.035,.151,-2.428),(1.116,.354,-2.286),(1.141,.145,-2.312)],dark,.039)
    for i in range(7):
        x=.536+.062*i
        rod((s*x,.214,-2.54+.011*i),(s*(x+.058),.38,-2.5+.011*i),.006,grille,6)
    for i in range(11):
        x=i*.032
        rod((s*x,.179,-2.518),(s*(x+.087),.387,-2.518),.004,grille,6)
        rod((s*x,.179,-2.519),(s*abs(x-.095),.388,-2.518),.004,grille,6)
    # A single smoked recess around the corner. Fit the daylight signature
    # in lens coordinates, so each of the four blades sits on the fender.
    lens=[(-2.397,.418,.465),(-2.351,.461,.68),(-2.271,.504,.824),
          (-2.168,.565,.897),(-2.012,.65,.927),(-1.823,.789,.93),(-1.657,.904,.915)]
    def bezel(lo,hi,mat,h):
        skin([[crown(z,a+(b-a)*(lo+(hi-lo)*k/12),s,h) for k in range(13)] for z,a,b in lens],mat,s)
    bezel(0,1,dark,.011)
    bezel(.105,.923,glass,.023)
    bezel(.03,.11,ice,.031)
    for i,(z,u,v) in enumerate([(-2.313,.528,.687),(-2.235,.573,.764),(-2.147,.635,.828),(-2.042,.704,.871)]):
        skin([[crown(z+t,a,s,.035) for a in (u+.54*t,v+.4*t)] for t in [0,.037]],ice,s)
    # Creases on the hood and narrow extractor slots above the wheel arch.
    for k in range(3):
        z=-1.56+.109*k
        skin([[crown(z+t,u+.14*t,s,.012) for u in (.78,.927)] for t in (0,.046)],dark,s)
    skin([[crown(z,x+k,s,h) for k,h in [(-.076,.004),(0,.033),(.067,.005)]] for z,x in [(-2.371,.381),(-2.16,.394),(-1.927,.405),(-1.631,.439),(-1.33,.493),(-1.152,.542)]],paint,s)
badge(1,[(-.065,.392),(.065,.392),(0,.34)],-2.535,.013,gold,.004)
group('Nose',(0,.6,-.8))

# Fastback glasshouse. Narrow painted roof with continuation of the two graphite stripes.
canopy=[(-1.238,.657,.778,.697),(-1.10,.783,.852,.685),(-.906,.799,.957,.68),(-.715,.776,1.082,.68),(-.459,.762,1.23,.7),(-.302,.741,1.294,.73),(-.13,.727,1.321,.737),(.27,.728,1.343,.751),(.519,.741,1.303,.763),(.819,.769,1.214,.784),(1.212,.811,1.05,.84),(1.516,.766,.948,.873)]
loft([(z,w*1.068,y+.02,h) for z,w,y,h in canopy],glass,.625)
roof=[(-.365,.45,1.292,1.253),(-.296,.543,1.324,1.248),(-.118,.572,1.354,1.259),(.277,.571,1.374,1.291),(.547,.573,1.329,1.267),(.723,.584,1.273,1.219)]
loft(roof,paint,.48)
for s in (-1,1):
    for x,w in [(.024,.128),(.164,.009)]:
        skin([[(s*u,h+.009,z) for u in (x,x+w)] for z,_,h,_ in roof],stripe,s)
    # Follow the actual superellipse instead of ending a floating strip
    # halfway down the windscreen. The return meets the rear haunch.
    rails=[]
    for (z,w,h,base),incline in zip(canopy,[.22,.30,.46,.652,.799,.879,.879,.879,.771,.618,.425,.265]):
        row=[]
        for j in range(-4,5):
            t=incline-.024*j
            x=w*1.068*cos(t)**.625
            y=(base+h+.02+(h+.02-base)*sin(t)**.625)*.5
            row.append((s*(x+.013),y+.014-.00045*j*j,z))
        rails.append(row)
    skin(rails,paint,s)
    sideplate(s,[(.509,1.239),(.813,1.196),(1.552,.938),(.762,.879)],.722,.088,paint,.015)
    sideplate(s,[(.646,1.162),(1.102,.982),(.635,.961)],.808,.014,dark,.009)
    rod((s*.74,.833,.514),(s*.643,1.252,.393),.034,stripe)
for i in range(4):
    box((0,1.237-i*.067,.838+i*.187),(1.24,.029,.153),groove,.012,(.351,0,0))
box((0,.387,.013),(1.67,.39,1.818),dark,.09)
group('Cabin')
# Independently hinged doors and sculpted sill intakes.
for s,n in [(-1,'L'),(1,'R')]:
    stations=[-.844+i*1.688/54 for i in range(55)]
    rows=[]
    for z in stations:
        w,mid,peak=section(z)
        row=[crown(z,i/20,s) for i in range(14,20)]
        row.extend((s*(w*factor),y) + (z,) for factor,y in [(1.,peak-.074),(1.006,peak-.131),(1.,.622+.06*z),(.97,.531+.054*z),(.941,.341),(.96,.239)])
        rows.append(row)
    skin(rows,paint,s)
    sideplate(s,[(-.846,.235),(-.691,.198),(.833,.184),(.833,.365),(.54,.286)],.894,.207,dark,.02)
    sideplate(s,[(-.808,.216),(.816,.198),(.788,.283),(-.684,.267)],1.095,.019,paint,.005)
    sideplate(s,[(-.729,.287),(.705,.273),(.799,.359),(-.524,.306)],1.105,.016,stripe,.005)
    # Deep side inlet, rising shoulder spear and return into the sill.
    sideplate(s,[(-.126,.693),(.817,.974),(.821,.323),(.277,.333)],1.069,.047,dark,.018)
    sideplate(s,[(.021,.698),(.712,.887),(.547,.365),(.296,.382)],1.118,.014,groove,.008)
    # Vary offset along the crease, blending into the door at the front.
    plate([(s*x,y,z) for x,y,z in [(1.008,.532,-.679),(1.158,.933,.829),
          (1.162,1.003,.832),(1.073,.756,-.093)]],(-s*.071,0,0),paint,.008)
    sideplate(s,[(-.809,.352),(.302,.337),(.801,.433),(.519,.298),(-.472,.287)],1.099,.044,paint,.007)
    for k in range(6):
        z=.216+k*.071
        rod((s*1.137,.398,z+.117),(s*1.137,.721+k*.021,z),.007,grille)
    box((s*1.044,.743,-.174),(.023,.027,.136),stripe,.007)
    rod((s*.791,.842,-.611),(s*1.084,.948,-.626),.033,dark)
    m=loft([(-.763,.044,1.,.977),(-.711,.155,1.046,.929),(-.613,.206,1.052,.91),(-.541,.161,1.027,.929)],stripe)
    m.location.x=s*1.112
    box((s*1.119,.978,-.534),(.274,.065,.012),steel,.005)
    # The tinted side windows travel with the scissor doors into the shoulder sails.
    plate([(s*x,y,z) for x,y,z in [(.835,.819,-.933),(.661,1.245,-.309),(.638,1.286,.31),(.714,1.143,.681),(.847,.849,.758)]],(s*.023,0,0),glass,.009)
    rod((s*.677,1.239,-.306),(s*.641,1.281,.312),.019,paint,14)
    group('Door'+n,(s*.918,.875,-.724))

panel(.846,2.237,98)
# Full-width smoked panel with a paired, three-dimensional tail-light
# signature. Keep the tail readable at chase-camera distance.
loft([(2.033,1.103,.939,.451),(2.237,1.072,.914,.46),(2.298,1.013,.835,.488)],dark,.44)
for s in (-1,1):
    def rear(points,depth,m):
        plate([(s*x,y,2.323-.049*x*x+depth) for x,y in points],(0,0,-.055),m,.008)
    rear([(0,.843),(.462,.881),(.996,.96),(1.119,.886),(1.06,.831),(.372,.789),(0,.786)],.016,paint)
    rear([(.055,.803),(.999,.887),(.956,.716),(.658,.594),(.324,.707)],.036,stripe)
    rear([(.035,.791),(.998,.863),(.969,.801),(.485,.752)],.058,red)
    rear([(.993,.86),(.928,.759),(.601,.586),(.775,.614),(.997,.75)],.061,red)
    rear([(.326,.744),(.473,.736),(.684,.625),(.611,.603)],.06,red)
    for k in range(3):
        rear([(.5+.1*k,.722+.009*k),(.574+.1*k,.72+.009*k),(.664+.1*k,.667+.02*k),(.6+.1*k,.66+.02*k)],.057,red)
    rear([(.103,.493),(.636,.539),(1.089,.731),(1.042,.481),(.77,.402),(.399,.424)],.054,paint)
    rear([(.541,.456),(1.043,.596),(.977,.463),(.748,.433)],.071,dark)
    for i in range(4):
        box((s*.193,.573+i*.04,2.329),(.346,.014,.038),grille,.005)
    for i in range(5):
        z=1.324+i*.122
        skin([[crown(z+t,x,s,.014) for x in (.41,.547)] for t in (0,.052)],dark,s)
    sideplate(s,[(.9,.64),(1.09,.76),(1.117,.832),(.841,.893)],1.123,.027,dark)
    sideplate(s,[(2.006,.94),(2.237,.876),(2.225,.532),(1.946,.45)],1.048,.041,paint,.012)
loft([(1.846,.834,.43,.116),(2.14,1.099,.446,.129),(2.323,.945,.411,.153)],dark,.53)
for j in [-4,-3,-2,2,3,4]:
    box((j*.203,.258,2.231),(.038,.272,.502),groove,.007,(-.25,0,0))
for i in [-1,0,1]:
    hub(i*.231,.337,2.326,.108,.18,steel,32)
    hub(i*.231,.337,2.424,.085,.021,dark,32)
badge(1,[(-.097,.748),(.097,.748),(0,.661)],2.356,.026,gold,.006)
tail=group('Tail',(0,.6,.8))
for s in (-1,1):socket(tail,'OutletL' if s<0 else 'OutletR',(s*.231,.337,2.4345))
# The narrow carbon blade sits flush until the active wing is raised.
for s in (-1,1):
    box((s*.617,.967,2.014),(.043,.209,.105),dark,.019,(.25,0,0))
    box((s*.987,1.068,2.037),(.048,.106,.314),paint,.021,(-.181,0,0))
loft([(1.846,.887,1.045,1.017),(1.941,.986,1.062,1.003),(2.111,1.002,1.093,1.036),(2.177,.993,1.11,1.076)],stripe,.6)
box((0,1.099,2.177),(1.946,.028,.04),paint,.012)
group('Spoiler',(0,.93,1.86))
export('comet')
