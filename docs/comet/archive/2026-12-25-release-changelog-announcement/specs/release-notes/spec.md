# Release 更新公告与更新文档（完整目标规格）

本规格描述归档后 `release-notes` 能力的完整行为：fork 专属的更新公告文档、发布脚本、GitHub Release 公告生成与历史回填、应用内更新弹窗链接、以及后续维护规则。

## 能力概述

- fork 在仓库根目录维护 `RELEASE_NOTES.md` 作为唯一更新文档与发布公告事实源，格式遵循 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)：顶部 `## [Unreleased]` 累积下一次发布的条目，下方按倒序排列每个已发布版本的独立段落。
- 上游维护的 `CHANGELOG.md` 继续随 `git merge upstream/main` 合并，fork 不再向它写入 fork 条目；`CHANGELOG.md` 的 `## [Unreleased]` 保持上游占位文本。
- 发布工作流（`.github/workflows/sync_upstream_build.yml` 的 `release` job）在创建 GitHub Release 时调用脚本，把 `[Unreleased]` 自动提升为新版本段落并把该段落（加安装说明与对比链接）写入 Release 正文；应用内更新弹窗因直接渲染 Release `body` 而自动展示公告。
- 已发布的 `v2.2.2+1-20261224`、`v2.2.2+1-20261225`、`v2.2.1+1-20261209`、`v2.2.0+1-20261109`、`v2.2.0+1-20261109.1` 五个 Release 已回填为与 `RELEASE_NOTES.md` 对应段落一致的公告。

## `RELEASE_NOTES.md` 文档结构

### 整体布局

1. 一级标题 `# 更新公告` 与简短维护说明（格式来源 Keep a Changelog、发布时由工作流自动提升 Unreleased）。
2. `## [Unreleased]` 区块紧跟在说明之后，区块内仅保留一条 HTML 注释占位，说明下次发布前按 `Added / Changed / Fixed` 分组记录用户可见变更、发布时自动提升并清空。
3. 其后为各版本段落，按发布时间倒序（最新在前），每节标题格式固定为 `## [<release-tag>] - YYYY-MM-DD`，其中 `<release-tag>` 是实际 GitHub Release tag（如 `v2.2.2+1-20261224`），日期为 ISO 8601 `YYYY-MM-DD`。
4. 版本段落内的变更按 Keep a Changelog 分类分组：`### Added`、`### Changed`、`### Fixed`（必要时可用 `### Deprecated`、`### Removed`、`### Security`）；没有内容的分类不保留空标题。
5. 条目面向用户用中文描述可观察行为（每条以加粗短标题开头，必要时补充说明或 `（#关联）`），不得直接堆砌 commit subject、合并记录或内部重构细节。
6. 版本段落可以有一段简短的本版说明（可选），位于分类标题之前。

### 文档中包含的版本段落

- `v2.2.2+1-20261225`：同版本重发说明（修复 iOS 构建在 `macos-26` runner 容量不足时未自动回退 `macos-15` 的问题后重新构建，更新内容与 `v2.2.2+1-20261224` 相同）。
- `v2.2.2+1-20261224`：同步上游 2.2.2 批次（2026-12-24），原 `CHANGELOG.md` `[Unreleased]` 中「同步上游 2.2.2 批次」内容整理为分类条目（含上游新增/修复、双指手势与 CDN 融合、工具链与依赖变化、保留项说明）。
- `v2.2.1+1-20261209`：同步上游 2.2.1 批次（2026-12-09）及 fork 保留项说明。
- `v2.2.0+1-20261109.1`：修复悬浮底栏尺寸与上游不一致（还原上游固定格宽与指示器形状，保留三种显示模式）。
- `v2.2.0+1-20261109`：同步上游 2.6.2 批次（2026-11-09），原 `CHANGELOG.md` `[Unreleased]` 中「同步上游 2.6.2 批次」内容整理为分类条目（含上游新增/修复、fork 融合说明、依赖变化、保留项说明）。

### `CHANGELOG.md` 处理

