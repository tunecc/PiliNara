#!/usr/bin/env python3
"""从 RELEASE_NOTES.md 提升/提取发布公告正文。

发布工作流在创建 GitHub Release 前调用 `promote`：把 `## [Unreleased]`
区块提升为 `## [<tag>] - <YYYY-MM-DD>` 版本段落，并输出可直接作为
GitHub Release 正文的公告（含安装说明与完整对比链接）。历史回填或本地
校验使用 `extract`：按 tag 读取已有版本段落并输出同样的公告正文。

仅使用 Python 3 标准库。
"""

from __future__ import annotations

import argparse
import datetime as dt
import re
import sys
from pathlib import Path

DEFAULT_FILE = "RELEASE_NOTES.md"
DEFAULT_REPO = "tunecc/PiliNara"

UNRELEASED_HEADING_RE = re.compile(r"^## \[Unreleased\][ \t]*$")
SECTION_HEADING_RE = re.compile(r"^## \[")
DATED_HEADING_RE = re.compile(r"^## \[(?P<tag>.+)\] - (?P<date>\d{4}-\d{2}-\d{2})[ \t]*$")
COMMENT_RE = re.compile(r"<!--.*?-->", re.DOTALL)

DEFAULT_UNRELEASED_COMMENT = (
    "<!-- 下次发布前在此按 ### Added / ### Changed / ### Fixed 记录用户可见变更；"
    "发布工作流会自动把本区块提升为版本段落并清空这里。 -->"
)

FALLBACK_TEXT = (
    "> 本次发布未填写更新公告（`RELEASE_NOTES.md` 的 `[Unreleased]` 为空），"
    "完整提交对比见下方链接。"
)

FOOTER_LINES = [
    "---",
    "",
    "**安装说明**",
    "- Android APK：如与本机已安装版本的签名不同，将无法直接覆盖安装；卸载前请先备份需要保留的数据。",
    "- iOS IPA：为未签名真机包，安装前需要重签。",
    "- 完整提交哈希与构建信息见附件 `release-manifest.json`。",
]


class ReleaseNotesError(Exception):
    """可预期的输入或文档结构错误。"""


def _read_lines(path: Path) -> list[str]:
    if not path.is_file():
        raise ReleaseNotesError(f"文件不存在: {path}")
    return path.read_text(encoding="utf-8").splitlines(keepends=True)


def _find_section(lines: list[str], tag: str) -> tuple[int, int] | None:
    """返回标题为 `## [<tag>] - <date>` 的段落行区间 [start, end)。"""
    for i, line in enumerate(lines):
        match = DATED_HEADING_RE.match(line.rstrip("\r\n"))
        if match and match.group("tag") == tag:
            end = len(lines)
            for j in range(i + 1, len(lines)):
                if SECTION_HEADING_RE.match(lines[j]):
                    end = j
                    break
            return i, end
    return None


def _section_body(lines: list[str], start: int, end: int) -> str:
    return "".join(lines[start + 1 : end]).strip("\n")


def compose_body(content: str, tag: str, prev_tag: str | None, repo: str) -> str:
    """按「段落正文 + 标准页脚」合成 Release 公告正文。"""
    footer = list(FOOTER_LINES)
    if prev_tag:
        footer.append(
            f"- 完整更新对比：https://github.com/{repo}/compare/{prev_tag}...{tag}"
        )
    return f"{content.strip()}\n\n" + "\n".join(footer) + "\n"


def _emit(body: str, body_out: str | None, status: str) -> None:
    if body_out:
        Path(body_out).write_text(body, encoding="utf-8")
        # --body-out 时标准输出只打印状态词，方便工作流判断是否回退。
        print(status)
    else:
        print(body, end="")
        print(f"status: {status}", file=sys.stderr)


