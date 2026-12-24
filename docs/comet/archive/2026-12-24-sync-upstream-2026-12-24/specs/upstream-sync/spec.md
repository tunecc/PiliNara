# 同步上游后的 fork 行为契约（sync-upstream-2026-12-24）

## Capability: upstream-sync

本 spec 描述同步上游 `5b5fd2004..661ebe469`（2.2.2，58 个提交，147 文件）后 fork 的行为契约。上游本批新增与 fork 实现重叠处按用户裁决执行：双指手势并存仲裁、CDN 换源融合、跟随升级 Flutter 3.50.2、采纳 Linux 最小窗口尺寸修复。

### Scenario: 上游功能与修复全收

- **WHEN** 上游在本批范围内新增功能或修复缺陷，且 fork 对这些文件没有冲突性更改
- **THEN** 合并结果采用上游实现：弹幕合并优化（倒排索引、列式 IPC、共享 Worker、两阶段发射）、应用内小窗显示缩放/会话记忆解耦与生命周期/播放器引用计数、CDN 换源边界与失败提示、SponsorBlock 默认服务器 ReBSB/节点列表选择器/AIGC 整片标签、过滤列表搜索与保存校验、AI 模型与字体搜索化虚拟化选择器、AI 对话多 P 上下文与跨 P 时间戳跳转与 MD3E 模板菜单、融合下载多 P 一键缓存、Windows `audio_service_win` 0.1.0、播放页比例调节与移动端拖拽柄开关、直播弹幕与 SuperChat 仅复制文本、直播间粉丝团入口移除、缓存视频字幕偏好自动开启、大字号相关视频布局、通知栏上下集按钮、听视频默认连播下一分 P、`http/1.1` 回退、macOS 重开窗口、Linux 图片复制与 RPM 修复、音量 >100% 重进钳制与 `af-command` 目标滤镜修复、`canvas_danmaku` size 参数恢复，以及依赖升级（`nativeapi`、`window_manager`、`image_cropper`、`screen_retriever`、`tray_manager`、`piliplus_share`、`audio_service_win` upstream 分支）。

### Scenario: 双指手势并存仲裁

- **WHEN** 上游「双指双击快捷开关弹幕」（`enableTwoFingerDoubleTapDm`，默认开启）与 fork「两指轻点暂停/播放」（`enableTwoFingerTapPause`，默认关闭）同时启用
- **THEN** 一次两指双击只调用 `toggleDanmaku` 切换弹幕且不触发暂停/播放切换；单次两指轻点的暂停延迟到双击判定窗口（400ms）结束后触发，窗口内出现新的触摸时按剩余时间补触发或由第二次两指轻点/上游双击判定取消；不吞掉单指单击/双击手势；仅启用任一功能时各自立即生效；`TwoFingerTapArbiter` 单测覆盖上述分支且通过。

### Scenario: CDN 换源融合

- **WHEN** 播放、下载或节点测速调用 `VideoUtils.getCdnUrl` / `pickCdnUrl`
- **THEN** 保留 fork Thread Ripper 旁路（`bypassCdnPreference` 返回原始镜像/剥离包装地址并接入全节点竞速候选、候选换签与 `ThreadRipperManager.rewritePlayable`）与 PCDN `/v1/resource` 包装剥离；接入上游可换源校验（标准 `/upgcxcode/` 根路径与 uparams 完整性 `_canReplaceAsUpos`）、换源时清除残留端口与协议（`_replaceCdnHost`）、音频跳过（`skipAudioCdn`）、Akamai 与自定义节点边界、`openFailureHint` 失败提示与 `mcdnMirror`/`mcdnTf` 兜底；Thread Ripper 专项单测与 `test/utils/cdn_url_test.dart` 全部通过。

### Scenario: 工具链跟随上游

- **WHEN** 本批合并落地
- **THEN** `.fvmrc` 与 `pubspec.yaml` 的 `environment.flutter` 均为 `3.50.2`、Dart SDK 约束 `>=3.14.0`，README 中 Flutter 版本描述同步为 `3.50.2`；同步上游 Flutter 3.50.2 组件副本与 `lib/scripts/*.patch` 更新；`android/app/build.gradle.kts`、`android/build.gradle.kts` 与 fork `.github/workflows/android_reusable.yml` 均为 Java 21；`lib/scripts/patch.sh ios` 在 Flutter 3.50.2 下的应用结果有记录。

### Scenario: Linux 最小窗口尺寸采纳上游修复

