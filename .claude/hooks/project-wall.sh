#!/bin/bash
# project-wall.sh — PreToolUse: ai-study 세션은 ai-study 밖의 홈 경로에 *쓰지* 못한다
#
# 2026-12-02 유저 결정: "아예 ai-study 만 할 수 있게 해줘 나머지랑은 아예 벽을 쳐야대"
# 2026-12-02 정정: "회사쪽에 쓰기를 하지말라했지 … 읽기는 벽안세워도돼"
#   → 읽기(Read·Glob·Grep·읽기 셸)는 통과. 벽 밖 경로에 대한 쓰기만 차단한다 (exit 2).
#
# 방식: 허용 목록. 홈 디렉터리 아래 경로는 아래 허용 루트 안일 때만 통과.
#       홈 밖 경로(/usr, /opt/homebrew, /var/folders 등 시스템·임시)는 통과.
# 허용 루트:
#   - 이 프로젝트 ($CLAUDE_PROJECT_DIR)
#   - ai-study worktree: /tmp/ai-study-*, ~/orca/workspaces/ai-study/*
#   - 이 프로젝트의 대화기록·메모리: ~/.claude/projects/<이 프로젝트 슬러그>/
#   - 세션 스크래치패드: /private/tmp/claude-*/<슬러그>/ (홈 밖이라 원래 통과)
#   - ~/Downloads (분석 md 보관 규칙 — 메모리 feedback_analysis_md_path)
# 추가 허용이 필요하면 env AI_STUDY_WALL_ALLOW="경로1:경로2" (settings.local.json env 에 둘 것)
# 끄기(비상): AI_STUDY_WALL_OFF=1
#
# 한계 (정직하게): Bash 는 명령 문자열에 *글자로 적힌* 경로만 본다.
#   변수 조합·스크립트 내부 접근·`cd ..` 연쇄는 못 잡는다 → sandbox 설정과 함께 쓴다.

[ "${AI_STUDY_WALL_OFF:-}" = "1" ] && exit 0

source "$(dirname "$0")/lib-hook-input.sh"
hook_read_input

printf '%s' "$HOOK_INPUT" | AI_STUDY_ROOT="${CLAUDE_PROJECT_DIR:-}" python3 -c '
import json, os, re, sys, shlex

home = os.path.expanduser("~")
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(0)
tool = d.get("tool_name", "")
ti = d.get("tool_input", {}) or {}
cwd = d.get("cwd") or os.getcwd()

root = os.environ.get("AI_STUDY_ROOT") or cwd
# worktree 에서 세션을 연 경우에도 정본 루트를 잡는다
root = os.path.realpath(root)
slug = re.sub(r"[^A-Za-z0-9]", "-", os.path.join(home, "Personal", "ai-study"))
slug_here = re.sub(r"[^A-Za-z0-9]", "-", root)

allow = [
    root,
    os.path.join(home, "Personal", "ai-study"),
    os.path.join(home, "orca", "workspaces", "ai-study"),
    os.path.join(home, ".claude", "projects", slug),
    os.path.join(home, ".claude", "projects", slug_here),
    os.path.join(home, "Downloads"),
]
allow += [p for p in os.environ.get("AI_STUDY_WALL_ALLOW", "").split(":") if p]
allow = [os.path.realpath(os.path.expanduser(a)) for a in allow]
tmp_ok = re.compile(r"^(/private)?/tmp/ai-study-[^/]*(/|$)")

def norm(p):
    p = os.path.expandvars(os.path.expanduser(p.strip("\"\x27")))
    if not os.path.isabs(p):
        p = os.path.join(cwd, p)
    return os.path.realpath(os.path.normpath(p))

def blocked(p):
    if not p:
        return False
    n = norm(p)
    if tmp_ok.match(n):
        return False
    # /tmp 아래 다른 프로젝트 worktree (예: /tmp/<다른프로젝트>-<브랜치>) 도 벽 밖
    if re.match(r"^(/private)?/tmp/[^/]+-[^/]+", n) and not n.startswith(("/private/tmp/claude-", "/tmp/claude-")):
        return True
    if not (n == home or n.startswith(home + os.sep)):
        return False
    return not any(n == a or n.startswith(a + os.sep) for a in allow)

