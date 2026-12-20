"""Summarize equal-duration sampling windows without inventing a global percentile."""
import csv,sys
from pathlib import Path
rows=list(csv.DictReader(Path(sys.argv[1]).open()))
assert rows and all(float(x['elapsed'])>0 and int(x['frame_count'])>0 for x in rows)
print('|区域|段数|均帧 FPS|最慢段 FPS|各段 P95 最大值 ms|')
print('|---|---:|---:|---:|---:|')
for k in dict.fromkeys(x['scene'] for x in rows):
    batch=[x for x in rows if x['scene']==k]
    fps=sum(int(x["frame_count"]) for x in batch)/sum(int(x["frame_count"])/float(x['fps']) for x in batch)
    print(f"|{k}|{len(batch)}|{fps:.2f}|{min(float(x['fps']) for x in batch):.2f}|{max(float(x['p95_ms']) for x in batch):.2f}|")
rss=[int(x['rss_kib'])/1024 for x in rows]
idx=min(len(rows)-1,5)
print(f"\n实测 {rows[-1]['elapsed']} 秒，共 {sum(int(x['frame_count']) for x in rows)} 帧。每段末 RSS 抽样最大 {max(rss):.1f} MiB，{rows[idx]['elapsed']} 秒时 {rss[idx]:.1f} MiB，最后 {rss[-1]:.1f} MiB，变化 {rss[-1]-rss[idx]:+.1f} MiB。")
if "max_ms" in rows[0]:
    last=max(rows,key=lambda x:float(x['max_ms']))
    print(f"\n最长帧 {last['max_ms']} ms，位于 {last['scene']} 段第 {last['worst_frame']} 帧。区域创建调用最高 {max(float(x['load_ms']) for x in rows):.2f} ms。")
