---
generated_from_state_version: 6
---

# 验证

## 当前结果

- 结果: **验收通过，需要你确认**
- 验证情况: **已在实现会话中完成验收**
- 目标周期: 1
- 迭代: 1
- 验证器尝试次数: 1
- 完成时间: 2026-12-25T14:19:15.036Z
- 摘要: 全部验收项 A1–A7 通过：RELEASE_NOTES.md 建立并完成历史归位，脚本与发布工作流改造验证通过，应用弹窗链接与 README/spec 更新完成，5 个已发布 Release 正文回填并与文档一致。

## 验收

| 编号 | 结果 | 来源 | 验收项 | 原因 |
| --- | --- | --- | --- | --- |
| A1 | passed | brief.md | A1 新增根目录 `RELEASE_NOTES.md`：采用 Keep a Changelog 结构——顶部维护说明与 `## [Unreleased]`（含注释占位，无待发布条目时为空状态），下方每个已发布版本独立一节 `## [<release-tag>] - YYYY-MM-DD`（ISO 日期、最新在前），版本内变更按 `### Added` / `### Changed` / `### Fixed` 分组，人类可读、非 git log 堆砌。 | 根目录 RELEASE_NOTES.md 存在：顶部维护说明与 Keep a Changelog 链接、`## [Unreleased]` 含 HTML 注释占位、5 个 `## [<release-tag>] - YYYY-MM-DD` 段落倒序、段落内按 Added/Changed/Fixed 分组，条目为面向用户的中文说明而非 git log。 |
| A2 | passed | brief.md | A2 历史归位：`CHANGELOG.md` 的 `[Unreleased]` 恢复为上游占位文本（不再包含 fork 三批条目）；三批内容完整整理进 `RELEASE_NOTES.md` 对应段落：`v2.2.2+1-20261224`（2.2.2 批次）、`v2.2.1+1-20261209`（2.2.1 批次）、`v2.2.0+1-20261109`（2.6.2 批次），并包含同版本重发段落 `v2.2.2+1-20261225`（iOS 构建回退重发说明）与 `v2.2.0+1-20261109.1`（悬浮底栏尺寸还原修复说明）。 | CHANGELOG.md [Unreleased] 恢复上游占位文本且 fork 三批条目已移除；RELEASE_NOTES.md 含 v2.2.2+1-20261224、v2.2.1+1-20261209、v2.2.0+1-20261109 三批整理段落，以及 v2.2.2+1-20261225（iOS 构建回退重发说明）与 v2.2.0+1-20261109.1（悬浮底栏尺寸还原修复）独立段落；对照原三批要点核对无缺漏。 |
| A3 | passed | brief.md | A3 `lib/scripts/release_notes.py`（仅 Python 标准库，`python3` 直接运行）： - `promote` 能读取 `RELEASE_NOTES.md`，忽略注释后将 `[Unreleased]` 非空内容提升为 `## [<tag>] - <date>` 新段落（置于 Unreleased 之后、旧版本之前）并清空 Unreleased，写出公告正文文件； - `promote` 在 `[Unreleased]` 为空（仅注释/空白）时不修改文档，输出含空公告说明、安装说明与对比链接的回退正文； - 同一 tag 段落已存在时幂等：不重复创建，直接输出该段落正文； - 公告正文 = 该版本段落内容 + 标准安装说明（Android 覆盖安装签名提示、iOS 未签名需重签、`release-manifest.json` 说明）+ 与上一发布 tag 的完整对比链接（无上一 tag 时省略对比行）； - 给出 `--help` 与明确错误码（文件缺失、段落缺失等）。 | lib/scripts/release_notes.py 仅用标准库；临时副本复跑验证 promote 提升/清空与注释忽略、空 Unreleased 回退不改文档、同 tag 幂等（existing）、extract 提取、正文含安装说明与对比链接（无 prev-tag 省略对比行）、--help 退出码 0、缺文件/缺段落/缺 Unreleased 标题退出码 1 并报明确错误。 |
| A4 | passed | brief.md | A4 `.github/workflows/sync_upstream_build.yml` 的 `release` job：不再使用 `generate_release_notes: true`，改为脚本生成正文后以 `body_path` 创建 GitHub Release；`target_commitish` 指向 `needs.sync.outputs.target_sha`；发布成功后仅当 `RELEASE_NOTES.md` 有变化时以约定提交信息提交并推回目标分支（含 git 身份配置与推送失败处理）；无 Unreleased 内容时输出 warning 但仍发布；既有产物上传、tag 命名与同日 `.N` 后缀规则、权限保持不变。YAML 语法校验通过。 | sync_upstream_build.yml release job 已移除 generate_release_notes，改用脚本生成正文并以 body_path 发布；target_commitish 指向 needs.sync.outputs.target_sha；新增 Generate release body（fallback 时 ::warning:: 仍继续发布）与 Publish release notes（仅 promoted 且 RELEASE_NOTES.md 变化时以约定提交信息提交，配置 git 身份并 fetch+rebase 推送重试一次）；tag 命名/同日后缀、产物上传、权限保持不变；Ruby YAML 解析通过。 |
| A5 | passed | brief.md | A5 `lib/utils/update.dart`：更新弹窗底部链接指向 `${Constants.sourceCodeUrl}/blob/main/RELEASE_NOTES.md`，文案改为查看完整更新公告；弹窗仍展示 Release `body`；`flutter analyze` 不新增 error/warning。 | lib/utils/update.dart 中弹窗底部链接改为 ${Constants.sourceCodeUrl}/blob/main/RELEASE_NOTES.md，文案改为「点此查看完整更新公告」，仍以 data['body'] 展示 Release 正文；flutter analyze（3.50.2）0 error，116 个既有 info/warning，update.dart 无 issue，改动未新增 error/warning。 |
| A6 | passed | brief.md | A6 已发布 GitHub Release 回填：fork 仓库 `v2.2.2+1-20261224`、`v2.2.2+1-20261225`、`v2.2.1+1-20261209`、`v2.2.0+1-20261109`、`v2.2.0+1-20261109.1` 五个 Release 的 body 已更新为与 `RELEASE_NOTES.md` 对应段落一致的公告（含安装说明与完整对比链接），并用 `gh release view` 复核。 | gh release view 复核 5 个已发布 Release：v2.2.2+1-20261224、v2.2.2+1-20261225、v2.2.1+1-20261209、v2.2.0+1-20261109、v2.2.0+1-20261109.1 的 body 与脚本 extract 输出逐一相等，均包含安装说明与对应 compare 链接。 |
| A7 | passed | brief.md | A7 文档：`README.md` 增加「发布与更新公告」维护说明（`RELEASE_NOTES.md` 结构、`[Unreleased]` 写入规则、发布自动提升、同步批次记录改写入 `RELEASE_NOTES.md` 而非 `CHANGELOG.md`）；`specs/release-notes/spec.md` 完整描述上述行为契约；本地验证脚本的提取/提升/空回退/幂等场景与 YAML 校验结果有记录。 | README.md 增加「发布与更新公告」维护说明；specs/release-notes/spec.md 完整描述文档结构、CHANGELOG 处理、脚本行为、工作流步骤、应用弹窗链接、历史回填与维护规则；脚本场景复跑、YAML 校验、flutter analyze 与 Release 回填结果均已有实际记录。 |