hits = []
WRITE_RE = re.compile(r"(>>?|\btee\b|\brm\b|\bmv\b|\bcp\b|\brsync\b|\bmkdir\b|\btouch\b|\bln\b|\bchmod\b|\bchown\b|\btruncate\b|\bsed\s+-i|\bperl\s+-pi|\bgit\b[^;&|]*\b(commit|push|add|rm|mv|checkout|switch|reset|restore|merge|rebase|stash|clean|cherry-pick|revert|tag|branch|worktree|apply|am|pull|fetch|config|init|clone)\b|\bnpm\s+(i|install|ci|uninstall|run)\b|\byarn\b|\bpnpm\b|\bpod\b|\bswift\s+package\b|\bxcodebuild\b|\bmake\b|\bopen\b)")
if tool in ("Read", "Glob", "Grep"):
    sys.exit(0)  # 읽기는 벽 없음
if tool in ("Edit", "Write", "MultiEdit", "NotebookEdit"):
    p = ti.get("file_path") or ti.get("notebook_path")
    if blocked(p): hits.append(p)
elif tool == "Bash":
    cmd = ti.get("command", "")
    # 읽기 전용 셸(cat·ls·grep·git log 등)은 통과 — 쓰기 동사가 있을 때만 경로 검사
    # fd 합치기(2>&1)·/dev/null 버리기는 파일 쓰기가 아니다
    probe = re.sub(r"\d*>>?\s*(&\d+|/dev/null)", " ", cmd)
    if not WRITE_RE.search(probe):
        sys.exit(0)
    # 단독 cp/rsync 는 마지막 인자(목적지)만 쓰기 대상 — 벽 밖에서 가져오는 복사는 읽기다
    m = re.match(r"^\s*(cp|rsync)\b(.*)$", cmd)
    if m and not re.search(r"[;&|>]", cmd):
        try:
            args = [a for a in shlex.split(m.group(2)) if not a.startswith("-")]
        except ValueError:
            args = m.group(2).split()
        if args and not blocked(args[-1]):
            sys.exit(0)
    try:
        toks = shlex.split(cmd, posix=True)
    except ValueError:
        toks = cmd.split()
    # 홈을 통째로 가리키는 단독 "~" 는 경로 인자 자리에서만 본다.
    # (2026-12-02: 정규식·grep 패턴 안의 물결표를 홈으로 오인해 막던 오탐 수정)
    path_cmds = {"ls", "cd", "find", "du", "tree", "cp", "mv", "rm", "tar", "rsync", "cat", "open", "stat", "zip"}
    prev = ""
    for t in toks:
        for part in re.split(r"[=:,;|&<>()]", t):
            part = part.strip("\"\x27")
            if part == "~" and os.path.basename(prev) not in path_cmds:
                continue
            if part.startswith(("~", "/", "$HOME", "${HOME}")) or part.startswith("..") or "/../" in part:
                if blocked(part):
                    hits.append(part)
        prev = t
    # cd 로 벽 밖에 나가는 경우
    for m in re.finditer(r"(?:^|[;&|]\s*)cd\s+([^\s;&|]+)", cmd):
        if blocked(m.group(1)): hits.append(m.group(1))

if hits:
    uniq = sorted(set(hits))[:5]
    sys.stderr.write("🧱 PROJECT_WALL: ai-study 세션은 ai-study 밖에 쓸 수 없다 (읽기는 허용, 2026-12-02 유저 결정)\n")
    for h in uniq:
        sys.stderr.write(f"  - {h}\n")
    sys.stderr.write("쓰기 허용: ai-study 본체·worktree(/tmp/ai-study-*)·이 프로젝트 메모리·~/Downloads.\n")
    sys.stderr.write("다른 저장소에 쓰는 작업은 그 저장소에서 새 세션으로. 우회 시도 금지.\n")
    sys.exit(2)
sys.exit(0)
'
