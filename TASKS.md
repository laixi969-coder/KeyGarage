每一阶段维护可运行版本，状态区分待做、进行中、自动测试通过、真机通过、家庭已验收。M0–M5 已有本机产物，分项状态见 QA.csv。不要让高阶 AI 或第二平台阻塞第一次试玩。

M0 工程准备。确认 Mac 版本、芯片、可用磁盘、Godot 与模板版本。创建 game/project.godot、主场景、输入映射、可写目录探测、macOS 预设、版本清单和测试入口。离线导出应用，屏幕显示一个能旋转的立体轮胎，关闭重开能恢复颜色。先验证导出链。

M1 首次可玩。落地车库、跑车、积木、语音、随便按、A 键启动、自动驾驶、真实撞击、复位、贴纸、回库和继续。家长能从 Finder 双击应用开始。通过 T01–T06、T09，交付首个试玩包。记录哪些操作需要家长指屏幕。

M2 首周。接入 week1、S/D/F/J、鼠标四种操作、虚拟键盘、分级提示和复习调度。完成回库仪式、日报、时间调节和口令。验证 T07–T13。家庭试玩记录由家长选择填写，不采集影像。

M3 完整驾驶。补齐六区、五档、双向变形、漂移与特技、自由探索、物理复位、车库装扮和角色分身。分区加载。验证 T14–T16。产出一份常规画质和低动态模式对比记录。

M4 教学扩展。补齐 26 个字母、大小写匹配、基准键、分指训练、简单单词与拼音示例，加入独立率和记忆复习。实现本地家长任务解析、审批撤销、角色回复、成长纪念卡、档案备份恢复与删除。通过 T17–T21。首版无需下载大模型即可完成以上操作。

M5 Mac 验收。运行全集测试，包括异常退出、断网、长时游玩和升级存档。打包 .app、使用说明、许可清单、校验值及测试报告。家长确认首版可用后再进入 Windows。未通过的用例逐条写复现步骤，禁止把导出成功当成儿童使用验证。

W1–W3 保留为下一平台任务，具体见 docs/09_PLATFORMS.md。后续课程、主题、AI 分开排，不因平台移植丢失。


2026-12-19 M0 · dist/mac/20261219-165355/KeyGarage.app · game 工程、store、art_src、scripts。bash scripts/build_mac.sh 4 个档案断言通过，codesign 通过。独立 --check 两次加载 1→0 保存切换，Metal M6，见 evidence/M0.png。尚未家庭测试。下一步 M1 撞墙


2026-12-19 M1 · dist/mac/20261219-165719/KeyGarage.app · game/main、world、vehicle、core/input、voice、rewards、tests/play。bash scripts/build_mac.sh 通过。20 次物理撞击重建、输入边沿和组合键、自由按、失焦清理函数、辅助保存见 evidence/M1.txt。真实输入法和家庭操作未测。下一步 M2 教学、时长与家长


2026-12-19 M2 · dist/mac/20261219-170034/KeyGarage.app · game/keyboard、core/clock、lesson、guard、parent、scripts/pin.c。bash scripts/build_mac.sh 通过，evidence/M2.txt。Mac 输入法、亲子结束体验待核。下一步 M3 六区、变形与驾驶


2026-12-19 M3 · dist/mac/20261219-170544/KeyGarage.app · tracks、garage、drive、mecha、vehicle。bash scripts/build_mac.sh 通过；evidence/M3.txt 记录 10 轮恢复、闭环、起跳、接管。视角越墙已修，复拍见 M3.png。细节穿模与低动态长期对比待测。下一步 M4 教学内容、家长与收藏


2026-12-19 M4 · dist/mac/20261219-170959/KeyGarage.app · core/plan、school、family、parent、store；bash scripts/build_mac.sh 及 tests/family 通过，含合成档案恢复、删除、跳过和到时保留，详见 evidence/M4.txt。曾发现家长对象循环引用已去除；输入法真机与可选语音待查。下一步 M5 质量、离线和打包

### 0.5.1 交接
- M0–M4 已有真实代码、分段包和本地恢复点。M5 已生成桌面应用、ZIP、测试和使用手册，处于 Mac 家庭候选，未获家庭验收。
- 优先查 TEST_REPORT 的约一秒长帧，复跑同版 M4 16 GB，验证真实输入法、长按、鼠标、应用切换与离线语音。T23 留待真实家庭场次。未开展 W1–W3。

