# 素材与依赖 · 0.6.1

运行资产的源路径、版本、SHA-256、状态与成本见 [data/assets.csv](data/assets.csv)。[game/data/content.json](game/data/content.json) 是构建期生成的主题清单。哈希对应导入前的工程文件。开发期间未购买素材、未使用计费 API、未订阅服务。

|来源|用途及授权处理|
|---|---|
|项目自制|art_src/forge.py、comet.py、hangar.py、mecha.py、rally.py、stage.py 在 Blender 生成八个 GLB。图标、分区图形、车库、城市、赛道、积木、车辆姿态、合成短音与引擎声为本项目制作。无下载的商业角色和素材。未将自制资产另行授权给第三方。|
|项目原始资料|week1.json 由用户提供，保留原文。开发用 fixtures、schema、QA 与规格不作为运行数据。|
|[Godot 4.5.1](https://github.com/godotengine/godot-builds/releases/tag/4.5.1-stable)|MIT，引擎及第三方著作权和许可由本机 Engine API 导出至 [Godot-COPYRIGHT.txt](game/assets/Godot-COPYRIGHT.txt)，随应用放入 Contents/Resources。校验文件 scripts/godot.sha512。|
|[Blender 4.0.1](https://www.blender.org/)|本机已有的 GPL 建模工具，仅开发时使用。不打包 Blender。|
|Apple macOS 系统组件|运行时调用系统 PingFang 等字体、TTS 和 CommonCrypto。未提取、分发系统字体或语音。KeyLock 是 scripts/pin.c 的本地构建。|
|开发工具|本机 Git、Python 3、Clang、系统 codesign、ditto、shasum 和本机 FFmpeg（仅录屏转码），不随应用分发。|

本次交付为家庭本地测试，未进行开发者证书签名、公证或公开发布。
