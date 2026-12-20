"""Starbell: a modular toy castle, wardrobe doll and two furnished rooms."""
import sys,pathlib
sys.path.insert(0,str(pathlib.Path(__file__).parent))
from forge import *
ivory=material('Porcelain','fff1da')
white=material('Silk','fffaff')
rose=material('Rose','df8fa8')
pink=material('Petal','f4c8d4')
peach=material('Sunrise','ebac7e')
lilac=material('Iris','bca9de')
blue=material('Sapphire','8598d6',.13)
mint=material('Seafoam','94cfc8')
ink=material('Ink','392443')
sky=material('Sky','a0c7e3')
roof=material('Roof','d882a3',.14)
leaf=material('Leaf','8cb6a8')
lime=material('Meadow','bed9af')
bark=material('Chestnut','8b4b56')
honey=material('Honey','edc288',.19)
wall=material('Shell','f8e9ef')
wood=material('Oak','bd8e89')
pearl=material('Cream','f9e5cc')
jade=material('Jade','77a5cd')
skin=material('Peach','ffcca9')
hair=material('Hair','864131')
gown=material('Fabric','e39db3')
iris=material('IrisDark','514065')
cheek=material('Blush','ff849b')
lip=material('Lip','ee5272')
gem=material('Gem','8cd9eb',.17)
for m in (ivory,white,rose,pink,lilac,blue,mint,wall,pearl,skin,gown,leaf,lime,sky):
    m.roughness=.58
hair.roughness=.41
veil=material('Organza','eadde7',.02,.47)
shadow=material('Ribbon','ae88b7',.04,.42)
def sweep(path,width,m,n=10,depth=1.):
    # Swept elliptical section. Keep the frame continuous around each curl.
    pts=[]
    axis=Vector((0,0,1))
    for i,center in enumerate(path):
        t=i/(len(path)-1)
        tangent=(Vector(path[min(i+1,len(path)-1)])-Vector(path[max(i-1,0)])).normalized()
        side=axis.cross(tangent).normalized()
        axis=tangent.cross(side).normalized()
        r=width(t) if callable(width) else width
        for j in range(n):
            a=j*2*pi/n
            pts.append(Vector(center)+r*(cos(a)*side+depth*sin(a)*axis))
    faces=[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(len(path)-1) for j in range(n)]
    mesh('Ribbon',pts,faces,m,True)
def arc(fn,r,m,n=24,depth=1.,sides=9):
    sweep([fn(i/n) for i in range(n+1)],r,m,sides,depth)
