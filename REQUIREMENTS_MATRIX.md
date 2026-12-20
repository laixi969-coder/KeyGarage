# 小小车库需求追踪
优先级为本轮执行指令、1.1 交接、1.0。验收原文见 QA.csv 和 docs/01–10。状态为开发证据，家庭观察单列。

|需求与任务|负责模块|验收|状态|
|---|---|---|---|
|M0 本机清点、Godot、模板、arm64、签名、旋转轮胎|game/project.godot、scripts/build_mac.sh|T01、T22|实测，M4 目标机另验|
|M0 本地版本档、恢复、写失败|core/store|T06、19|自动通过，旧版合成档读入通过|
|M1 P02–03 入口、语音、暂停、白名单、系统组合键、离焦|main、core/input、core/voice|T01–04、09|部分实测，输入源待验证|
|M1 原创彗星、灯轮门翼、转台与积木冲刺、贴纸|art_src、world、vehicle|T05、06、23|实机截图与物理循环通过，儿童复玩未验|
|M2 首周、分级示范、错误、跳过、独立率、时隔复习、跨区|data/week1、core/lesson、keyboard|T07、08、12、14|七站、跨场景与提示有自动证据|
|M2 鼠标移动单击双击滚轮拖放|main、garage|T11|注入事件通过，外接鼠标待手测|
|M2 P01、P05–06 家长密码、时间、提醒、洗车、充电、日报|parent、core/clock|T09、10、13|自动与截图通过，时长体验待家庭观察|
|M3 六区、自动转向、手动、漂移氮气、跳台、脱困、隐藏互动|world、drive|T05、14、15|六区入口、赛道闭环、跳台与脱困通过；桥面双坡、两速磁力环、漂移回正见 K61|
|M3 双向机械变形、慢放分步、低动态|vehicle|T16、22|终态通过，过程穿模需持续优化|
|M3 P04 车漆轮毂尾翼、角色装扮、收藏|garage、rewards|T06、17|预览、撤销、伙伴配色及头饰和收藏可用；同底盘拉力套件|
|M4 字母26、大小写、FJ、双手十指、盲打、听音|keyboard、core/lesson|T07、08、12、23|26 个键位及匹配实测，实际指法不识别|
|M4 拼音、汉字、英文单词、电脑基本操作|school、模拟桌面|T20、21、23|26 词、26 组汉字拼音，系统输入法待手测；完整课程后续|
|M4 管理档案、权限、热图、统计、兴趣、复习、自然语言审批与撤销|parent、core/plan|T17、18、21|已接入本地审批与统计，未提供自由对话|
|M4 备份导出、删除、升级、隐私|core/store|T17、19–21|自动恢复与定向删除通过，已验 0.5.2 合成档，跨实体机器待验|
|M4 金币、零件、车辆、勋章图鉴、成长博物馆、家长奖励、打印|rewards、parent|T05、06、17|可用；成长卡生成通过，实物打印待验|
|M5 音画、图标、性能、30分钟、内存、离线、许可、Mac 包与使用手册|scripts、evidence、docs|T01–22|已打包签名和离线实测；T22/T23 未收齐|
|M5 家庭观察与真实迁移|家长记录|T23|待家庭验证|
|W1–W3 Windows 输入语音路径和迁移、打包|docs/09_PLATFORMS|T01–23 平台等价|Mac 验收后|
|女孩主题、欢乐岛、亲子、语英、教材导入、编程创作、可选本地 AI、手机、Web|docs/09_PLATFORMS、ROADMAP|另立验收|后续|

## 本轮补充对照

|交付或约束|实现或记录|证据及边界|
|---|---|---|
|本地离线、无需账号、不请求传感器、不付费、不接入广告、无诊断标签字段|core/store、core/voice、ASSET_LICENSES、app 签名|evidence/offline.txt；仅限制被测进程网络|
|Mac 优先、官方模板、原生渲染、首次启用、窗口切换、退出、快捷键|project.godot、export_presets.cfg、scripts/、core/input|T01–03、09、20、22|
|儿童一次一条指令、帮助、重复、跳过、主动结束、低动态|main、ui、keyboard、parent|T04、07、10、11、13、23|
|漂移、氮气、特技、赛车、球箱、积木、绕行、恢复、点击观察、装扮|world、tracks、drive、garage、vehicle、detail|T05、11、14–16；低动态比较见 TEST_REPORT|
|教学占比与提示衰减、手部示范、独立和辅助、弱项间隔、同键跨区、延续任务|core/lesson、school、keyboard、core/clock、garage|T06–08、10、12、14、21；邀请比例为控制目标，长期效果未验|
|字母、英文、拼音、汉字、鼠标电脑启蒙、迁移手工观察|school、parent、game/data/week1|T11、21、23；拼音和单词各五例，模拟桌面目前为文件夹及保存|
|家长口令、按档案时间、学习范围、分级、错误、兴趣、操作日志、导出与备份|parent、family、core/plan、guard、store|T08–10、17–21；自定义任务为固定句式|
|金币、星星零件、勋章、伙伴、家长兑现、可打印卡|core/rewards、school、family、garage|T05–06、17；卡片为本地 HTML|
|六区模型动画、音效、品牌图标、许可、家长与儿童指南|art_src、game/assets、data/assets.csv、docs/家庭使用手册、docs/儿童第一次玩|实机截图与文件清单；未做商业发行审查|
|可继续的源码、测试、Git 恢复点、Mac 应用和 ZIP|README、STATUS、TEST_REPORT、NEXT_ACTION、dist/mac|按 mac-0.6.1 标签定位，仓库只在本机；Windows 路线见 ROADMAP|