## 检查

| Agent 报告的检查 | 结果 | 执行与证据 |
| --- | --- | --- |
| Verifier：RELEASE_NOTES/CHANGELOG 结构与倒序校验 | passed | 解析 RELEASE_NOTES.md：Unreleased 块仅含 HTML 注释占位；版本段顺序为 v2.2.2+1-20261225、v2.2.2+1-20261224、v2.2.1+1-20261209、v2.2.0+1-20261109.1、v2.2.0+1-20261109；每段均有 Added/Changed/Fixed 分组且为中文用户向条目；CHANGELOG.md [Unreleased] 恢复上游占位、仅删除 fork 三批条目。 |
| Verifier：release_notes.py 场景复跑 | passed | 在 /tmp 副本复跑：promote 提升并清空 Unreleased、保留占位注释、忽略注释内容（status=promoted）；同 tag 重跑幂等（status=existing，文档不变）；空 Unreleased 不改文档并输出回退正文（status=fallback，含提示/安装说明/对比链接）；缺段落 extract 退出码 1；AST 确认仅用 argparse/datetime/re/sys/pathlib 标准库。 |
| Verifier：workflow 与 YAML 校验 | passed | 核对 sync_upstream_build.yml release job：无 generate_release_notes，新增脚本生成正文与 fallback warning；Create GitHub Release 使用 body_path 与 target_commitish=needs.sync.outputs.target_sha；Publish release notes 仅在 promoted 且文件变化时以 docs(release): 添加 <tag> 更新公告 提交，含 git 身份与 fetch+rebase 推送重试；权限/产物/tag 规则未改。ruby YAML 解析三个 workflow 通过。 |
| Verifier：应用弹窗与静态检查 | passed | lib/utils/update.dart diff：链接改为 ${Constants.sourceCodeUrl}/blob/main/RELEASE_NOTES.md，文案「点此查看完整更新公告」，仍展示 data['body']；flutter analyze（3.50.2）0 error、116 个既有 info/warning，update.dart 无任何 issue；dart format 差异均为基线已有且不涉及改动块。 |
| Verifier：5 个 GitHub Release 正文复核 | passed | gh release view 重新取回 v2.2.0+1-20261109、v2.2.0+1-20261109.1、v2.2.1+1-20261209、v2.2.2+1-20261224、v2.2.2+1-20261225 的 body，与脚本 extract 生成内容去首尾空白后完全相等，均含安装说明与正确 compare 链接。 |
| Verifier：文档与 README 检查 | passed | README.md 新增「发布与更新公告」小节覆盖 RELEASE_NOTES 结构、Unreleased 写入规则、自动提升、CHANGELOG 不再写 fork 条目；specs/release-notes/spec.md 完整描述文档结构、脚本参数与行为、工作流步骤、弹窗链接、历史回填与后续维护规则。 |

