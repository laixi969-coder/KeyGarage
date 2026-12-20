"""Create two self-contained, offline family booklets with the actual game captures."""
import base64,html,re,pathlib
root=pathlib.Path(__file__).resolve().parents[1]
css="""
*{box-sizing:border-box}html{background:#f0f5fa;color:#172e49;font-family:'PingFang SC',sans-serif;line-height:1.85}
body{margin:0 auto;max-width:930px;background:white;padding:5vw 6vw}header{color:#1c6980;font-weight:700;letter-spacing:.16em}
h1,h2{line-height:1.35}h1{font-size:2em;margin:.5em 0}h2{margin-top:2em;padding-left:.5em;border-left:.22em solid #feb62a}
img{display:block;width:100%;border-radius:1.1em;margin:1.3em 0}li{margin-bottom:.6em}ol,ul{padding-left:1.35em}
td,th{padding:.6em;text-align:left;border-bottom:1px solid #d6dfec}td:first-child{min-width:8em}th{color:white;background:#1e405f}
table{border-collapse:collapse;width:100%}code{overflow-wrap:anywhere;background:#edf3fa}strong{color:#096581}
@media print{body{padding:0}html{background:white;font-size:11pt}img{max-height:12cm;object-fit:contain}li,tr,img{break-inside:avoid}h2{break-after:avoid}}
"""
for title,kid,shots in [('儿童第一次玩',True,{}),('家庭使用手册',False,{'## 第一次打开':'adult0','## 课程与报告':'adult1'})]:
    parts=['<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>小小车库 · '+title+'</title><style>'+css+('body{font-size:23px}' if kid else 'body{font-size:18px}')+'</style><body><header>KEYGARAGE　/　'+title+'</header>']
    block=''
    def image(name):
        pic=(root/'evidence'/(name+'.png')).read_bytes()
        return '<img alt="'+name+'" src="data:image/png;base64,'+base64.b64encode(pic).decode()+'">'
    for line in (root/'docs'/(title+'.md')).read_text().splitlines()+['']:
        tag='ol' if re.match(r'^\d+\. ',line) else 'ul' if line.startswith('- ') else 'table' if line.startswith('|') else ''
        fresh=tag!=block
        if fresh:
            if block:parts.append('</'+block+'>')
            if tag:parts.append('<'+tag+'>')
            block=tag
        if not line:continue
        if line.startswith('!['):
            parts.append(image(str(pathlib.Path(line.split('(')[-1][:-1]).relative_to('../evidence').with_suffix(''))))
            continue
        content=html.escape(line)
        content=re.sub(r'\*\*(.*?)\*\*',r'<strong>\1</strong>',content)
        content=re.sub(r'`(.*?)`',r'<code>\1</code>',content)
        if tag=='table':
            if line.startswith('|---'):continue
            cell='th' if fresh else 'td'
            parts.append('<tr>'+''.join(f'<{cell}>{v}</{cell}>' for v in content[1:-1].split('|'))+'</tr>')
        else:
            item='li' if tag else 'h2' if line.startswith('##') else 'h1' if line.startswith('#') else 'p'
            content=re.sub(r'^(?:#+ |\d+\. |- )','',content)
            parts.append(f'<{item}>{content}</{item}>')
        if line in shots:parts.append(image(shots[line]))
    parts.append('</body></html>')
    (root/'docs'/(title+'.html')).write_text('\n'.join(parts))
