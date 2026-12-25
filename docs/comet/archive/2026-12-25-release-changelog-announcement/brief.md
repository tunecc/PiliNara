# 目标

为 PiliNara fork 建立长期维护的 release 更新公告与更新文档机制：每次 GitHub Release 都带有人工整理、面向用户的中文更新公告，仓库内有一份可持续累积的更新文档；发布工作流自动把待发布条目提升为版本段落并写入 Release 正文，不再出现只有 compare 链接的空公告或 git 提交堆砌。

# 调研与现状事实

- Keep a Changelog 1.1.0 是事实格式标准：人工编辑、倒序、每版本独立一节、`Added / Changed / Deprecated / Removed / Fixed / Security` 分组、顶部 `[Unreleased]`、`YYYY-MM-DD` 日期、不直接堆砌 git log。
- release-please / semantic-release / changesets 基于 Conventional Commits 或 changeset 文件自动生成 changelog 与 GitHub Release，适用于有 PR 的流程；本仓库直接向 main 推送、无 PR，GitHub `generate_release_notes: true` 的产物只有 compare 链接（实测 `v2.2.2+1-20261225`、`v2.2.1+1-20261209` 等正文为空）。
- 上游 Starfallan/PiliNara 的 GitHub Release 正文即 `CHANGELOG.md` 对应版本段落（如 `2.2.2`）。
- 本仓库 `CHANGELOG.md` 由上游维护并随 `git merge upstream/main` 合并；fork 批次说明写在 `## [Unreleased]`，2.2.2（2026-12-24）、2.2.1（2026-12-09）、2.6.2（2026-11-09）三批已随 fork Release 发布却仍留在 Unreleased。
- 应用内更新弹窗读取 GitHub API `releases` 并直接渲染 `body`，底部链接指向 `commits/main`（`lib/utils/update.dart`）。
- `.github/workflows/sync_upstream_build.yml` 的 `release` job 负责创建 GitHub Release，tag 格式 `v{version}-{YYYYMMDD}`（同日重发追加 `.1` 等后缀）；`android_reusable.yml` / `ios.yml` 的 `tag` 输入发布分支未被该工作流启用。

# 范围

## 决策

- D1（Q1）文档形态：新建 fork 专属根目录 `RELEASE_NOTES.md`（Keep a Changelog 风格：顶部 `## [Unreleased]` + 每次 release 一节 `## [<release-tag>] - YYYY-MM-DD`，按 `### Added / Changed / Fixed` 分组，最新在前）；共享的 `CHANGELOG.md` 不再写 fork 条目，现有三批 fork 条目从 CHANGELOG 移出并恢复上游 `[Unreleased]` 占位文本。新能力 spec 取代既有 `upstream-sync` spec 中「在 CHANGELOG.md 的 `[Unreleased]` 记录批次」的做法，后续同步批次的文档记录写入 `RELEASE_NOTES.md`。
- D2（Q2）公告产出：人工/Comet 在改动或同步批次落地时把面向用户的条目写入 `RELEASE_NOTES.md` 的 `## [Unreleased]`；发布 job 用脚本把该区块自动提升为新版本段落（并清空 Unreleased），同时作为 GitHub Release 正文；正文附标准安装说明与与上一发布 tag 的完整对比链接。`[Unreleased]` 无内容时仍正常发布，正文输出回退公告并给出 warning，不阻断自动发布。
- D3（Q3）历史回填：把已发布三批归位为 `RELEASE_NOTES.md` 的版本段落（`v2.2.2+1-20261224`、`v2.2.1+1-20261209`、`v2.2.0+1-20261109`），并为同版本重发补充独立段落（`v2.2.2+1-20261225` 为 iOS 构建回退后的重发；`v2.2.0+1-20261109.1` 为悬浮底栏尺寸还原修复）；同时用同一公告正文回填已发布的这 5 个 GitHub Release body。
- D4（Q4）应用内更新弹窗：弹窗继续显示 Release `body`（自动变为整理后的公告）；底部「点此查看完整更新(即commit)内容」链接改为指向 `RELEASE_NOTES.md` 更新公告文档并更新文案。

## 目录结构

- 新增 `RELEASE_NOTES.md`：fork 发布公告与更新文档；顶部为维护说明与 `[Unreleased]`（含 HTML 注释占位），下方按倒序排列各 release 段落。
- 新增 `lib/scripts/release_notes.py`：仅用 Python 标准库的公告脚本，提供 `promote`（提升 Unreleased 为新版本段落并输出正文）与 `extract`（从已有版本段落输出正文/校验），含空回退与幂等处理。
- 修改 `.github/workflows/sync_upstream_build.yml`：`release` job 计算上一发布 tag、调用脚本生成公告正文并用 `body_path` 发布；发布成功后把提升后的 `RELEASE_NOTES.md` 提交并推回目标分支（仅文件变化时）；明确 `target_commitish` 指向构建 commit。
- 修改 `lib/utils/update.dart`：更新弹窗底部链接与文案指向 `RELEASE_NOTES.md`。
- 修改 `CHANGELOG.md`：移除 fork 三批 `[Unreleased]` 条目，恢复上游占位文本（其余既有内容与段落保持不变）。
- 修改 `README.md`：新增「发布与更新公告」小节，说明 `RELEASE_NOTES.md` 维护方式、`[Unreleased]` 写入规范与发布自动提升流程。
- 新增 `docs/comet/changes/release-changelog-announcement/specs/release-notes/spec.md`：新能力 `release-notes` 的完整目标规格（归档后发布到 `docs/comet/specs/release-notes/spec.md`）。
- 外部操作（按 D3 授权）：用 `gh release edit --notes-file` 更新 fork 仓库已发布的 5 个 Release 正文。