2026-12-19 0.5.2 · M5 已构建并验证本机候选。桌面 ~/Desktop/小小车库.app，ZIP dist/mac/20261219-174418/KeyGarage-mac.zip。world.gd 复用撞击场，tests/play、tests/impacts 加重玩校验。bash scripts/build_mac.sh 和 bash scripts/smoke.sh 通过，含 87 个 PASS 和独立口令组，完成 30 分钟早期工程与最终版 90 秒实机回归。结果见 TEST_REPORT.md。待验 M4、长帧根因、真实输入法和家庭场次。Windows 尚未启动。

## 0.6.1 当前范围

- 已验证 M3 扩展。跑车重塑，四肢关节、轴杆与双向变形，独立升降井，竖环、桥面、复位与手动驾驶。摄像机 576 组视角检查通过。
- 已验证 M4 扩展。课程卡片、松开、机械口令、复习、跨日比例、家长报告、恢复码与新 ID 导入。原版合成档案可读，真实跨机仍待验。
- M5 已有桌面包与 ZIP，见 TEST_REPORT.md。M4 16 GB、物理输入法与家庭体验待验证。持续优化侧碰、斜向桥面和变形局部相交。W1–W3 尚未启动。

0.6.2 的 R62-01 至 R62-10 已复测，记录见 QA.csv 和 docs/REVIEW-0.6.2.md。童声仅有接入方案及配音清单，未内置语音包。

### 离线语音 · 0.6.3

已接入小车手童声，156 条音频合计 1.40 MB。13 组回归、Mac 图形试听和独立资源包检查已通过。见 [语音说明](docs/VOICE.md) 和 QA.csv。尚未更新桌面应用或制作安装包。

## 0.6.4 · 环岛长途和字母闯关

按已有技能点亮 26 个字母，8 关可接续。新增约 3.06 公里的连续环线，跑满一圈后换边捡星星，家长时间和区域限制仍生效。15 组回归、合成旧档与 Mac 应用验证记录见 TEST_REPORT.md、QA.csv 和 evidence/0.6.4。更新桌面入口时先验证再归档旧版。下一步观察家庭实际操作和按键迁移，不采集儿童资料。

## 0.6.5 · 边开边学

环岛、短赛道、城市、特技场与自由撞击场接入自动字母牌。16 组回归和打包应用验证见 TEST_REPORT.md、QA.csv 及 evidence/0.6.5。已修正辅助驾驶持续转向让短赛道无法出题的问题。家庭使用时继续观察语速和出题间隔。

## 0.6.6 · 摩托车、伙伴车与小组练习

车库可切换摩托车和汽车，两套外观独立保存。环岛三辆伙伴车分色带字母，城市和短赛道也有车流。每趟固定一组，通常为两三个键，每键累计找对三次。既有点亮结果和徽章保留。17 组回归及 Mac 包检查见 TEST_REPORT.md、QA.csv 和 evidence/0.6.6。实际儿童的记忆效果仍需家庭观察。

## 2026-12-20 · 0.6.7 双车变形和星光城堡

首页可进原车库或独立城堡。两个档案各有学习与日常进度。摩托车变形可逆，保留轮毂、风挡和飞翼。城堡支持搭建、换装、彩妆、用餐和就寝，两边都有连打练习。主要改动见 game/welcome.gd、palace.gd、palace_stage.gd、typing.gd、motorcycle.gd 与 art_src。执行 bash scripts/build_mac.sh、bash scripts/previous.sh、脚本驱动的 Mac 包测试和 bash scripts/clean_start.sh。修正恢复档案昵称、换房保留首次错误和室内模型穿插后，18 组回归与隔离双启动通过，见 evidence/0.6.7。未实测儿童独立输入或跨日记忆，后续优先观察无提示下的迁移与主动纠错。

## 2026-12-20 · 0.6.8 休息时选车与家长加时

原休息页没有时长解释或选车入口。welcome.gd 现在区分当日用完与提前休息，garage.gd 允许预选并保存车型，parent.gd 验证口令后可仅为当前档案加五分钟，main.gd 在休息页跨日后自动回首页。bash scripts/build_mac.sh、bash scripts/previous.sh、导出包界面与隔离启动检查通过。19 组回归见 evidence/0.6.8。跨日由测试档案模拟，未做整夜待机测试。

## 2026-12-20 · 0.6.9

完成 game/core/notes.gd、typing.gd、note_panel.gd 的场景回信、短句、拼音选字和本地复习调度。家长可看独立复习次数。验证命令为 bash scripts/build_mac.sh、bash scripts/previous.sh、bash scripts/clean_start.sh 与 bash scripts/upgrade.sh，加跑导出包图形脚本。核对档案互不串写、键盘与油门隔离、退出重开、跨日模拟、语音资源和词库。后续由家庭观察孩子会不会自己改错，以及隔天能否减少提示。
