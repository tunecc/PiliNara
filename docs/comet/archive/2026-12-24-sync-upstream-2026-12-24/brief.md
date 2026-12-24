# 目标

将 `upstream/main` 的 `661ebe469`（2.2.2，基于 `5b5fd2004` 的 58 个提交）合入独立 worktree 的分支 `comet/sync-upstream-2026-12-24`，保留 fork 自有功能与既有差异；上游本批与 fork 既有实现重叠的部分按用户裁决（D4–D7）融合。

# 范围

上游本批 58 提交（非 merge 55 + 上游自身 merge 3），147 文件 +19353/−6197。主要上游内容：Flutter 3.50.2 / Dart ≥3.14.0 与组件副本同步、Android Java 21、依赖升级（nativeapi 0.6.3、window_manager 0.7.2、image_cropper 14、screen_retriever 0.4.2、tray_manager 0.9.2、audio_service_win upstream 分支、piliplus_share）、弹幕合并优化、PiP 生命周期/缩放、CDN 换源边界与失败提示、SponsorBlock 默认服务器 ReBSB/AIGC 类别/节点列表选择器、过滤列表搜索、AI 对话多 P 与可搜索选择器、双指双击开关弹幕、应用内音量 >100% 修复、Linux 最小窗口尺寸与 macOS 重开窗口、直播弹幕/SuperChat 仅复制文本、粉丝团入口移除、缓存视频字幕偏好、大字号相关视频、页面比例与拖拽柄开关、通知栏上下集、http/1.1、README/CHANGELOG 2.2.2。

fork 保留项：三条依赖钉（`connectivity_plus: 7.0.0`、`device_info_plus: 13.0.0`、`file_picker: 12.0.0-beta.7`）、Thread Ripper 及 CDN 设置互斥、屏蔽画质、双击区域调整/分向时长/真实感预览、两指轻点暂停、作者专属倍速、会员视频筛选（含自动翻页）、我的页横向卡片与稍后再看直删、悬浮底栏三种样式、更新检查 manifest 逻辑、桌面窗口工作区适配、fork README/BUILD_IOS/patch.sh、已裁剪 workflow 保持删除、fork 的 `android_reusable.yml`/`ios.yml`。

## 目录结构

- 修改：`lib/plugin/pl_player/view/view.dart`、`lib/plugin/pl_player/controller.dart`、`lib/utils/storage_key.dart`、`lib/utils/storage_pref.dart`（融合上游双指双击弹幕与 fork 两指轻点暂停/双击区域/音量）
- 新增：`lib/common/widgets/gesture/two_finger_double_tap_gesture_recognizer.dart`（采用上游）
- 修改：`lib/utils/video_utils.dart`、`test/utils/cdn_url_test.dart`（融合 CDN 换源修复与 fork Thread Ripper 旁路）
- 修改：`.fvmrc`、`pubspec.yaml`、`pubspec.lock`、`README.md`、`android/app/build.gradle.kts`、`android/build.gradle.kts`、`android/settings.gradle.kts`、`.github/workflows/android_reusable.yml`（Flutter 3.50.2 / Java 21）
- 修改：`lib/utils/device_utils.dart`、`lib/utils/desktop/calc_window_position.dart`、`test/utils/desktop/window_bounds_test.dart`（Linux 最小窗口尺寸采纳上游）
- 修改：`lib/pages/video/controller.dart`、`lib/pages/video/introduction/ugc/controller.dart`、`lib/pages/video/widgets/header_control.dart`、`lib/main.dart`、`lib/utils/image_utils.dart`（合并两侧改动）
- 修改：`CHANGELOG.md`（`## [Unreleased]` 新增 2.2.2 批次条目）
- 修改：`docs/comet/specs/upstream-sync/spec.md`（能力增量，由 Runtime 基于 delta 生成目标规格）
- 新增/修改：上游 147 个变更文件中 fork 未触及部分，直接采用上游实现
- 明确不建：已删除的 8 个上游 workflow 不恢复

# 非目标

本轮不发布版本、不合并回 `main`（除非用户另行授权交付）、不修改 `main` 工作区上未提交的 workflow 修改。

# 验收示例

