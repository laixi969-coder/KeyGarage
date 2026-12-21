# 素材与依赖 · 0.6.11

运行资产的源路径、版本、SHA-256、状态与成本见 [data/assets.csv](data/assets.csv)。[game/data/content.json](game/data/content.json) 是构建期生成的主题清单。哈希对应导入前的工程文件。开发期间未购买素材、未使用计费 API、未订阅服务。

|来源|用途及授权处理|
|---|---|
|项目自制|art_src/forge.py、comet.py、hangar.py、mecha.py、rally.py、stage.py、moto.py、palace.py、convoy.py 在 Blender 生成十一个 GLB，包括载具、机甲、头盔车手、展厅和餐勺。伙伴车共用车轮，另有越野车和露营车身。图标、发型遮罩 hair.svg、分区图形、车库、城市、赛道、积木、车辆姿态、合成短音与引擎声为本项目制作。无下载的商业角色和素材。未将自制资产另行授权给第三方。|
|项目生成插画|使用内置图像生成工具制作十六张 PNG。solar、viper 保留为造型参考。首页与图鉴通过 display.gd 渲染。车库、改装、驾驶和变形都渲染同一台三维载具，sisters、violet 用于角色与睡衣，gown_tide、gown_garden、gown_sky、gown_waltz 用于八套新礼服（见[生成记录](art_src/gowns.md)），garden、salon、rooms 用于庭院与房间，riviera 用于海岸天空。chateau、furniture、treats、wayside 分别提供建筑部件、家具、食物与小物件、沿途树木与地标。随游戏离线加载。参考文件未随包分发。|
|项目原始资料|week1.json 由用户提供，保留原文。开发用 fixtures、schema、QA 与规格不作为运行数据。|
|[Godot 4.5.1](https://github.com/godotengine/godot-builds/releases/tag/4.5.1-stable)|MIT，引擎及第三方著作权和许可由本机 Engine API 导出至 [Godot-COPYRIGHT.txt](game/assets/Godot-COPYRIGHT.txt)，随应用放入 Contents/Resources。校验文件 scripts/godot.sha512。|
|[Blender 4.0.1](https://www.blender.org/)|本机已有的 GPL 建模工具，仅开发时使用。不打包 Blender。|
|[Qwen3-TTS VoiceDesign](https://huggingface.co/Qwen/Qwen3-TTS-12Hz-1.7B-VoiceDesign) · [MLX 4-bit](https://huggingface.co/mlx-community/Qwen3-TTS-12Hz-1.7B-VoiceDesign-4bit)|模型 Apache-2.0。量化版本 5c390979e4b93af5f2932f90742ca99c7dd04687。使用 mlx-audio 0.6.12 在本机制作原创角色的 284 条语音，游戏仅分发合成的 MP3。无真人录音、模型或推理依赖。|
|Apple macOS 系统组件|运行时调用系统 PingFang 等字体、TTS 和 CommonCrypto。未提取、分发系统字体或语音。KeyLock 是 scripts/pin.c 的本地构建。|
|开发工具|本机 Git、Python 3、Clang、系统 codesign、ditto、shasum 和本机 FFmpeg（录屏和语音转码），不随应用分发。|

本次交付为家庭本地测试，未进行开发者证书签名、公证或公开发布。