def cmd_promote(args: argparse.Namespace) -> int:
    path = Path(args.file)
    lines = _read_lines(path)
    tag = args.tag
    date = args.date or dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%d")

    # 幂等：同一 tag 段落已存在时直接输出该段落正文，不改动文档。
    existing = _find_section(lines, tag)
    if existing is not None:
        start, end = existing
        body = compose_body(_section_body(lines, start, end), tag, args.prev_tag, args.repo)
        _emit(body, args.body_out, "existing")
        return 0

    unreleased_idx = None
    for i, line in enumerate(lines):
        if UNRELEASED_HEADING_RE.match(line.rstrip("\r\n")):
            unreleased_idx = i
            break
    if unreleased_idx is None:
        raise ReleaseNotesError(f"{path} 中未找到 `## [Unreleased]` 标题")

    end = len(lines)
    for j in range(unreleased_idx + 1, len(lines)):
        if SECTION_HEADING_RE.match(lines[j]):
            end = j
            break

    block = "".join(lines[unreleased_idx + 1 : end])
    comments = COMMENT_RE.findall(block)
    cleaned_raw = COMMENT_RE.sub("", block)
    cleaned_lines = [line.rstrip() for line in cleaned_raw.strip().splitlines()]
    cleaned = "\n".join(cleaned_lines).strip()

    if not cleaned:
        body = compose_body(FALLBACK_TEXT, tag, args.prev_tag, args.repo)
        _emit(body, args.body_out, "fallback")
        return 0

    placeholder_comments = comments or [DEFAULT_UNRELEASED_COMMENT]

    new_lines = lines[: unreleased_idx + 1]
    if not new_lines[-1].endswith("\n"):
        new_lines[-1] += "\n"
    new_lines.append("\n")
    for comment in placeholder_comments:
        new_lines.append(comment + "\n")
        new_lines.append("\n")
    new_lines.append(f"## [{tag}] - {date}\n\n")
    new_lines.append(cleaned + "\n\n")

    new_text = "".join(new_lines + lines[end:]).rstrip("\n") + "\n"
    path.write_text(new_text, encoding="utf-8")

    body = compose_body(cleaned, tag, args.prev_tag, args.repo)
    _emit(body, args.body_out, "promoted")
    return 0


def cmd_extract(args: argparse.Namespace) -> int:
    path = Path(args.file)
    lines = _read_lines(path)
    section = _find_section(lines, args.tag)
    if section is None:
        raise ReleaseNotesError(f"{path} 中未找到版本段落: {args.tag}")
    start, end = section
    body = compose_body(_section_body(lines, start, end), args.tag, args.prev_tag, args.repo)
    _emit(body, args.body_out, "extracted")
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="从 RELEASE_NOTES.md 提升或提取 GitHub Release 公告正文",
        epilog="错误码：0 成功；1 文件缺失/文档结构或段落缺失；2 参数错误。",
    )
    subparsers = parser.add_subparsers(dest="command", required=True)

    def add_common(sub: argparse.ArgumentParser) -> None:
        sub.add_argument("--file", default=DEFAULT_FILE, help=f"公告文档路径，默认 {DEFAULT_FILE}")
        sub.add_argument("--tag", required=True, help="发布 tag，例如 v2.2.3+1-20261228")
        sub.add_argument("--prev-tag", default=None, help="上一发布 tag，用于生成完整对比链接")
        sub.add_argument("--repo", default=DEFAULT_REPO, help=f"GitHub 仓库 owner/name，默认 {DEFAULT_REPO}")
        sub.add_argument(
            "--body-out",
            default=None,
            help="公告正文输出文件；省略时正文写到标准输出，状态写到标准错误",
        )

    promote = subparsers.add_parser(
        "promote",
        help="把 [Unreleased] 提升为新版本段落并输出公告正文",
        description="把 [Unreleased] 净内容提升为 `## [<tag>] - <date>` 段落并清空 Unreleased；"
        "内容为空时只输出回退正文不修改文档；同一 tag 已存在时幂等输出已有段落正文。",
    )
    add_common(promote)
    promote.add_argument(
        "--date",
        default=None,
        help="段落日期 YYYY-MM-DD，默认当前 UTC 日期",
    )
    promote.set_defaults(func=cmd_promote)

    extract = subparsers.add_parser(
        "extract",
        help="从已有版本段落输出公告正文",
        description="按 tag 读取已有 `## [<tag>] - <date>` 段落并输出公告正文（用于回填与校验）。",
    )
    add_common(extract)
    extract.set_defaults(func=cmd_extract)

    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    try:
        return args.func(args)
    except ReleaseNotesError as exc:
        print(f"错误: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