# 非目标

- 不改发布触发条件（`pubspec.yaml` 版本变化触发）、版本号规则与 release tag 命名规则。
- 不改 `android_reusable.yml` / `ios.yml` 未启用的 `tag` 输入发布分支。
- 不改上游 `CHANGELOG.md` 的版本段落、依赖与合并策略（仅移出 fork 在 `[Unreleased]` 的条目）。
- 不做应用内更新弹窗的 Markdown 渲染改版（弹窗仍以纯文本展示 Release `body`）。
- 不主动推送 git 远端或创建 PR（除非用户另行授权交付）；不修改除上述 5 个外的历史 Release。

# 验收示例

- A1 新增根目录 `RELEASE_NOTES.md`：采用 Keep a Changelog 结构——顶部维护说明与 `## [Unreleased]`（含注释占位，无待发布条目时为空状态），下方每个已发布版本独立一节 `## [<release-tag>] - YYYY-MM-DD`（ISO 日期、最新在前），版本内变更按 `### Added` / `### Changed` / `### Fixed` 分组，人类可读、非 git log 堆砌。
- A2 历史归位：`CHANGELOG.md` 的 `[Unreleased]` 恢复为上游占位文本（不再包含 fork 三批条目）；三批内容完整整理进 `RELEASE_NOTES.md` 对应段落：`v2.2.2+1-20261224`（2.2.2 批次）、`v2.2.1+1-20261209`（2.2.1 批次）、`v2.2.0+1-20261109`（2.6.2 批次），并包含同版本重发段落 `v2.2.2+1-20261225`（iOS 构建回退重发说明）与 `v2.2.0+1-20261109.1`（悬浮底栏尺寸还原修复说明）。
- A3 `lib/scripts/release_notes.py`（仅 Python 标准库，`python3` 直接运行）：
  - `promote` 能读取 `RELEASE_NOTES.md`，忽略注释后将 `[Unreleased]` 非空内容提升为 `## [<tag>] - <date>` 新段落（置于 Unreleased 之后、旧版本之前）并清空 Unreleased，写出公告正文文件；
  - `promote` 在 `[Unreleased]` 为空（仅注释/空白）时不修改文档，输出含空公告说明、安装说明与对比链接的回退正文；
  - 同一 tag 段落已存在时幂等：不重复创建，直接输出该段落正文；
  - 公告正文 = 该版本段落内容 + 标准安装说明（Android 覆盖安装签名提示、iOS 未签名需重签、`release-manifest.json` 说明）+ 与上一发布 tag 的完整对比链接（无上一 tag 时省略对比行）；
  - 给出 `--help` 与明确错误码（文件缺失、段落缺失等）。
- A4 `.github/workflows/sync_upstream_build.yml` 的 `release` job：不再使用 `generate_release_notes: true`，改为脚本生成正文后以 `body_path` 创建 GitHub Release；`target_commitish` 指向 `needs.sync.outputs.target_sha`；发布成功后仅当 `RELEASE_NOTES.md` 有变化时以约定提交信息提交并推回目标分支（含 git 身份配置与推送失败处理）；无 Unreleased 内容时输出 warning 但仍发布；既有产物上传、tag 命名与同日 `.N` 后缀规则、权限保持不变。YAML 语法校验通过。
- A5 `lib/utils/update.dart`：更新弹窗底部链接指向 `${Constants.sourceCodeUrl}/blob/main/RELEASE_NOTES.md`，文案改为查看完整更新公告；弹窗仍展示 Release `body`；`flutter analyze` 不新增 error/warning。
- A6 已发布 GitHub Release 回填：fork 仓库 `v2.2.2+1-20261224`、`v2.2.2+1-20261225`、`v2.2.1+1-20261209`、`v2.2.0+1-20261109`、`v2.2.0+1-20261109.1` 五个 Release 的 body 已更新为与 `RELEASE_NOTES.md` 对应段落一致的公告（含安装说明与完整对比链接），并用 `gh release view` 复核。
- A7 文档：`README.md` 增加「发布与更新公告」维护说明（`RELEASE_NOTES.md` 结构、`[Unreleased]` 写入规则、发布自动提升、同步批次记录改写入 `RELEASE_NOTES.md` 而非 `CHANGELOG.md`）；`specs/release-notes/spec.md` 完整描述上述行为契约；本地验证脚本的提取/提升/空回退/幂等场景与 YAML 校验结果有记录。