### Builder 报告的证据

以下为 Builder 报告，不等同于 Runtime 检查凭据或独立验收结果。

- release_notes.py 场景验证: passed — python3 lib/scripts/release_notes.py 在 /tmp 样例验证：promote 提升 Unreleased 为新段落并清空（状态 promoted）；同 tag 重跑幂等（状态 existing，文档字节不变、正文一致）；[Unreleased] 为空时不改文档并输出回退公告（状态 fallback；无 --prev-tag 时省略对比行）；extract 输出已有段落正文；文件缺失/段落缺失/缺 Unreleased 标题均退出码 1 且报明确错误；--help 退出码 0。
- 工作流 YAML 解析校验: passed — ruby -ryaml YAML.load_file 解析 .github/workflows/sync_upstream_build.yml、android_reusable.yml、ios.yml 均成功；sync_upstream_build.yml jobs=sync,android,ios,ios-fallback,release。
- 内容断言: passed — python 断言通过：RELEASE_NOTES.md 版本段按 v2.2.2+1-20261225→v2.2.2+1-20261224→v2.2.1+1-20261209→v2.2.0+1-20261109.1→v2.2.0+1-20261109 倒序且含 Unreleased 注释占位；CHANGELOG.md [Unreleased] 恢复上游占位且无 fork 三批条目；workflow 无 generate_release_notes、含 body_path 与 target_commitish；update.dart 链接指向 RELEASE_NOTES.md 且无 commits/main；README 含「发布与更新公告」小节。
- flutter analyze（3.50.2）: passed — /Users/tune/fvm/versions/3.50.2/bin/flutter analyze 退出码 1：0 error，共 116 个既有 info/warning（全仓基线问题）；grep lib/utils/update.dart 无任何 issue，本次改动未新增 error/warning。
- 已发布 GitHub Release 回填与复核: passed — gh release edit --notes-file 更新 v2.2.0+1-20261109、v2.2.0+1-20261109.1、v2.2.1+1-20261209、v2.2.2+1-20261224、v2.2.2+1-20261225 五个 release；gh release view 取回 body 与脚本 extract 产物去首尾空白后逐一相等，均含安装说明与正确 compare 链接。
- 已知限制: 未在 GitHub Actions 实际触发发布流程（避免产生新的 GitHub Release）；workflow 改动通过 YAML 解析与脚本本地场景验证。
- 已知限制: 应用内更新弹窗仍以纯文本渲染 Release body 的 Markdown 内容，本次未改弹窗渲染方式与其它交互。
- 已知限制: 工作区改动尚未提交或推送远端（需经 Comet Archive 或另行授权交付）；已发布 GitHub Release 正文已按 D3 授权回填。

## 阻塞项

- **user**: Verification passed; user acceptance is required before Archive. — next: `await-user`

## 风险与跳过的工作

- 工作流改动未在 GitHub Actions 实际触发（避免产生新的 GitHub Release），通过 YAML 解析与脚本本地场景验证；首次真实发布时需观察 Generate release body 与 Publish release notes 步骤。
- 应用内更新弹窗仍以纯文本渲染 Markdown 公告，本次未改弹窗渲染方式。
- 工作区改动尚未提交或推送远端，待后续交付授权；5 个已发布 Release 正文已按 D3 授权回填。

## 之前的迭代

| 目标周期 | 迭代 | 尝试 | 结果 | 未解决项 | 摘要 | 完成时间 |
| ---: | ---: | ---: | --- | --- | --- | --- |
| 1 | 1 | 1 | pass | — | 全部验收项 A1–A7 通过：RELEASE_NOTES.md 建立并完成历史归位，脚本与发布工作流改造验证通过，应用弹窗链接与 README/spec 更新完成，5 个已发布 Release 正文回填并与文档一致。 | 2026-12-25T14:19:15.036Z |



## 结论

全部验收项 A1–A7 通过：RELEASE_NOTES.md 建立并完成历史归位，脚本与发布工作流改造验证通过，应用弹窗链接与 README/spec 更新完成，5 个已发布 Release 正文回填并与文档一致。
