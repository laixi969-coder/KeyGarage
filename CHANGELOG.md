## 0.6.11

车库、改装、行驶和变形使用同一辆车。新建两套分件式机甲和头盔，改装支持变形预览，图鉴渲染当前车辆。新增雪山邮路、星夜花城、分站邮戳、小花房、找小兔和灯会。道路与城堡在适当时机会自动发来打字任务。城堡九步完工后可以重搭。修正旧车漆计价、套件重置、换装和跨日出题。

## 0.6.2

保护车手存档，支持保存失败重试和坏档切换。提前休息立即生效。优化自动存档，修正跳过、重复出题和听音评分。详见[复核报告](docs/REVIEW-0.6.2.md)。



2026-12-19 M0 · dist/mac/20261219-165355/KeyGarage.app · game 工程、store、art_src、scripts。bash scripts/build_mac.sh 4 个档案断言通过，codesign 通过。独立 --check 两次加载 1→0 保存切换，Metal M6，见 evidence/M0.png。尚未家庭测试。下一步 M1 撞墙


2026-12-19 M1 · dist/mac/20261219-165719/KeyGarage.app · game/main、world、vehicle、core/input、voice、rewards、tests/play。bash scripts/build_mac.sh 通过。20 次物理撞击重建、输入边沿和组合键、自由按、失焦清理函数、辅助保存见 evidence/M1.txt。真实输入法和家庭操作未测。下一步 M2 教学、时长与家长


2026-12-19 M2 · dist/mac/20261219-170034/KeyGarage.app · game/keyboard、core/clock、lesson、guard、parent、scripts/pin.c。bash scripts/build_mac.sh 通过，evidence/M2.txt。Mac 输入法、亲子结束体验待核。下一步 M3 六区、变形与驾驶


2026-12-19 M3 · dist/mac/20261219-170544/KeyGarage.app · tracks、garage、drive、mecha、vehicle。bash scripts/build_mac.sh 通过；evidence/M3.txt 记录 10 轮恢复、闭环、起跳、接管。视角越墙已修，复拍见 M3.png。细节穿模与低动态长期对比待测。下一步 M4 教学内容、家长与收藏


2026-12-19 M4 · dist/mac/20261219-170959/KeyGarage.app · core/plan、school、family、parent、store；bash scripts/build_mac.sh 及 tests/family 通过，含合成档案恢复、删除、跳过和到时保留，详见 evidence/M4.txt。曾发现家长对象循环引用已去除；输入法真机与可选语音待查。下一步 M5 质量、离线和打包

2026-12-19 · 0.5.1 · 本地候选。增加驾驶路线环境、拉力套件、分区图形、七站教学、弱项复习、家长观察、键位检查、语音选项、成长卡和低动态反馈。修复菜单导航与计时器泄漏。增加测试、离线网页指南、构建与安装核验脚本。桌面候选和版本目录均保留。

2026-12-19 0.5.2 · M5 已构建并验证本机候选。桌面 ~/Desktop/小小车库.app，ZIP dist/mac/20261219-174418/KeyGarage-mac.zip。world.gd 复用撞击场，tests/play、tests/impacts 加重玩校验。bash scripts/build_mac.sh 和 bash scripts/smoke.sh 通过，含 87 个 PASS 和独立口令组，完成 30 分钟早期工程与最终版 90 秒实机回归。结果见 TEST_REPORT.md。待验 M4、长帧根因、真实输入法和家庭场次。Windows 尚未启动。

## 0.6.0 · 2026-12-19

- 原创彗星 K7 重新绘制车身曲面、导风口、前后灯带和轮组。车库加入反射与检修臂。机甲改为独立膝踝与肘腕关节、伸缩轮轴、五阶段正逆播放、上一步与下一步。
- 车库与基地分离。六区新增港湾设备、工厂积木、看台和门架、城市街景与拱桥、夕景竖环、机械升降井。增加赛道和城市小地图。五档驾驶调整加速、制动、反向、甩尾回正、落地姿态和追车视角。
- 练习室扩为十二类，26 个英语词和 26 组汉字拼音。加入卡片翻页、独立进度、按键松开、变形口令、复习车队及按七个日期的可选邀请。家长新增课程设置、分时段报告、预览复习任务、口令修改、一次性恢复码、导入副本及单实例写锁。
- 复用静态网格和胎印，修复城市出生点被弹开、机械耳罩悬空、把未来任务排在今日任务之前等问题。M6 本地导出应用完成 30 分钟压力测试。

## 0.6.1 · 2026-12-19

- 收紧基地环绕半径并补偿取景范围，检修臂临近镜头时降入地槽。修复旋转观察时立柱挡住整个画面。新增 576 组观察测试、临时 HOME 中的普通启动与并发访问检查。重新打包、签名、解压比对、运行和录制。