- `CHANGELOG.md` 中 fork 写入 `[Unreleased]` 的三批条目（2.2.2、2.2.1、2.6.2）被移除，`## [Unreleased]` 恢复为上游占位文本（`之后规划的功能和修复会记录在这里,等到正式发布后再移到下面对应的版本里（画饼.`）。
- 其余内容保持不变（fork 的 `CHANGELOG.md` 在 `[Unreleased]` 之后为 `## 2.1.6 -[Arcane] - 2026-10-15` 等既有段落，不搬运上游版本段落）。

### 后续维护规则

- 后续任何 fork 改动或上游同步批次，将用户可见变更写入 `RELEASE_NOTES.md` 的 `## [Unreleased]` 对应分类条目；不再向 `CHANGELOG.md` 写入 fork 条目。
- 本规则取代 `upstream-sync` 规格中 2.2.2 批次的「文档记录」场景（写入 `CHANGELOG.md` 的 `[Unreleased]`）；已归档的 2.2.2 批次记录作为历史事实保留。
- `README.md` 的「发布与更新公告」小节向贡献者说明上述结构、写入规范与发布自动提升流程。

## 发布脚本 `lib/scripts/release_notes.py`

### 通用约束

- 仅使用 Python 3 标准库，`python3 lib/scripts/release_notes.py <subcommand>` 可直接运行（GitHub Actions `ubuntu-latest` 无需额外安装依赖）。
- 支持 `--help`；参数或缺文件等错误以非零退出码和清晰错误信息报告。
- 文件写入保持其余内容字节级不变，仅改动目标区块。

### 子命令 `promote`

用途：发布时把 `[Unreleased]` 提升为新版本段落并输出 Release 正文。

参数：

- `--file PATH`：公告文档路径，默认 `RELEASE_NOTES.md`。
- `--tag TAG`：本次发布 tag（必填），如 `v2.2.3+1-20261228` 或 `v2.2.3+1-20261228.1`。
- `--date YYYY-MM-DD`：段落日期，默认当前日期（UTC）。
- `--prev-tag TAG`：上一发布 tag（可选），用于生成完整对比链接。
- `--repo OWNER/NAME`：GitHub 仓库，默认 `tunecc/PiliNara`。
- `--body-out PATH`：公告正文输出文件；省略时写到标准输出。

行为：

1. 先查找文档中是否已存在 `## [<tag>] - <任意日期>` 段落：若存在，则不改动文档，直接输出该段落正文（幂等：工作流重试不会重复创建段落）。
2. 否则定位 `## [Unreleased]` 标题，截取其到下一个二级标题（`## [`）之间的内容；剔除 HTML 注释（`<!-- ... -->`，可跨行）并去除首尾空白。
3. 清理后的 `[Unreleased]` 非空：
   - 在 `[Unreleased]` 区块之后、原第一个版本段落之前插入新段落：

     ```markdown
     ## [<tag>] - <date>

     <清理后的 Unreleased 内容>
     ```

   - 将 `[Unreleased]` 区块内容重置为原有占位注释（标题保留、后接空行与注释），写回文档；
   - 用该段落内容合成公告正文并输出。
4. 清理后的 `[Unreleased]` 为空（仅注释/空白/不存在内容）：
   - 不修改文档；
   - 输出回退公告正文（开头为「本次发布未填写更新公告」引用说明，后接安装说明与对比链接）。

### 子命令 `extract`

用途：从已有版本段落输出公告正文（用于历史回填与校验）。

参数：`--file`、`--tag`（必填）、`--prev-tag`、`--repo`、`--body-out` 同上。

行为：找到 `## [<tag>] - <date>` 段落，取其正文（不含标题行）合成公告正文输出；找不到段落时以非零退出码报错。

### 公告正文格式

由「段落正文 + 标准页脚」组成，顺序固定：

```markdown
<段落正文，去掉 `## [<tag>]` 标题行后的 Markdown 内容>

---