- 独立分支 `comet/sync-upstream-2026-12-24` 以双亲 merge 方式合入 `upstream/main`@`661ebe469`，合入后 `git rev-list --count HEAD..upstream/main` 为 0，工作树无冲突标记。
- 上游本批功能与修复完整采用上游实现，双指手势/CDN/工具链/Linux 窗口按 D4–D7 裁决落地；fork 既有功能（Thread Ripper、屏蔽画质、双击区域/分向时长、两指轻点暂停、作者专属倍速、会员视频筛选、我的页卡片、稍后再看直删、悬浮底栏三样式、更新检查、桌面窗口约束）行为不回退，相关单测与引用计数保持。
- 生成目标规格：`upstream-sync` 能力增量记录本批上游吸收内容与 D4–D7 的裁决结果，与落地行为一致。
- 依赖与工具链：三钉保持不变，其余采用上游升级；`.fvmrc`、`pubspec.yaml` `environment.flutter` 均为 3.50.2 且 README 描述一致；Dart SDK 约束 ≥3.14.0；Android Gradle 与 fork `android_reusable.yml` Java 21；`pubspec.lock` 由镜像重新解析且无 pub.dev 条目；`CHANGELOG.md` 在 `## [Unreleased]` 记录 2.2.2 批次同步。
- 双指手势按 D4 共存：`enableTwoFingerDoubleTapDm`（上游，默认开）与 `enableTwoFingerTapPause`（fork，默认关）同时开启时，两指双击只切换弹幕且不触发暂停切换；两指轻点暂停在双击判定窗口结束后才生效，且不吞掉单击/双击单指手势；单开任一功能时各自立即生效；相关手势单测通过。
- CDN 按 D5 融合：保留 Thread Ripper 竞速旁路、PCDN `/v1/resource` 剥离与候选换签、CDN 节点偏好互斥语义；接入上游可换源校验（`/upgcxcode/` 根路径与 uparams 完整性）、音频跳过、Akamai/自定义边界、失败提示与 mcdnMirror 兜底；Thread Ripper 专项测试与上游 `cdn_url_test` 全部通过。
- Linux 窗口按 D7 采用上游修复：Linux `desktopMinSize` 为 0×0，Windows/macOS 仍为 400×720；fork 工作区尺寸/位置约束与测试保持通过。
- 已裁剪 workflow 保持删除；fork 的 `README.md`、`BUILD_IOS.md`、`lib/scripts/patch.sh` 保留并同步 Flutter 版本描述。
- 在 Flutter 3.50.2 下执行 `flutter analyze`（不新增 error/warning）与 `flutter test`（含上游新增测试）全部通过，并记录实际工具链版本、iOS 补丁兼容性检查结果与限制。

# 决策

- D1 隔离方式：新 worktree（用户已选）。
- D2 合并方式：`git merge upstream/main` 保留双亲形态，与既有一致。
- D3 上游功能全收；fork 保留项按既有规格与 D4–D7 执行。
- D4 双指手势并存仲裁（用户选择）：保留上游「双指双击快捷开关弹幕」（默认开启）与 fork「两指轻点暂停/播放」（默认关闭）。两者同时启用时，双指轻点暂停延迟到双击判定窗口（约 400ms）结束才触发；窗口内出现第二次双指轻点则取消暂停并只切换弹幕。任一功能单独开启时立即生效。
- D5 CDN 换源融合（用户选择）：以 fork Thread Ripper 的 `pickCdnUrl` 分支骨架为主，接入上游 `a9fdbb832`/`1d036249c` 新增的可换源校验（uparams 完整性、标准 `/upgcxcode/` 路径）、音频跳过、Akamai/自定义边界、失败提示 `openFailureHint` 与 mcdnMirror/mcdnTf 兜底；保留 PCDN `/v1/resource` 剥离、端口/协议清理、`edge.mountaintoys.cn` 子域、Thread Ripper 候选换签与竞速旁路。
- D6 工具链跟随上游（用户选择）：`.fvmrc` 与 `pubspec.yaml` 升至 Flutter 3.50.2、Dart ≥3.14.0；同步上游 Flutter 组件副本与 patch 文件；Android Gradle 与 fork `android_reusable.yml` 升至 Java 21；README 的 Flutter 版本描述同步为 3.50.2；安装本地 3.50.2 验证 analyze/test 与 iOS patch 兼容性。
- D7 Linux 最小窗口尺寸采纳上游修复（用户选择）：`DeviceUtils.desktopMinSize` Linux 为 0×0、其余平台 400×720；保留 fork 按工作区裁切与普通窗口约束。
- D8 冲突裁决沿用既定原则：fork 保留项（三钉、README 差异、BUILD_IOS、fork CI 裁剪集、fork 增强 workflow、已删除 workflow 不恢复）不变；实现细节（冲突融合方式、API 适配）由 Agent 决定。
