"""Build an asset manifest from the actual offline payload."""
from pathlib import Path
import csv,json,hashlib,re
root=Path(__file__).resolve().parent.parent
game=root/"game"
version=re.search(r'config/version="([^"]+)"',(game/"project.godot").read_text())[1]
assets=[
("spoon","assets/comet/palace.glb"),("castle_scene","palace_stage.gd"),("palace_play","palace_play.gd"),("lookbook","lookbook.gd"),("theatre","theatre.gd"),("gowns","core/gowns.gd"),("hair_mask","assets/comet/hair.svg"),("companions","assets/comet/convoy.glb"),
("car_comet","assets/comet/comet.glb"),("motorcycle","assets/comet/moto.glb"),("rider","motorcycle.gd"),("wheels","assets/comet/wheel.glb"),
("garage","assets/comet/hangar.glb"),("rally","assets/comet/rally.glb"),
("launch","assets/comet/launch.glb"),("arm","assets/comet/service.glb"),
("abs_block","assets/comet/snap.glb"),("districts","landmarks.gd"),
("map","minimap.gd"),("route_chart","route_chart.gd"),("canyon","canyon.gd"),("cards","school.gd"),("vocabulary","core/vocabulary.gd"),("robot","assets/comet/mecha.glb"),("icon","assets/icon.svg"),("zones","zone_badge.gd"),
("block_set","world.gd"),("circuit","tracks.gd"),("scenery","detail.gd"),
("showroom","display.gd"),("surface_finishes","finish.gd"),("transform","vehicle.gd"),("audio","core/voice.gd"),("week","data/week1.json"),
("keyboard","keyboard.gd"),("panel","ui.gd")]
for name in ("solar","viper","sisters","violet","gown_tide","gown_garden","gown_sky","gown_waltz","salon","rooms","garden","riviera","chateau","furniture","treats","wayside"):
    assets.append((name,"assets/comet/"+name+".png"))
for name in ("costume","exhaust","canyon","ocean","riviera","studio","asphalt","polished","prop","wayside"):
    assets.append((name+"_shader",name+".gdshader"))
assets.append(("driver_lines","data/voice.json"))
assets.extend([("stage_map","rally.gd"),("road_letters","road_letters.gd"),("traffic","traffic.gd"),("coast","coast.gd"),("road_challenge","road_challenge.gd"),("chase","chase.gd"),("lead","lead.gd"),("island","island.gd"),("letters","core/lesson.gd")])
lines=json.loads((game/"data/voice.json").read_text())
assert len(lines)==len(set(lines.values())), "Each cue must have one unique recording"
assert all("找一找 "+key in lines for key in "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
assert set(lines.values())=={p.stem for p in (game/"assets/driver").glob("*.mp3")}
for clip in sorted(lines.values()):
    assert re.fullmatch("[a-z][a-z_0-9]*",clip)
    assets.append(("driver_"+clip,"assets/driver/"+clip+".mp3"))
assert len(assets)==len(set(k for k,_ in assets)), "Asset IDs must be unique"
inventory=[]
with (root/"data/assets.csv").open("w") as out:
    writer=csv.writer(out,lineterminator="\n")
    writer.writerow("id,type,source,license,author,version,cost,sha256,status".split(","))
    for key,asset in assets:
        path=game/asset
        digest=hashlib.sha256(path.read_bytes()).hexdigest()
        inventory.append(dict(id=key,source=asset,sha256=digest))
        origin="project-supplied" if key=="week" else "project-original"
        if path.suffix==".png":origin="project-ai-art"
        if path.suffix==".mp3":origin="project-ai-voice"
        writer.writerow((key,path.suffix[1:],"game/"+asset,origin,"KeyGarage",version,0,digest,"included"))
    writer.writerow(("voice_fallback","system-tts","macOS","system-only","Apple","host",0,"","runtime-only"))
(game/"data/content.json").write_text(json.dumps(dict(theme="comet",version=1,assets=inventory),indent=2)+"\n")