**安装说明**
- Android APK：如与本机已安装版本的签名不同，将无法直接覆盖安装；卸载前请先备份需要保留的数据。
- iOS IPA：为未签名真机包，安装前需要重签。
- 完整提交哈希与构建信息见附件 `release-manifest.json`。
- 完整更新对比：<compare-url>（仅在提供 `--prev-tag` 时输出；`<repo>` 与 `<prev-tag>...<tag>` 拼接为 `https://github.com/<repo>/compare/<prev-tag>...<tag>`）。
```

回退正文在段落正文位置替换为：

```markdown
> 本次发布未填写更新公告（`RELEASE_NOTES.md` 的 `[Unreleased]` 为空），完整提交对比见下方链接。
```

其余页脚一致。

## 发布工作流 `.github/workflows/sync_upstream_build.yml`

### `Determine release tag` 步骤

- 保持既有 tag 计算：`v${version}-$(date +%Y%m%d)`，同日已存在时追加 `.1`、`.2` 等后缀。
- 额外输出：`date`（`YYYY-MM-DD`，与 tag 中日期一致）、`prev_tag`（创建前已存在的最近一个 fork 发布 tag，匹配 `v*` 且为当前提交祖先，用 `git describe --tags --match 'v*' --abbrev=0 HEAD` 取得；取不到时为空）。

### `Generate release body` 步骤（新增）

- 调用 `python3 lib/scripts/release_notes.py promote --file RELEASE_NOTES.md --tag "${{ steps.tag.outputs.tag }}" --date "${{ steps.tag.outputs.date }}" --prev-tag "${{ steps.tag.outputs.prev_tag }}" --repo "${{ github.repository }}" --body-out release-body.md`。
- 当脚本输出回退公告（`[Unreleased]` 为空）时，向 GitHub Actions 输出 `::warning::` 提示本次未填写更新公告，但不使步骤失败。
- 脚本退出码非 0 时步骤失败，不创建空公告的 Release。

### `Create GitHub Release` 步骤

- 移除 `generate_release_notes: true`，改为 `body_path: release-body.md`。
- 明确 `target_commitish: ${{ needs.sync.outputs.target_sha }}`，使 tag 与 Release 指向构建 commit。
- 保持 `tag_name`、`name`、`files: release-assets/*`、`draft: false`、`prerelease: false` 与既有权限（`contents: write`）不变。

### `Publish release notes` 步骤（新增，位于创建 Release 之后）

- 配置 git 身份（`github-actions[bot]` 及其 noreply 邮箱），仅在 `RELEASE_NOTES.md` 相对检出 commit 有变化时执行提交并推回 `needs.sync.outputs.target_branch`。
- 提交信息格式：`docs(release): 添加 ${release_tag} 更新公告`。
- 推送前先 `git fetch` 并 `git rebase origin/<branch>`；`git push origin HEAD:<branch>` 失败时重试一次（rebase 后重推），仍失败则步骤失败（此时 Release 已发布，失败可见并保留可恢复状态）。
- 若脚本未改动文档（无 Unreleased 内容或同 tag 段落已存在），步骤跳过提交与推送。

### 不变项

- 同步合并、版本变化判定、Android/iOS 构建、`release-manifest.json`、tag 命名与同日后缀、artifact 上传与权限模型均不变；`android_reusable.yml` 与 `ios.yml` 的 `tag` 输入发布分支不在本次范围内。

## 应用内更新弹窗 `lib/utils/update.dart`

- 更新弹窗内容仍展示 `data['body']`（即上述生成的公告正文）与 tag 名。
- 底部原先指向 `${Constants.sourceCodeUrl}/commits/main`、文案为「点此查看完整更新(即commit)内容」的按钮改为：
  - 点击跳转 `${Constants.sourceCodeUrl}/blob/main/RELEASE_NOTES.md`；
  - 文案改为「点此查看完整更新公告」。
- 下载按钮逻辑、跳过版本逻辑与其余弹窗行为不变。

## 历史 GitHub Release 回填

- 使用 `lib/scripts/release_notes.py extract` 按对应段落生成正文，通过 `gh release edit <tag> --repo tunecc/PiliNara --notes-file <file>` 更新以下 5 个已发布 Release 的 body：
  - `v2.2.2+1-20261225`
  - `v2.2.2+1-20261224`
  - `v2.2.1+1-20261209`
  - `v2.2.0+1-20261109.1`
  - `v2.2.0+1-20261109`
- 每个 Release 的 `prev-tag` 取发布顺序上的上一个 fork 发布 tag（最早一个若无法确定则省略对比行），确保正文与 `RELEASE_NOTES.md` 段落一致且包含安装说明。
- 回填后用 `gh release view <tag> --json body` 复核内容。
