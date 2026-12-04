# 柚子鱼的笔记本

> SRE 实践 · 运维架构 · AI 探索 · 投资思考

基于 [Hugo](https://gohugo.io/) + [PaperMod](https://github.com/adityatelange/hugo-PaperMod) 的个人博客，托管在 GitHub Pages。

## 内容结构

| 目录 | 内容 |
| --- | --- |
| `content/sre/` | SRE 与运维架构：稳定性、可观测性、自动化、容量规划 |
| `content/ai/` | AI 探索：大模型在工程实践中的验证与应用 |
| `content/invest/` | 投资随笔：用投资思维理解商业与价值 |
| `content/about.md` | 关于我 |
| `content/search.md` | 站内搜索 |

## 本地开发

```bash
# 首次克隆需要拉取子模块（主题）
git clone --recurse-submodules <repo-url>

# 已有克隆时补拉主题
git submodule update --init --recursive

# 本地预览（热重载）
hugo server -D --buildDrafts
# → http://localhost:1313
```

### 写新文章

```bash
hugo new content sre/my-topic.md
```

Archetype 已预置标题、日期、作者、标签、分类及 `<!--more-->` 摘要分隔符。

### 发布流程

**部署是手动的**——push 代码只更新仓库，不会触发部署，避免频繁发布。

```bash
# 1. 提交并推送代码
git add -A
git commit -m "post: 新文章标题"
git push origin main

# 2. 显式触发部署
./deploy.sh "新文章：xxx"
```

`deploy.sh` 会依次做：环境检查 → 分支/工作区/远程同步校验 → 冷却期检查 → 本地构建校验 → 触发 GitHub Actions 部署。

| 命令 | 说明 |
| --- | --- |
| `./deploy.sh` | 部署当前 HEAD |
| `./deploy.sh "原因"` | 附带部署原因（记录在 Actions 日志里） |
| `./deploy.sh --dry-run` | 只做构建校验，不触发部署 |
| `./deploy.sh --force` | 跳过 5 分钟冷却期 |

**前置条件**：`gh` 已登录（`gh auth login`）。冷却期设为 5 分钟，防止连续误触发。

也可以在 GitHub 仓库 → Actions → Deploy to GitHub Pages → **Run workflow** 手动触发。

## 首次配置清单

配置已按 `cnmill` / `eagle.yu` / 柚子鱼 填好，仅需按需调整：

- [x] `hugo.toml` → `baseURL` = `https://cnmill.github.io/`
- [x] `hugo.toml` → `params.socialIcons` 指向 `github.com/cnmill`
- [x] `hugo.toml` → `params.editPost.URL` 指向 `cnmill/cnmill.github.io`
- [x] `hugo.toml` → `title` / `params.author`
- [ ] `content/about.md` → 按需补充个人经历
- [ ] `static/avatar.png`、`static/favicon.ico` → 换成自己的头像

## 目录结构

```
.
├── archetypes/          # 文章模板
├── assets/css/extended/ # 自定义样式
├── content/             # 内容
├── layouts/             # 覆盖主题的模板（含首页栏目卡片）
├── static/              # 静态资源（头像、图标）
├── themes/PaperMod/     # 主题（git submodule）
├── .github/workflows/   # GitHub Pages 自动部署
└── hugo.toml            # 站点配置
```

## 常用命令

```bash
hugo server -D          # 本地预览
hugo build              # 构建到 public/
hugo --gc --minify      # 生产构建（CI 使用）
hugo new content <section>/<name>.md
hugo list all           # 查看所有内容
```

## 技术栈

- Hugo 0.171+ / PaperMod v8
- GitHub Actions 自动部署
- 无 JS 依赖（搜索为 PaperMod 内置的 FlexSearch 实现）
