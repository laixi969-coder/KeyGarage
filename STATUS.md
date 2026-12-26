以下按时间保留历史记录，最新状态见末尾。

交接版本 1.1。已完成需求规格、规则、首周种子、数据模型及验收设计。M0–M5 待开发，W1–W3 已规划。没有已验证的可执行版本。下一步先在 Mac 上检查开发工具与可写目录，完成 M0。

每次更新保留日期、里程碑、变更文件、实跑命令、通过项、失败项、未测项、下一步和阻塞原因。不要写入儿童身份或家庭对话原文。发布前交付构建版本、应用路径、测试表、许可清单、备份恢复说明和已知限制。

技术核对入口：[macOS 导出](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_macos.html) · [用户数据路径](https://docs.godotengine.org/en/stable/tutorials/io/data_paths.html) · [命令行构建](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html)


2026-12-19 M0 · dist/mac/20261219-165355/KeyGarage.app · game 工程、store、art_src、scripts。bash scripts/build_mac.sh 4 个档案断言通过，codesign 通过。独立 --check 两次加载 1→0 保存切换，Metal M6，见 evidence/M0.png。尚未家庭测试。下一步 M1 撞墙


2026-12-19 M1 · dist/mac/20261219-165719/KeyGarage.app · game/main、world、vehicle、core/input、voice、rewards、tests/play。bash scripts/build_mac.sh 通过。20 次物理撞击重建、输入边沿和组合键、自由按、失焦清理函数、辅助保存见 evidence/M1.txt。真实输入法和家庭操作未测。下一步 M2 教学、时长与家长


2026-12-19 M2 · dist/mac/20261219-170034/KeyGarage.app · game/keyboard、core/clock、lesson、guard、parent、scripts/pin.c。bash scripts/build_mac.sh 通过，evidence/M2.txt。Mac 输入法、亲子结束体验待核。下一步 M3 六区、变形与驾驶


2026-12-19 M3 · dist/mac/20261219-170544/KeyGarage.app · tracks、garage、drive、mecha、vehicle。bash scripts/build_mac.sh 通过；evidence/M3.txt 记录 10 轮恢复、闭环、起跳、接管。视角越墙已修，复拍见 M3.png。细节穿模与低动态长期对比待测。下一步 M4 教学内容、家长与收藏


2026-12-19 M4 · dist/mac/20261219-170959/KeyGarage.app · core/plan、school、family、parent、store；bash scripts/build_mac.sh 及 tests/family 通过，含合成档案恢复、删除、跳过和到时保留，详见 evidence/M4.txt。曾发现家长对象循环引用已去除；输入法真机与可选语音待查。下一步 M5 质量、离线和打包

M5 进行中。M4 截图驱动修复了场景选择按钮参数错误。新增 tests/navigation.gd 用 root.push_input 从首页逐个打开区域，已过。启动合成档案压力测试 game/tests/soak.gd，Mac 本地时间 17:10:10 开始，目标 17:40:10，日志 .tools/soak1440；检查外部 PID 前先核对命令。M4 导出的应用不含上述修复，请走最新构建。桌面尚未交付。

2026-12-19 17:28 M5 候选已交付。桌面 ~/Desktop/小小车库.app，工程 dist/mac/20261219-172425/。0.5.1 签名、ZIP、LaunchServices、离线、异常终止恢复均通过。证据见 evidence/。尚待长测结束，后续仍须 M4 和家庭实测。

2026-12-19 0.5.2 · M5 已构建并验证本机候选。桌面 ~/Desktop/小小车库.app，ZIP dist/mac/20261219-174418/KeyGarage-mac.zip。world.gd 复用撞击场，tests/play、tests/impacts 加重玩校验。bash scripts/build_mac.sh 和 bash scripts/smoke.sh 通过，含 87 个 PASS 和独立口令组，完成 30 分钟早期工程与最终版 90 秒实机回归。结果见 TEST_REPORT.md。待验 M4、长帧根因、真实输入法和家庭场次。Windows 尚未启动。

## 0.6 开发中
从 mac-0.5.2 本地恢复点推进。已提交车身、关节、舞台、驾驶两步。bash scripts/test.sh 与 game/tests/handling.gd 已跑通，图形复查正在进行。实际运行包暂保留 0.5.2，待课程、家长和出包回归后更新。切场瞬间车辆弹离源于 StaticBody3D 先入树后定位，现已在入树前定位。

## 0.6.0 Mac 已安装，长测中

- 2026-12-19 18:20 本机安装。可运行包 dist/mac/20261219-181830/小小车库.app 与桌面小小车库.app 已比对。旧桌面版保留在桌面小小车库-备份-20261219-182030-93906.app。
- 4f1ff11、15c29cd、后续课程和家长提交。共用网格减少重复创建。重排耳罩建模次序，修复隐藏在末帧的中段悬空。101 姿态边界、双速环道、桥、漂移、按下与释放、复习、恢复码、导入与 0.5.2 序列化样本通过。已完成应用导出、离线运行、合成进程崩溃与恢复、20 次撞墙。
- 18:21:44 经 LaunchServices 使用同一桌面包启动隔离外部测试。脚本 scripts/desktop_run.sh 1800，输出 evidence/desktop-1800.*。较早一次直接从工程读取测试脚本等待系统文件访问，该测试进程在采样前终止。改为在系统临时目录运行同一个自有脚本，无需更改权限。首段第 1 帧间隔 687.08 ms，场景构建 11.84 ms。后续对照 scripts/frame_probe.sh。未验证 M4 或真实家庭学习。

## 0.6.1 · 2026-12-19 桌面交付

0.6.0 长测结束。桌面应用 1800.01 秒、107897 帧，表格与不可归因首帧见 TEST_REPORT.md。随后在录屏中看到侧转时整屏被夹具挡住，新增整圈图形检查。修改 game/world.gd 取景与检修臂避让。0.6.1 位于桌面和 dist/mac/20261219-185430，0.6.0 桌面备份移到 dist/mac/20261219-181830/桌面备份.app。验过原始 0.5.2 桌面备份与原构建相同。

执行 bash scripts/build_mac.sh、bash scripts/clean_start.sh、bash scripts/smoke.sh、bash scripts/install_local.sh。构建测试 11 组、122 行 PASS 和独立口令布尔检查。临时 HOME 普通启动、阻止第二实例、重启持久化通过。ZIP 解压后的签名和应用逐文件比对通过。实际导出程序运行 tests/orbit.gd，默认外观 576 组，遮挡嫌疑由 21 组降至 0。录屏二次抽帧复核了还原与侧视。余项按 NEXT_ACTION.md 和 BUGS.md 推进。

0.6.1 同机桌面复测 120.01 秒，7197 帧，最长间隔 41.48 ms。验证命令 python3 scripts/verify_delivery.py dist/mac/20261219-185430，详见 evidence/delivery.txt。

## 0.6.2 源码状态

十项修复已经过 12 组回归，普通 Mac 模式验证 12 个步骤。详见 docs/REVIEW-0.6.2.md 和 evidence/0.6.2。安装与分发暂停，保留此前安装版本。

## 0.6.3 · 2026-12-20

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

## 2026-12-20 · 0.6.9 打字电台与魔法纸条

开车与城堡都能用回车接一题，按需切换记忆打字、英文短句和中文拼音词句。环岛自动巡航，城堡完成当前活动。每个档案按本地日历单独复习。20 组回归、8 组 Mac 图形测试、108 项整套输入与重载、0.6.8 双档升级和 0.5.2 读取验证通过。见 evidence/0.6.9。跨日为模拟，儿童表现未测。

## 0.6.10 · 2026-12-20

车辆、变形、临海展厅、岛上景物和伙伴车更新。城堡用分层建筑、服装、家具和餐点图集。驾驶接到任务会停车等待正确输入。游戏逻辑见 game/road_letters.gd、typing.gd、garage.gd，场景入口见 palace_stage.gd、island.gd、traffic.gd。Mac 构建、回归和迁移结果见 TEST_REPORT.md 与 evidence/0.6.10。继续关注长时间运行、家庭实玩和另一台 Mac 的首启。

## 0.6.11 · 2026-12-20

首页和图鉴直接显示游戏模型。从城堡档案回到首页时，选车入口展示出厂套装，进入车库后恢复所选车手的搭配。车库、试装、驾驶、变形和重开统一使用 vehicle.gd 与 motorcycle.gd，外观由 finish.gd、studio.gdshader 和 art_src 中的分件模型提供。新增两条长路、邮戳、城堡重搭和活动。驾驶与城堡可以自动发来打字任务。构建与验证见 TEST_REPORT.md，证据在 evidence/0.6.11。仍需不同 Mac 与长期家庭使用验证。

## 第五阶段开发包复查 · 2026-12-21

车辆、变形和 11 套礼服已完成开发验证。双档兼容、家长设置、教学断点和加时已修复，见 [风险排序及证据](docs/REVIEW-stage5.md)。桌面仍为原 0.6.11。曾观测到的变形回库长帧未定位，需保留跟踪。未完成异机、家庭长期体验和安装验收。

## 双向超车开发包 · 2026-12-21

新包在 `dist/mac/20261221-060817/小小车库.app`，附 ZIP 和 18 秒静音试玩录像。桌面入口仍是旧版。改动在 game/traffic.gd、coast.gd、road_letters.gd。两种车都可以超过前方车辆，后车可以追上并超前。运行 bash scripts/build_mac.sh、bash scripts/previous.sh、导出程序图形回归与 bash scripts/clean_start.sh。22 组回归及结果见 TEST_REPORT.md 和 evidence/passing。解压副本的重启测试发生一次退出崩溃，原档及另三组双启动复测未复现。未安装，未做家庭与异机验收。

## 2026-12-26 · 0.6.14 重玩体验试玩包

- 可运行目录为 `dist/mac/20261226-040105/小小车库.app`，同目录保留 ZIP、校验文件和测试输出。未安装、未推送。桌面 0.6.13 保持原样。两个版本正常打开时共用本地档案。
- 三条长路新增伙伴追逐赛、跑车冲门和摩托绕旗。实现见 game/garage.gd、coast.gd、road_challenge.gd、chase.gd、island.gd。城堡新增小兔茶会和星灯回声，见 palace.gd、palace_play.gd。试玩成绩不写入学习证据。升级无需新档案字段。
- drive.gd、world.gd、tracks.gd 修正进出车位、越界复位、桥下通道及跳台侧切。另修停车松键与分区提示、等待播报的计时、变形进度灯、灯会入口。普通观光和集章规则保留。第一轮完整回归发现换道前写入新车道会破坏车流间距，改为先按原车道算让行，再应用位移。二次构建的 25 组全部通过。
- 车库和城堡的复测命令、证据和限制见 [本次验证](evidence/replay-0614/README.md) 及 QA.csv。
- 后续优先修学习最后三分钟的返回与开题、跨入口重复答题首错、家长设置草稿及地图键盘导航。再测实际家庭是否愿意换玩法回访。没有实测目标 M4、真实输入源或多日家庭反馈。

## 2026-12-26 · 0.6.15 车库与城堡

- 本机构建在 dist/mac/20261226-043144。保留桌面版。男孩入口沿用三个长途地图，增加汽车和摩托领跑、赛段地图与分车型奖章。女孩入口沿用城堡、试衣间和小兔工坊，增加三页搭配、找缺的点心和自己编灯。修改集中于 game/lead.gd、chase.gd、coast.gd、garage.gd、minimap.gd、lookbook.gd、palace.gd、palace_stage.gd、palace_play.gd 及 core/store.gd。
- game/main.gd、school.gd、parent.gd 等修正地图选路、最后三分钟返回、重选题目首错及家长草稿。scripts/build_mac.sh 内运行的 29 组回归通过。导出验证及合成双档升级见[实测记录](evidence/replay-0615/README.md)、TEST_REPORT.md、QA.csv。命令行启动仍可见沙盒扩展警告。没有安装、发布或改变家庭数据。
- 下一步最值得验证的是孩子玩过三条路以后是否愿意自主换车重来，以及会不会用已收藏的搭配和自编灯序回访。上述问题尚无真实家庭记录。目标 M4、实体输入源和异机启动待测。

## 2026-12-26 · 0.6.16 落日峡谷与花园剧场

- [可玩路径、画面和复测命令](evidence/replay-0616/README.md)。构建在 dist/mac/20261226-045427。仍从男孩的小小车库、女孩的星光城堡进入。未替换桌面程序、安装、推送或发布。
- game/drive.gd、coast.gd、garage.gd、route_chart.gd、canyon.gd 及相关着色器加入长途技巧、峡谷立交和四路选站。game/theatre.gd、palace.gd、core/store.gd 接入三幕剧、戏服、未完成任务的起点与方向。修正峡谷下层遮路、桥柱悬空和浅色按钮聚焦时的文字对比度。
- bash scripts/build_mac.sh 内的 32 组回归通过。bash evidence/replay-0616/replay.sh 使用解压应用跑图形、起点、档案及双版本操控对照。bash evidence/replay-0616/record.sh 生成 46.87 秒无声演示。详细参数与限制见 TEST_REPORT.md 和 QA.csv。
- macOS 命令行启动仍有沙盒扩展警告。只用隔离合成档案，未测 M4、异机、实体输入源或真实家庭连续游玩。下一步观察孩子是否主动换车型或反向探路，以及是否改编上一次演完的剧本。

## 2026-12-26 · 0.6.17 对抗审查与本机升级

- 继续原车库和城堡。修复追逐赛急刹换边、城堡提示记录和搭配草稿、同一题跨入口重复结算、到时残留控件、听音替代入口、备份轮换及任务站点校验。改动涉及 game/chase.gd、main.gd、school.gd、palace.gd、lookbook.gd、road_letters.gd 以及 core 下的 clock、lesson、store。
- 构建目录 dist/mac/20261226-051539。源码与解压包各通过 33 组回归。隔离启动、合成双档升级及复测命令见 [0.6.17 审查](evidence/review-0617/README.md)。本轮授权提交、推送 main 后替换桌面应用，使用 scripts/install_local.sh 保存旧版。
- 首次并发图形检查发生一次中途退出，单独复测未复现。命令行仍会出现系统沙盒扩展警告。继续观察退出时的资源回收，M4、实体输入法与多日家庭反馈尚待验证。
