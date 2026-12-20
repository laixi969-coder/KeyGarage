"""An offline inspection page. Embeds unedited Godot viewport captures from both builds."""
import base64
from pathlib import Path
import json
import subprocess

root=Path(__file__).resolve().parents[1]
areas=[
    ("home","超级车库","观察前灯、双白条、轮拱和玻璃反光。新版白条贴合车身，轮胎增加胎纹。"),
    ("track","极速赛道","门架按弯道位置调整。小地图显示车头方向、领航车和零件。"),
    ("city","探索城市","街角增加窗格、遮阳棚和行道树。小地图的红线是起点身后的桥。"),
    ("ask","疯狂撞击场","积木改为圆角拼装块。场边有工厂管线，找键时仍可直接跳过。"),
    ("stunt","极限特技场","沿中央跳台进入竖直环道。进入后由磁力导向接管，镜头保持水平。"),
    ("base","机械变形基地","独立升降井、检修臂和脚下标记。头部、臂甲、关节和车轮随姿态一起调整。")
]
def photo(key,old=False):
    path='evidence/'+key+'.png'
    blob=subprocess.check_output(['git','show','mac-0.5.2:'+path],cwd=root) if old else (root/path).read_bytes()
    assert blob[:8]==b'\x89PNG\r\n\x1a\n'
    return 'data:image/png;base64,'+base64.b64encode(blob).decode()
sets=[dict(title=t,detail=d,old=photo(k,True),current=photo(k)) for k,t,d in areas]
poses=[dict(label=str(i)+'%',image=photo('pose'+str(i))) for i in [0,10,22,37,48,58,73,87,100]]
extras=[
    ('occlusion-060','0.6.0 · 侧面被立柱遮挡'),('occlusion-061','0.6.1 · 同角度复查'),('arm-060','0.6.0 · 检修臂挡住机身'),('arm-061','0.6.1 · 检修臂随视角降下'),('bridge','双坡桥面'),('loop','过环倒挂'),('slide','L5 漂移'),('pose101','机械侧视'),
    ('lessons','练习室'),('cards','单词卡片'),('assembly','口令变形'),('subjects','家长课程设置')]
gallery=''.join('<figure><img loading="lazy" src="'+photo(k)+'" alt="'+name+'"><figcaption>'+name+'</figcaption></figure>' for k,name in extras)
page="""<!doctype html><html lang="zh-CN"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>小小车库 · 实机画面对照</title>
<style>
*{box-sizing:border-box}body{background:#0c1e34;color:#f7f4eb;font:17px/1.7 "PingFang SC",sans-serif;margin:0}main{width:min(1050px,93%);margin:auto;padding:44px 0 70px}
header{color:#80e8ee;font-weight:700;letter-spacing:.17em}h1,h2{line-height:1.3;margin:12px 0}h1{font-size:clamp(28px,5vw,51px)}h2{margin-top:52px}p{color:#c1d7eb}
button{background:#203954;color:#f0f5ff;padding:12px 17px;font-size:16px;font-weight:600;border:0;border-radius:14px;cursor:pointer}button[aria-pressed=true]{background:#ffd355;color:#19263a}
nav{display:flex;gap:8px;flex-wrap:wrap;margin:22px 0 14px}img{width:100%;display:block;border-radius:18px}section{position:relative}
#left{position:absolute;inset:0;clip-path:inset(0 50% 0 0)}#rule{position:absolute;top:0;bottom:0;left:50%;border-left:3px solid #ffd355}label{display:flex;align-items:center;justify-content:space-between;gap:16px;color:#ffda6d;white-space:nowrap;margin-top:12px;font-weight:600}input{flex:auto;min-width:0;accent-color:#ffd24a;cursor:ew-resize;height:36px}
aside{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(385px,100%),1fr));gap:22px}figure{margin:0}figcaption{padding-top:7px;font-weight:600;color:#bee2ed}button:focus-visible,input:focus-visible{outline:3px solid #64eded}
</style><main><header>KEYGARAGE　·　MAC 0.6.1</header>
<h1>小小车库，六区实机对照</h1><p>点选区域，再拖动分界线。左边是 0.5.2，右边是 0.6.1。两侧均为 Godot 实际运行截图，个别区域的取景和车辆位置有所变化。</p>
<nav id="zones" aria-label="选择区域"></nav>
<section><img id="right" alt="新版"><img id="left" alt="旧版"><div id="rule"></div></section>
<label>0.5.2<input id="cut" type="range" aria-label="显示旧版的比例" min="0" max="100" value="34">0.6.1</label>
<p id="note"></p><h2>一步步看变形</h2><p>拖动滑块检查九个实拍姿态。百分比表示变形进度。</p>
<img id="robot" alt="变形姿态"><label>跑车<input id="scrub" aria-label="选择变形姿态" type="range" min="0" max="8" value="5"><output id="pct"></output></label>
<h2>驾驶、练习与家长空间</h2><p>使用隔离测试档。画面中的记录只用于检查功能。</p><aside>EXTRA</aside></main>
<script>
const zones=SETS, poses=POSES, $=id=>document.getElementById(id);
function show(i){let z=zones[i];$('right').src=z.current;$('left').src=z.old;$('note').textContent=z.detail;
[...$('zones').children].forEach((b,j)=>b.setAttribute('aria-pressed',i===j))}
zones.forEach((z,i)=>{let b=document.createElement('button');b.textContent=z.title;b.onclick=()=>show(i);$('zones').append(b)});
function split(){let cut=Number($('cut').value);$('left').style.clipPath='inset(0 '+(100-cut)+'% 0 0)';$('rule').style.left=cut+'%'}
function pose(){let p=poses[Number($('scrub').value)];$('robot').src=p.image;$('pct').textContent=p.label}
$('cut').oninput=split;$('scrub').oninput=pose;show(0);split();pose();
</script></html>"""
page=page.replace('EXTRA',gallery).replace('SETS, poses=POSES',json.dumps(sets,ensure_ascii=False)+', poses='+json.dumps(poses))
(root/'docs/实机画面对照.html').write_text(page)
print('Embedded',len(sets)*2+len(poses)+len(extras),'original screenshots')
