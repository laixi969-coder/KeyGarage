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
body=[(-2.44,.47,.44,.451),(-2.39,.84,.466,.496),(-2.31,1.016,.509,.574),
      (-2.16,1.087,.592,.682),(-1.93,1.13,.678,.798),(-1.66,1.165,.743,.925),
      (-1.36,1.17,.786,.99),(-1.05,1.146,.809,.929),(-.82,1.094,.813,.889),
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
        for x,width in [(.024,.093),(.125,.008)]:
            skin([[(s*u,section(z)[1]+.004,z) for u in (x,x+width)] for z in stations],stripe,s)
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

panel(-2.44,-.846,110)
# Recessed three-port intake, splitter, and swept headlight housings on the fenders.
loft([(-2.512,.56,.165,.115),(-2.466,1.012,.19,.112),(-2.31,1.115,.187,.109),(-1.925,1.12,.219,.132)],dark,.4)
loft([(-2.484,.433,.396,.169),(-2.421,.794,.425,.16),(-2.303,.98,.483,.18)],dark,.43)
for s in (-1,1):
    def cut(points,m,depth=.028):
        plate([(s*x,y,z) for x,y,z in points],(0,0,depth),m,.006)
    cut([(.34,.16,-2.493),(.56,.403,-2.468),(.976,.457,-2.374),(1.042,.169,-2.338)],dark)
    for i in range(6):
        x=.637+.05*i
        rod((s*x,.206,-2.466+.011*i),(s*(x+.049),.407,-2.45+.011*i),.007,grille,6)
    cut([(.305,.161,-2.498),(.469,.406,-2.481),(.604,.425,-2.469),(.401,.18,-2.495)],paint,.09)
    cut([(.442,.416,-2.49),(.826,.46,-2.414),(1.013,.538,-2.318),(1.012,.463,-2.349),(.567,.393,-2.48)],paint,.105)
    cut([(.963,.173,-2.372),(1.053,.442,-2.32),(1.099,.31,-2.217),(1.07,.159,-2.291)],paint,.105)
    cut([(.42,.19,-2.495),(1.03,.212,-2.442),(1.035,.184,-2.447),(.406,.168,-2.499)],paint)
    cut([(.0,.172,-2.50),(.0,.414,-2.50),(.465,.414,-2.49),(.318,.172,-2.501)],dark)
    for i in range(10):
        x=i*.035
        rod((s*x,.194,-2.506),(s*(x+.082),.387,-2.501),.004,grille,6)
        rod((s*x,.194,-2.505),(s*abs(x-.082),.387,-2.502),.003,grille,6)
    lens=[(-2.345,.437,.608),(-2.299,.481,.761),(-2.197,.567,.868),(-2.062,.651,.912),(-1.91,.733,.919),(-1.752,.871,.895)]
    for offset,m,h in [(0,dark,.009),(.023,glass,.015)]:
        skin([[crown(z,a+offset+(c-a-2*offset)*k/8,s,h) for k in range(9)] for z,a,c in lens[:-1]]+[[crown(-1.752,.869+k*.003,s,h) for k in range(9)]],m,s)
    skin([[crown(z,a+u,s,.026) for u in (.006,.035)] for z,a,c in lens],ice,s)
    for i in range(5):
        z=-2.293+i*.066
        u=.543+.055*i
        skin([[crown(z+t,u+t*.51+v,s,.031) for v in (0,.152-i*.015)] for t in [0,.023]],ice,s)
    skin([[crown(z,u,s,.006) for u in (.374,.397)] for z in [-2.17,-1.95,-1.65,-1.38,-1.14]],paint,s)
    skin([[crown(z,u,s,.009) for u in (.935,.951)] for z in [-1.41,-1.32,-1.21,-1.08]],dark,s)
badge(1,[(-.057,.42),(.057,.42),(0,.373)],-2.492,.011,gold,.003)
group('Nose',(0,.6,-.8))

# Fastback glasshouse. Narrow painted roof with continuation of the two graphite stripes.
canopy=[(-1.238,.657,.778,.697),(-1.10,.783,.852,.685),(-.906,.799,.957,.68),(-.715,.776,1.082,.68),(-.459,.762,1.23,.7),(-.302,.741,1.294,.73),(-.13,.727,1.321,.737),(.27,.728,1.343,.751),(.519,.741,1.303,.763),(.819,.769,1.214,.784),(1.212,.811,1.05,.84),(1.516,.766,.948,.873)]
loft([(z,w*1.068,y+.02,h) for z,w,y,h in canopy],glass,.625)
roof=[(-.365,.45,1.292,1.253),(-.296,.543,1.324,1.248),(-.118,.572,1.354,1.259),(.277,.571,1.374,1.291),(.547,.573,1.329,1.267),(.723,.584,1.273,1.219)]
loft(roof,paint,.48)
for s in (-1,1):
    for x,w in [(.024,.093),(.125,.008)]:
        skin([[(s*u,h+.009,z) for u in (x,x+w)] for z,_,h,_ in roof],stripe,s)
    rail=[(-1.12,.776,.834),(-.85,.729,.937),(-.53,.665,1.157),(-.313,.591,1.275),(-.13,.574,1.304),(.29,.585,1.317),(.58,.622,1.257),(.84,.691,1.166),(1.13,.776,1.052),(1.568,.941,1.014)]
    skin([[(s*(x+k*.021),y+.021-k*k*.005,z) for k in range(-2,3)] for z,x,y in rail],paint,s)
    sideplate(s,[(.509,1.239),(.813,1.196),(1.552,.938),(.762,.879)],.722,.088,paint,.015)
    sideplate(s,[(.646,1.162),(1.102,.982),(.635,.961)],.808,.014,dark,.009)
    rod((s*.74,.833,.514),(s*.643,1.252,.393),.034,stripe)
for i in range(4):
    box((0,1.237-i*.067,.838+i*.187),(1.24,.029,.153),dark,.012,(.351,0,0))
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
    sideplate(s,[(-.807,.222),(.761,.267),(.805,.309),(-.706,.263)],1.093,.019,paint,.005)
    sideplate(s,[(-.036,.72),(.852,.932),(.761,.27),(.273,.36)],1.054,.041,dark,.016)
    sideplate(s,[(.055,.689),(.717,.857),(.572,.321),(.281,.39)],1.096,.012,groove,.006)
    sideplate(s,[(-.741,.502),(.84,.899),(.83,.964),(.009,.744)],1.089,.026,paint,.008)
    sideplate(s,[(-.509,.269),(.284,.387),(.653,.293),(.492,.258)],1.084,.039,paint,.009)
    for k in range(5):
        z=.256+k*.093
        rod((s*1.112,.43,z),(s*1.113,.709+k*.023,z+.064),.006,grille)
    box((s*1.074,.726,-.011),(.023,.029,.165),stripe,.009)
    rod((s*.791,.842,-.611),(s*1.084,.948,-.626),.033,dark)
    m=loft([(-.763,.044,1.,.977),(-.711,.155,1.046,.929),(-.613,.206,1.052,.91),(-.541,.161,1.027,.929)],stripe)
    m.location.x=s*1.112
    box((s*1.119,.978,-.534),(.274,.065,.012),steel,.005)
    # The tinted side windows travel with the scissor doors into the shoulder sails.
    plate([(s*x,y,z) for x,y,z in [(.835,.819,-.933),(.661,1.245,-.309),(.638,1.286,.31),(.714,1.143,.681),(.847,.849,.758)]],(s*.023,0,0),glass,.009)
    rod((s*.677,1.239,-.306),(s*.641,1.281,.312),.019,paint,14)
    group('Door'+n,(s*.918,.875,-.724))

panel(.846,2.237,98)
box((0,.67,2.229),(2.024,.372,.109),dark,.081)
for s in (-1,1):
    for i in range(2):
        x=s*(.577+.283*i)
        hub(x,.691,2.286,.139,.071,stripe,40)
        hub(x,.691,2.325,.115,.022,red,40)
        hub(x,.691,2.34,.082,.013,dark,40)
        hub(x,.691,2.353,.036,.013,red,24)
    for i in range(5):
        box((s*.338,.658+i*.038,2.293),(.194,.016,.038),grille,.005)
    for i in range(5):
        z=1.324+i*.122
        skin([[crown(z+t,x,s,.014) for x in (.41,.547)] for t in (0,.052)],dark,s)
    sideplate(s,[(.9,.64),(1.09,.76),(1.117,.832),(.841,.893)],1.123,.027,dark)
    plate([(s*x,y,2.29) for x,y in [(.109,.491),(.794,.491),(1.035,.426),(1.018,.37),(.571,.417),(.29,.41)]],(0,0,-.18),paint,.009)
loft([(1.846,.834,.43,.116),(2.14,1.099,.446,.129),(2.323,.945,.411,.153)],dark,.53)
for j in [-4,-3,-2,2,3,4]:
    box((j*.203,.258,2.231),(.033,.239,.441),groove,.007,(-.25,0,0))
for i in [-1,0,1]:
    hub(i*.231,.337,2.326,.108,.18,steel,32)
    hub(i*.231,.337,2.424,.085,.021,dark,32)
box((0,.721,2.289),(.37,.037,.021),ice,.007)
group('Tail',(0,.6,.8))
# The narrow carbon blade sits flush until the active wing is raised.
for s in (-1,1):
    box((s*.617,.967,2.014),(.043,.209,.105),dark,.019,(.25,0,0))
    box((s*.987,1.068,2.037),(.048,.106,.314),paint,.021,(-.181,0,0))
loft([(1.846,.887,1.045,1.017),(1.941,.986,1.062,1.003),(2.111,1.002,1.093,1.036),(2.177,.993,1.11,1.076)],stripe,.6)
box((0,1.099,2.177),(1.946,.028,.04),paint,.012)
group('Spoiler',(0,.93,1.86))
export('comet')