def ball(x,y,z,a,bh,c,m,angle=0,n=20):
    b.ops.mesh.primitive_uv_sphere_add(segments=n,ring_count=max(6,n//2),location=xyz((x,y,z)))
    o=b.context.object
    o.scale=Vector((a,c,bh))
    b.ops.object.shade_smooth()
    return finish(m,0,(0,0,angle))
def disc(x,y,z,r,h,m,bevel=.025):
    return cyl((x,y,z),r,h,m,bevel,(0,0,0),32)
def cone(x,y,z,r,t,h,m,n=32):
    b.ops.mesh.primitive_cone_add(vertices=n,radius1=r,radius2=t,depth=h,location=xyz((x,y,z)))
    return finish(m)
def flower(x,y,z,r,m):
    for i in range(5):
        a=i*2*pi/5
        ball(x+r*.59*sin(a),y+r*.59*cos(a),z,r*.414,r*.48,r*.19,m,-a,10)
    ball(x,y,z+.03,r*.37,r*.37,r*.24,honey,n=10)
def star(x,y,z,r,m=honey):
    for i in range(5):
        a=2*pi*i/5
        obj=cone(x+sin(a)*r*.34,y+cos(a)*r*.34,z,r*.424,.016,r*1.33,m,5)
        obj.rotation_euler=xyz((0,0,-a))
def bow(x,y,z,r,m):
    for s in [-1,1]:
        ball(x+s*r*.64,y+.06*r,z,r*.63,r*.53,.29*r,m,s*.22)
        box((x+s*r*.35,y-r*.46,z-.04),(.42*r,1.12*r,.14*r),m,.033,(0,0,s*.47))
    ball(x,y,z+.078,.35*r,.35*r,.33*r,honey)
def window(x,y,z,r,m=blue):
    for k,col in [(1.22,honey),(1,m)]:
        box((x,y,z), (1.5*r*k,2.36*r*k,.075),col,.032)
        ball(x,y+1.09*r*k,z,.75*r*k,.75*r*k,.046,col)
        z+=.032
    box((x,y+.31*r,z),(.15*r,2.76*r,.061),ivory)
    box((x,y+.34*r,z),(1.52*r,.14*r,.062),ivory)
# A garden with distant hill silhouettes and a stone path.
box((0,-.58,-2),(38,1,33),lime)
for x in range(-14,15,2):
    ball(x,.13,-6,3.5,2.05+1.1*sin(x),2.77,leaf if x%4 else mint)
    ball(x,5.7+.99*cos(x),-7,1.8,.48,.63,white)
    ball(x+.39,6.11+.99*cos(x),-7,.72,.57,.52,white)
for s in [-1,1]:
    for i in range(6):
        x=s*(3.68+(i%3)*1.65)
        z=-2+i*.88
        h=1.45+.5*(i%3)
        disc(x,.56,z,.15,1.45,bark)
        ball(x,h,z,.89,1.13,.85,[pink,leaf,peach][i%3])
        ball(x+s*.42,h+.63,z,.72,.86,.67,[pink,leaf,peach][i%3])
        ball(x,.3,z+.6,.95,.56,.66,leaf)
        flower(x,.63,z+1.23,.21,white)
        flower(x+.48,.49,z+1.20,.18,rose)
    for i in range(4):
        ball(s*(1.63+.59*i),.03,2.12,.45,.375,.377,leaf)
        flower(s*(1.63+.59*i),.35,2.47,.166,[pearl,pink][i%2])
for i in range(6):
    box((0,-.024,1.7+.736*i),(2+.36*i,.12,.69),ivory,.052)
disc(0,.05,0,3.24,.28,ivory)
disc(0,.204,0,3.12,.102,pink)
box((0,.93,0),(4.81,1.45,1.98),ivory,.125)
box((0,1.654,0),(4.92,.174,2.051),honey,.05)
for i in range(10):
    box((-2.25+i*.5,1.86,.88),(.31,.39,.28),white,.035)
window(0,.793,1.031,.52,wood)
for s in [-1,1]:
    ball(s*.156,.74,1.17,.073,.073,.066,honey)
    window(s*1.27,.99,1.037,.246)
group("Garden")
def tower(x,z,h,r,m):
    disc(x,.21+h*.5,z,r,h,ivory)
    for y in [.38,h*.69,h+.13]:disc(x,y,z,r*1.066,.135,honey)
    disc(x,h+.26,z,1.12*r,.21,white)
    window(x,h-.379,z+r,.197*r+.052,m)
def spire(x,z,h,r,m):
    h+=.35
    disc(x,h,z,r*1.292,.106,honey)
    cone(x,h+r*.462,z,r*1.28,r*.578,r*.91,m)
    cone(x,h+r*1.328,z,r*.688,.026,r*.956,m)
    disc(x,h+r*.88,z,r*.682,.082,honey)
    ball(x,h+r*1.829,z,.108,.139,.108,honey)
# Nine pieces in three passes. Each tower has a matching roof.
for i,s in enumerate([-1,1]):
    x=s*2.347
    tower(x,.385,2.52,.722,blue)
    group("Piece"+str(i),(x,0,.385))
box((0,2.424,-.34),(3.31,1.562,1.93),wall,.116)
for x in [-1,0,1]:window(x,2.363,.661,.266,jade)
box((0,3.236,-.34),(3.49,.188,2.128),honey,.063)
group('Piece2',(0,1.61,0))
for i,s in enumerate([-1,1]):
    spire(s*2.347,.385,2.52,.722,roof)
    group("Piece"+str(i+3),(s*2.347,2.52,.385))
tower(0,-.66,4.47,.93,rose)
star(0,3.938,.387,.353)
group("Piece5",(0,3,-.66))
for i,s in enumerate([-1,1]):
    tower(s*1.352,-.71,3.68,.49,blue)
    spire(s*1.352,-.71,3.68,.49,blue)
    group("Piece"+str(i+6),(s*1.352,2,-.71))
spire(0,-.66,4.47,.93,roof)
disc(0,6.724,-.66,.036,.84,honey)
box((.393,6.861,-.66),(.755,.392,.087),rose,.037)
star(.353,6.866,-.595,.154)
group("Piece8",(0,4.47,-.66))

# A softly panelled room with a picture window and gathered drapes.
box((0,3.86,-3.08),(18,10,.28),wall)
box((0,-.13,0),(18,.25,12),ivory,.042)
for j in range(-8,9):
    box((j,4.1,-2.906),(.04,8,.036),ivory)
    box((j,-.004,0),(.031,.012,10),pink)
box((0,1.05,-2.812),(18,2.11,.22),pink,.08)
box((0,2.069,-2.67),(18,.172,.317),honey,.05)
box((0,.147,-2.67),(18,.262,.313),white,.052)
for s in (-1,1):
    x=s*3.42
    window(x,4.09,-2.58,1.27,sky)
    for side in (-1,1):
        for j in range(4):
            col=[rose,pink,lilac,veil][j]
            arc(lambda t:(x+side*(1.407-.89*(1-t)**2+j*(.124+.18*(1-t))),3.712+2.88*(1-t),-2.227+.047*(j%2)),lambda t:.109+.13*(1-t),col,16)
            arc(lambda t:(x+side*(1.407-.372*t*t+j*(.124+.132*t)),3.712-1.54*t,-2.207+.047*(j%2)),lambda t:.109+.087*t,col,16)
        ball(x+side*1.59,3.711,-2.081,.39,.09,.105,honey)
        flower(x+side*1.52,3.715,-1.955,.172,white)
    bow(x,6.30,-2.22,.5,lilac)
    for j in range(3):
        xx=s*(.89+.52*j)
        yy=6.64-.36*(j%2)
        disc(xx,yy+.74,-2.405,.014,1.54,honey)
        star(xx,yy,-2.405,.164)
    disc(s*3.27,1.068,-1.377,.651,.17,wood)
    disc(s*3.27,.523,-1.377,.093,1.048,wood)
    ball(s*3.27,1.39,-1.377,.329,.332,.315,blue)
    for i in range(3):
        xx=s*3.27+(i-1)*.306
        yy=1.993+(i%2)*.291
        rod((s*3.27,1.37,-1.377),(xx,yy,-1.377),.031,leaf)
        flower(xx,yy,-1.337,.256,rose if i%2 else white)
disc(0,.075,0,2.98,.117,lilac)
disc(0,.139,0,2.81,.037,white)
disc(0,.170,0,2.756,.037,pink)
group("Room")
for side in (-1,1):
    x=side*3.42
    for j in range(6):
        star(x+(-1)**j*.45,3.24+j*.445,-2.43,.064+.026*(j%3),white)
group("Starlight")

# Pearl, a dress-up doll facing +Z. All three outfits share one pose.
for s in (-1,1):
    x=s*.299
    rod((x,.395,0),(x,1.58,0),.184,white,20)
    ball(x,.383,.1,.268,.202,.438,gown)
    bow(x,.473,.439,.131,pink)
    arc(lambda t:(s*(.528+.705*t),3.082-1.083*t,.046+.571*t*t),lambda t:.156-.049*t,skin)
    ball(s*1.24,1.978,.617,.139,.217,.14,skin,s*.35)
    ball(s*1.17,2.01,.734,.067,.102,.067,skin)
    ball(s*.56,3.083,0,.295,.274,.298,gown)
    ball(s*.688,2.887,.049,.201,.116,.224,white,s*.53)
    ball(s*.949,4.384,0,.178,.216,.178,skin)
    for j in range(3):ball(s*1.048,4.227-j*.087,.235,.047,.061,.055,honey)
    ball(s*1.048,3.935,.235,.092,.131,.095,white)
disc(0,3.518,0,.223,.68,skin)
ball(0,2.85,0,.609,.639,.438,gown)
ball(0,4.599,0,1.012,1.042,.928,skin,n=48)
ball(0,4.334,.894,.059,.05,.049,skin)
for s in (-1,1):
    ball(s*.266,3.272,.24,.363,.121,.139,white,s*.335)
    for j in range(6):
        ball(s*(.075+.07*j),3.118+.04*j,.433-.021*j,.043,.044,.049,ivory,n=12)
star(0,3.049,.483,.15)
ball(0,3.052,.551,.066,.09,.044,gem)
group("Princess")
for s in (-1,1):
    x=s*.393
    ball(x,4.606,.841,.246,.257,.105,white,s*.093)
    ball(x,4.624,.874,.186,.236,.109,iris)
    ball(x,4.656,.916,.14,.172,.087,ink)
    ball(x-.049,4.733,.989,.062,.069,.029,white)
    ball(x+.071,4.548,.979,.026,.033,.021,white)
    arc(lambda t:(s*(.15+.519*t),4.68+.173*sin(pi*t*.86),.934-.157*t*t),lambda t:.01+.031*sin(t*pi*.81),ink,15)
    for i in range(3):
        arc(lambda t:(s*(.525+.05*i+.121*t),4.807-.018*i+.104*t*t,.849-.036*i-.034*t),lambda t:.027-.025*t,ink,8)
group("BrightEyes")
for s in (-1,1):
    arc(lambda t:(s*(.157+.478*t),4.614-.081*sin(pi*t),.942-.179*t*t),lambda t:.01+.022*sin(pi*t),ink,14)
    for i in range(2):rod((s*.55,4.564,.818),(s*(.632+.043*i),4.50+i*.053,.787),.019,ink)
group("DreamEyes")
for s in (-1,1):
    ball(s*.571,4.301,.697,.175,.061,.065,cheek)
group("Rouge")
arc(lambda t:((t-.5)*.425,4.163-.075*sin(pi*t),.843-.018*(t-.5)**2),lambda t:.008+.042*sin(pi*t),lip,16)
group("Smile")
for s in (-1,1):star(.69*s,4.39,.696,.092)
group("Stars")
for s in (-1,1):flower(.69*s,4.39,.71,.109,white)
group("Petals")

ball(0,4.843,-.363,1.11,1.139,.941,hair,n=36)
for s in (-1,1):
    # Side part and layered waves, with fine strands following the hairline.
    for j in range(3):
        arc(lambda t:(-.068*(1-t)+s*.992*sin(t*pi*.53),5.54+.086*j-.754*t*t+.078*sin(pi*t),.59-.342*t*t-.151*j),
            lambda t:.141+.128*sin(t*pi*.911),hair,23,.85,14)
    arc(lambda t:(s*(.19+.402*t),5.011+.043*sin(pi*t)-.028*t,.858-.184*t),lambda t:.009+.021*sin(pi*t),hair,14)
group("HairCap")
for s in (-1,1):
    for j in range(6):
        def lock(t):
            a=2*pi*(t*1.56+j*.066)
            return (s*(1.014-j*j*.016+.152*sin(a)*(.33+t)),5.193-(2.629+.192*sin(j))*t,.346-.245*j+.143*cos(a)+.119*t)
        arc(lock,lambda t:.206+.033*sin(pi*t)-.231*t**8,hair,40,.93,13)
    flower(s*1.012,5.046,.713,.192,white)
group("Hair0")
for s in (-1,1):
    ball(s*1.057,5.172,-.248,.43,.478,.505,hair)
    for j in range(3):
        arc(lambda t:(s*(1.276+.193*sin(t*3.5*pi+j*2)),5.163-2.169*t,-.25+.193*cos(t*3.5*pi+j*2)),lambda t:.198-.156*t**5,hair,38)
    bow(s*1.191,5.076,.492,.287,pink)
group("Hair1")
for s in (-1,1):
    ball(s*.807,5.583,-.348,.483,.492,.597,hair)
    flower(s*.972,5.5,.296,.213,white)
    arc(lambda t:(s*(.953+.066*sin(t*3*pi)),5.142-1.47*t,.375+.041*cos(t*3*pi)),lambda t:.126*(1-t*t),hair)
group("Hair2")

def skirt(y0,y1,r0,r1,m,swag=0):
    pts=[]
    n=96
    for i in range(15):
        t=i/14
        for j in range(n):
            a=j*2*pi/n
            r=r0+(r1-r0)*sin(t*pi*.447)+.04*cos(a*16)*t
            pts.append((r*sin(a),y1+(y0-y1)*t+(.027*cos(a*16)+swag*cos(a*6))*t,r*.814*cos(a)))
    faces=[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(14) for j in range(n)]
    mesh('Cloth',pts,faces,m,True)
for i in range(3):
    r=[1.732,1.639,1.448][i]
    hem=[.337,.496,.796][i]
    skirt(hem,2.573,.503,r,white)
    skirt(hem+.131,2.599,.531,r+.049,gown,.047)
    skirt(hem+.169,2.601,.527,r+.081,veil,.047)
    skirt(hem+.245,2.616,.544,r+.09,gown,.047)
    if i==0:
        for j in range(5):
            a=(j-2)*pi/6
            arc(lambda t:(1.578*sin(a+(t-.5)*pi/6),1.552-.39*sin(pi*t),1.285*cos(a+(t-.5)*pi/6)),.027,white,20)
            for k in range(9):
                t=(k+.5)/9
                b0=a+(t-.5)*pi/6
                ball(1.626*sin(b0),1.484-.402*sin(pi*t),1.319*cos(b0),.041,.047,.041,ivory,n=10)
        for j in range(6):
            a=(j-2.5)*pi/6
            flower(1.546*sin(a),1.53,1.293*cos(a),.14,white)
    if i==1:
        skirt(1.132,2.611,.574,1.61,white,.154)
        skirt(1.246,2.657,.589,1.638,gown,.154)
        for j in range(5):
            a=(j-2)*pi/6
            star(1.467*sin(a),1.669,1.199*cos(a),.107,honey)
    if i==2:
        for j in range(7):
            a=(j-3)*pi/9
            ball(1.174*sin(a),1.897,.959*cos(a),.244,.495,.138,veil,-a*.473)
            flower(1.436*sin(a),1.445,1.181*cos(a),.099,white)
    bow(0,2.553,.507,.302,ivory if i!=1 else pink)
    group('Gown'+str(i))
for y in [5.667,5.731]:
    arc(lambda t:((t-.5)*1.624,y+.053*sin(pi*t),.832-.51*(2*t-1)**2),.039,honey)
for j in range(-3,4):
    x=j*.208
    z=.846-.735*x*x
    h=.458-abs(j)*.087
    for s in [-1,1]:
        arc(lambda t:(x+s*.126*sin(pi*t),5.765+h*t,z-.117*t),.026,honey,13)
    ball(x,5.773+h,z-.107,.059,.067,.052,white)
    ball(x,5.755+h*.513,z-.031,.07,h*.31,.058,gem if j%2==0 else rose)
    ball(x,5.699,z+.028,.046,.044,.041,ivory)
group("Tiara0")
bow(0,5.787,.857,.651,rose)
group("Tiara1")
for i in range(7):
    a=(i-3)*.409
    flower(.989*sin(a),5.472+.329*cos(a),.471+.286*cos(a),.211,[rose,white,pearl][i%3])
group("Tiara2")
# Dining room
for s in [-1,1]:disc(s*1.53,.86,1.947,.143,1.574,wood)
box((0,1.697,1.931),(4.492,.239,1.836),wood,.113)
box((0,1.843,1.931),(4.501,.132,1.894),pearl,.064)
disc(0,1.968,2.029,.883,.11,white)
disc(0,2.032,2.029,.73,.058,sky)
disc(-1.46,2.19,2.038,.232,.577,mint)
disc(-1.46,2.499,2.038,.252,.056,white)
rod((-1.439,2.332,2.055),(-1.627,2.89,2.032),.037,rose)
for i in range(3):ball(1.39+.164*i,2.104,2.08,.18,.184,.152,[rose,lime,peach][i])
group("Dining")
ball(0,0,0,.197,.054,.24,honey)
rod((.067,0,0),(.92,-.29,-.154),.035,honey)
ball(.902,-.284,-.154,.076,.065,.092,rose)
group("Spoon")
for i in range(3):disc(0,2.16+.157*i,2.038,.568,.147,peach,.052)
disc(0,2.566,2.038,.492,.071,honey)
box((0,2.623,2.038),(.266,.085,.26),pearl,.033)
group("Food0",(0,2.049,2.038))
disc(0,2.36,2.03,.544,.564,ivory,.166)
disc(0,2.604,2.03,.53,.14,pink,.045)
for i in range(6):ball(.334*sin(i*pi/3),2.764,2.03+.33*cos(i*pi/3),.122,.151,.116,rose)
group("Food1",(0,2.049,2.038))
ball(0,2.365,2.03,.62,.355,.486,peach)
for i in range(3):
    box(((i-1)*.222,2.614,2.312),(.084,.244,.095),ivory,.027,(-.759,0,-.31))
group("Food2",(0,2.049,2.038))
box((0,2.182,-1.469),(4.434,4.153,.347),wood,.173)
box((0,2.227,-1.181),(4.093,3.893,.364),lilac,.179)
box((0,.58,.768),(4.428,1.013,4.576),white,.317)
ball(0,2.73,-.976,1.36,1.054,.338,ivory)
for s in [-1,1]:
    disc(s*2.141,2.36,-1.352,.134,4.538,honey)
    star(s*2.141,4.833,-1.352,.321)
group("Bed")
box((0,1.16,1.772),(4.424,1.743,2.81),blue,.31)
box((0,2.037,.951),(4.442,.36,1.193),lilac,.168)
for i in range(7):star((i-3)*.57,1.269,3.204,.153)
group("Blanket")
export("palace")
