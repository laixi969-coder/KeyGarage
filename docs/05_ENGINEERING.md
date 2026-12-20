### 结构与数据流

建议 Godot 4 稳定版、GDScript、Blender 自制模型。M0 固定实际版本及匹配导出模板。项目目录 game/，入口 Main 下挂 World、HUD、Pause、Parent 四层。单例 InputRouter、SessionClock、LessonEngine、RewardLedger、SaveStore、VoiceQueue。用 theme_id 映射场景、语音和奖励，教学模块不直接访问车辆节点。

输入路由优先级为系统组合键放行、失焦或暂停、家长编辑框、教学、驾驶、自由交互。每个事件只允许一个消费者。使用实体位置标识匹配 Mac 键位，同时保存展示字符。启动校准区分键盘布局，不能识别时用 A、F、J 键向导和布局选择。拼音阶段使用原生文本框处理输入法组合文本，提交前不判错。系统中文输入法打开时实测驾驶与候选冲突。

事件流为 key_down → attempt_recorded → skill_updated → reward_checked → checkpoint_saved → HUD。每题生成唯一 trial_id。每次里程碑发奖使用 profile_id 与 milestone_id 组合去重。先提交新存档再展示奖励，失败保留内存并提示家长重试。游戏状态 Boot → Profile → Garage → Play → Return → Saved，Pause 只恢复前一状态。崩溃恢复进车库，保留任务和奖励，清除速度。

### 存储取舍与接口

首版建议先使用本地版本化 JSON，降低原生插件依赖。下方 SQL 是同字段关系模型，未来事件量增大时作为 SQLite 迁移目标。首版只维护一个权威数据源。接口 load_profile、commit_snapshot、record_attempt、get_due、export_profile、erase_profile 对存储实现透明。

设应用名 KeyGarage，默认 user:// 下 profiles/<uuid>/，主文件 save.json、上一版 save.bak、临时文件 save.tmp。实际路径由应用解析 user://，家长页提供打开存档目录。预期默认位置 ~/Library/Application Support/Godot/app_userdata/KeyGarage/。写临时文件，关闭重读并校验版本与内容，保留旧快照，再同目录替换。启动优先有效主档，再尝试备份，双坏档保留原件并显示恢复入口。新版本迁移前复制快照，遇到更高版本拒绝降级覆盖。按配置删除时同步清理备份和导出缓存。

所有记录使用本地随机档案 ID，时间戳统一 UTC，按设备本地日期计算日额度。明细默认保留 30 天可调整，聚合掌握程度独立保存。热图和日志只在游戏内采集，家长密码输入、自由输入文本不进按键日志。严禁全局键盘监听。配置和真实存档排除版本控制。
