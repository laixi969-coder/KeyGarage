# 小小车库 KeyGarage · Mac 0.6.3

[0.6.2 修复和实测](docs/REVIEW-0.6.2.md) · [赛道长档对照](evidence/0.6.2/drive.txt) · [小车手童声与试听](docs/VOICE.md)

0.6.3 源码已内置 156 条离线童声。家长可在「游戏设置」试听和切换普通话音色。下方历史安装产物和画面对照来自 0.6.1。仓库不分发安装包或家庭档案。

![原创彗星车库实拍](evidence/home.png)

在 Mac 桌面双击「小小车库」。家长首次设好本机口令并记下离线恢复码，再让孩子试空格、A、空格、A。第一天只需要学会启动、撞墙和回库。

- [家庭使用手册](docs/家庭使用手册.html) · [孩子第一次玩](docs/儿童第一次玩.html)
- 应用（本机构建产物） · ZIP（本机构建产物） · [SHA256](evidence/SHA256SUMS)
- [0.6.1 历史审查](docs/REVIEW-0.6.1.md) · [测试报告](TEST_REPORT.md) · [逐条验收](QA.csv) · [已知问题](BUGS.md)
- [维护](docs/开发维护.md) · [需求追踪](REQUIREMENTS_MATRIX.md) · [素材许可](ASSET_LICENSES.md) · [后续路线](ROADMAP.md)

[新旧画面对照和分步观察](docs/实机画面对照.html)

## 从源码运行

公开仓库从 0.6.1 源码快照开始。个人背景与本机路径已脱敏。安装包、录屏和旧标签保存在原开发机。需要旧标签的 `scripts/previous.sh` 仅在保留该标签的仓库运行，迁移结果见 [原测试记录](evidence/previous.txt)。

在配有 Xcode 命令行工具和 Python 3 的 Mac 上打开仓库根目录。首次执行 `bash scripts/setup.sh` 获取 Godot 和导出模板，再执行 `bash scripts/build_mac.sh`。构建会运行回归测试，成功后可从新生成的 `dist/mac/` 时间目录打开应用。详细步骤见 [开发维护](docs/开发维护.md)。

## 本机交付范围

本地项目使用 Godot 4.5.1、GDScript、Blender 原创建模，离线 AI 童声、macOS 语音和系统密码派生。Mac 安装包可脱离编辑器运行。无需账号或网络。首版不采集相机和麦克风，不连接聊天模型。

30.9 秒引擎录屏（本机构建产物）包含车库、撞墙、赛道、桥面、环道与双向变形。自动输入，静音。

![变形基地](evidence/base.png)

儿童学习效果需要家庭观察。本机是 M6，M4 16 GB 目标机尚未实测。测试证据不能替代家庭验收。Windows 与女孩世界保留在路线图。
