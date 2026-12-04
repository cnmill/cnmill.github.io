#!/usr/bin/env bash
#
# 手动部署脚本
# ------------------------------------------------------------
# 用途：本地构建校验通过后，触发 GitHub Actions 部署到 GitHub Pages。
#       push 代码本身不会触发部署，必须显式执行本脚本。
#
# 用法：
#   ./deploy.sh                 # 部署当前 HEAD
#   ./deploy.sh "改了 SLO 文章"  # 附带部署原因
#   ./deploy.sh --force         # 跳过冷却期检查
#   ./deploy.sh --dry-run       # 只构建校验，不触发部署
#
# 依赖：hugo、gh（GitHub CLI，需已 gh auth login）
# ------------------------------------------------------------

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO_ROOT"

# ============ 配置 ============
COOLDOWN_MINUTES=5          # 冷却期：距上次部署不足该分钟数则拒绝
REASON="manual deploy"
FORCE=0
DRY_RUN=0
STATE_DIR="$REPO_ROOT/.deploy"
LAST_STAMP="$STATE_DIR/last-deploy"

# ============ 颜色 ============
if [[ -t 1 ]]; then
  C_RED=$'\033[31m'; C_GRN=$'\033[32m'; C_YEL=$'\033[33m'
  C_BLU=$'\033[34m'; C_DIM=$'\033[2m'; C_RST=$'\033[0m'
else
  C_RED=''; C_GRN=''; C_YEL=''; C_BLU=''; C_DIM=''; C_RST=''
fi

info()  { printf '%s→%s %s\n' "$C_BLU" "$C_RST" "$*"; }
ok()    { printf '%s✓%s %s\n' "$C_GRN" "$C_RST" "$*"; }
warn()  { printf '%s!%s %s\n' "$C_YEL" "$C_RST" "$*"; }
die()   { printf '%s✗%s %s\n' "$C_RED" "$C_RST" "$*" >&2; exit 1; }

# ============ 参数解析 ============
while [[ $# -gt 0 ]]; do
  case "$1" in
    --force|-f)   FORCE=1; shift ;;
    --dry-run|-n) DRY_RUN=1; shift ;;
    -h|--help)
      sed -n '3,15p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
      exit 0 ;;
    -*) die "未知参数：$1（用 --help 查看用法）" ;;
    *)  REASON="$1"; shift ;;
  esac
done

# ============ 前置检查 ============
info "检查运行环境"

command -v hugo >/dev/null 2>&1 || die "未找到 hugo，请先安装：brew install hugo"

if [[ $DRY_RUN -eq 0 ]]; then
  command -v gh >/dev/null 2>&1 || die "未找到 gh（GitHub CLI），请先安装：brew install gh"
  gh auth status >/dev/null 2>&1 || die "gh 未登录，请先执行：gh auth login"
fi

# ============ 交互确认 ============
# 非交互环境（CI / 无 TTY）自动视为「否」，避免阻塞
INTERACTIVE=0
[[ -t 0 ]] && INTERACTIVE=1

confirm() {
  local prompt="$1"
  if [[ $INTERACTIVE -eq 0 ]]; then
    warn "非交互环境，自动取消"
    return 1
  fi
  local reply
  read -r -p "$prompt [y/N] " reply
  [[ "$reply" =~ ^[Yy]$ ]]
}

# 必须在 main 分支
BRANCH="$(git rev-parse --abbrev-ref HEAD)"
[[ "$BRANCH" == "main" ]] || die "当前分支为 $BRANCH，请在 main 分支上部署"

# 工作区必须干净：避免部署了未提交的内容
if [[ -n "$(git status --porcelain)" ]]; then
  warn "工作区有未提交的改动，部署的将是远程 HEAD 而不是本地最新内容"
  git status --short | sed 's/^/    /'
  confirm "仍要继续？" || die "已取消"
fi

# 检查本地是否领先远程（未推送的提交不会出现在部署里）
if git rev-parse --verify --quiet origin/main >/dev/null; then
  AHEAD="$(git rev-list --count origin/main..HEAD)"
  if [[ "$AHEAD" -gt 0 ]]; then
    warn "本地领先远程 $AHEAD 个提交，这些改动不会被部署"
    warn "请先执行：git push origin main"
    confirm "仍要继续？" || die "已取消"
  fi
fi

# ============ 冷却期检查 ============
if [[ $FORCE -eq 0 && $DRY_RUN -eq 0 && -f "$LAST_STAMP" ]]; then
  LAST="$(cat "$LAST_STAMP")"
  NOW="$(date +%s)"
  ELAPSED=$(( (NOW - LAST) / 60 ))
  if [[ $ELAPSED -lt $COOLDOWN_MINUTES ]]; then
    REMAIN=$(( COOLDOWN_MINUTES - ELAPSED ))
    warn "距上次部署仅 ${ELAPSED} 分钟，冷却期为 ${COOLDOWN_MINUTES} 分钟"
    warn "还需等待 ${REMAIN} 分钟，或用 --force 跳过"
    exit 1
  fi
  info "距上次部署 ${ELAPSED} 分钟，可部署"
fi

# ============ 本地构建校验 ============
info "本地构建校验（hugo --gc --minify）"
BUILD_LOG="$(mktemp)"
trap 'rm -f "$BUILD_LOG"' EXIT

if ! hugo --gc --minify --cleanDestinationDir >"$BUILD_LOG" 2>&1; then
  printf '%s\n' "$(cat "$BUILD_LOG")" >&2
  die "构建失败，已中止部署"
fi

PAGES="$(sed -n 's/.*Pages[^0-9]*\([0-9][0-9]*\).*/\1/p' "$BUILD_LOG" | head -1)"
PAGES="${PAGES:-?}"
ok "构建通过（${PAGES} 个页面）"

if [[ $DRY_RUN -eq 1 ]]; then
  ok "dry-run 模式：构建正常，未触发部署"
  exit 0
fi

# ============ 触发部署 ============
info "触发 GitHub Actions 部署"
info "原因：${REASON}"
info "提交：$(git rev-parse --short HEAD) $(git log -1 --pretty=%s)"

if ! gh workflow run deploy.yml \
      --ref main \
      -f reason="$REASON" >/dev/null 2>&1; then
  die "触发失败，请检查仓库名与 workflow 文件名（应为 deploy.yml）"
fi

mkdir -p "$STATE_DIR"
date +%s > "$LAST_STAMP"

ok "已触发部署"
printf '%s  %s\n' "$C_DIM" "查看进度：gh run watch 或打开仓库 Actions 页面$C_RST"
printf '%s  %s\n' "$C_DIM" "线上地址：https://cnmill.github.io/$C_RST"
