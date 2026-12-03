# 运维老张的笔记本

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

```bash
git add -A
git commit -m "post: 新文章标题"
git push origin main
```

push 后 GitHub Actions 会自动构建并部署到 GitHub Pages（见 `.github/workflows/deploy.yml`）。

## 首次配置清单

推送前请修改以下占位内容：

- [ ] `hugo.toml` → `baseURL` 改为 `https://<username>.github.io/`
- [ ] `hugo.toml` → `params.socialIcons` 里的 GitHub 链接
- [ ] `hugo.toml` → `params.editPost.URL` 里的仓库地址
- [ ] `hugo.toml` → `title` / `params.description` / `params.author`
- [ ] `content/about.md` → 联系方式与个人介绍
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