- **WHEN** 桌面窗口初始化或退出桌面画中画后设置最小尺寸
- **THEN** Linux 下 `DeviceUtils.desktopMinSize` 为 `0×0`，Windows/macOS 仍为 `400×720`；fork 的 `fitWindowSizeToWorkArea`、`fitMinSizeToWorkArea`、`calcWindowOffset`、`shouldMaximizeSavedWindow` 与整屏状态写入保护保持不变，`test/utils/desktop/window_bounds_test.dart` 通过。

### Scenario: fork 保留项与自有功能不受影响

- **WHEN** 合并涉及 fork 钉定文件、平台/脚本差异或 fork 自有功能所在区域
- **THEN** 合并后须满足：
  - `pubspec.yaml` 保持 `connectivity_plus: 7.0.0`、`device_info_plus: 13.0.0`、`file_picker: 12.0.0-beta.7`；`version` 与上游一致（`2.2.2+1`）；其余依赖随上游升级。
  - README fork 差异说明正文、`BUILD_IOS.md`、`lib/scripts/patch.sh` 保留；README 中 Flutter 版本描述与 `.fvmrc` 一致（3.50.2）。
  - Thread Ripper（`lib/services/thread_ripper/**`）、屏蔽画质（`blockedVideoQualities`/`selectableVideoFormats`）、双击区域调整/分向时长/真实感预览、两指轻点暂停、作者专属倍速、会员视频本地筛选与自动翻页、我的页横向预览卡片与稍后再看直删、推荐页滚动、悬浮底栏三种显示样式、更新检查 manifest 逻辑、桌面窗口约束的入口、配置项与行为不变；fork 功能标识在 `lib/` 内引用计数非 0 且与合并前基线持平。
  - `lib/pages/video/controller.dart` 中上游小窗生命周期/subtitle/ SponsorBlock 逻辑与 fork 的 Thread Ripper `endVideo`、屏蔽画质、作者倍速、离线字幕逻辑共存；`header_control.dart` 与 `pl_player/view/view.dart` 的画质菜单保留 `selectableVideoFormats` 并使用上游延迟取数结构；`introduction/ugc/controller.dart` 保留 `applyAuthorDefaultSpeed`；`lib/main.dart` 保留 fork 的 `minSize` 接线。

### Scenario: 已裁剪 CI 保持删除

- **WHEN** 合并完成后检查 CI 与 workflow 目录
- **THEN** 上游本批改动的 `.github/workflows/android.yml`、`build.yml`、`debug_android.yml`、`debug_build.yml`、`linux_x64.yml` 保持 fork 删除状态；`.github/workflows` 仍只有 `sync_upstream_build.yml`、`android_reusable.yml`、`ios.yml`。

### Scenario: 文档记录

- **WHEN** 本批合并落地
- **THEN** `CHANGELOG.md` 在 `## [Unreleased]` 下新增「### 同步上游 2.2.2 批次（2026-12-24）」，记录本批吸收的上游能力与修复、D4–D7 裁决、依赖与工具链变化、保留的 fork 差异与未恢复裁剪 workflow；既有条目不改写，不整段搬运上游 2.2.2 段落。

### Scenario: 合并形态与工作树纯净

- **WHEN** 本次同步合并提交并完成本地验证
- **THEN** 变更分支 `comet/sync-upstream-2026-12-24` 上新增双亲 merge commit（parents = `7f292ff7e` 与 `upstream/main`@`661ebe469`）；重新 fetch 后 `git rev-list --count HEAD..upstream/main` 为 0；工作树无冲突标记；`pubspec.lock` 由 fork 钉版与镜像重新解析且无 pub.dev 条目；Flutter 3.50.2 下 `flutter analyze` 不新增 error/warning，`flutter test` 全部通过（含上游新增测试）；若执行过 `patch.sh`，补丁污染文件在提交前还原。

### Scenario: 撞车呈报规则

- **WHEN** fork 已实现的某功能或修复，上游在本批中也做了同类实现（同一用户可见功能、不同写法）
- **THEN** 该条目不自动裁决；由 Agent 呈报双方差异与建议，用户选择保留 fork / 采用上游 / 融合，结论记入 brief `# 决策` 与 CHANGELOG。
- **本批呈报结论**：双指手势（上游双指双击开关弹幕 vs fork 两指轻点暂停）→ 用户选并存仲裁；CDN 换源（上游边界修复 vs fork Thread Ripper 已修逻辑）→ 用户选融合；工具链 Flutter 3.50.2/Java 21 → 用户选跟随上游；Linux 最小窗口尺寸 → 用户选采用上游修复。上游未实现其他 fork 自有功能。
