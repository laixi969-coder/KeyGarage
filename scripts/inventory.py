"""Build an asset manifest from the actual offline payload."""
from pathlib import Path
import csv,json,hashlib,re
root=Path(__file__).resolve().parent.parent
game=root/"game"
version=re.search(r'config/version="([^"]+)"',(game/"project.godot").read_text())[1]
assets=[
("car_comet","assets/comet/comet.glb"),("wheels","assets/comet/wheel.glb"),
("garage","assets/comet/hangar.glb"),("rally","assets/comet/rally.glb"),
("launch","assets/comet/launch.glb"),("arm","assets/comet/service.glb"),
("abs_block","assets/comet/snap.glb"),("districts","landmarks.gd"),
("map","minimap.gd"),("cards","school.gd"),("robot","assets/comet/mecha.glb"),("icon","assets/icon.svg"),("zones","zone_badge.gd"),
("block_set","world.gd"),("circuit","tracks.gd"),("scenery","detail.gd"),
("transform","vehicle.gd"),("audio","core/voice.gd"),("week","data/week1.json"),
("keyboard","keyboard.gd"),("panel","ui.gd")]
inventory=[]
with (root/"data/assets.csv").open("w") as out:
    writer=csv.writer(out,lineterminator="\n")
    writer.writerow("id,type,source,license,author,version,cost,sha256,status".split(","))
    for key,asset in assets:
        path=game/asset
        digest=hashlib.sha256(path.read_bytes()).hexdigest()
        inventory.append(dict(id=key,source=asset,sha256=digest))
        writer.writerow((key,path.suffix[1:],"game/"+asset,"project-original" if key!="week" else "project-supplied","KeyGarage",version,0,digest,"included"))
    writer.writerow(("voice_find_key","system-tts","macOS","system-only","Apple","host",0,"","runtime-only"))
(game/"data/content.json").write_text(json.dumps(dict(theme="comet",version=1,assets=inventory),indent=2)+"\n")
