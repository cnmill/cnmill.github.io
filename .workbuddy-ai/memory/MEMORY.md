# 项目长期记忆 — y-bolg

## 项目性质
个人技术博客仓库，Hugo 静态站点，最终托管于 GitHub Pages 作为个人主页。

## 身份与地址（固定信息）
- 署名 / git 用户名：`eagle.yu`，git email：`ealge.yu@gmail.com`
- 中文网名 / 站点品牌：**柚子鱼**（站点标题「柚子鱼的笔记本」，logo 显示「柚子鱼」）
- GitHub 主页：**https://github.com/cnmill**
- 仓库：`git@github.com:cnmill/cnmill.github.io.git`（用户主页仓库）
- 站点地址：**https://cnmill.github.io/**

## 人设定位（写文章的出发点）
具备工程思维的技术实践者：用 AI 探索新技术，用投资思维理解商业与价值。
三个内容支柱：
- **SRE / 运维架构** —— 稳定性、可观测性、自动化、容量与成本
- **AI 探索** —— 把大模型当工程工具，验证边界而非吹捧
- **投资随笔** —— 用投资思维理解商业与价值（声明不构成投资建议）

## 技术栈与约定
- Hugo 0.171+ / PaperMod v8（theme 为 git submodule）
- 语言 zh-cn；站点配置集中在 `hugo.toml`
- **部署：手动触发，push 不自动部署**（用户要求，防止频繁发布）
- 目录约定：`content/{sre,ai,invest}/` 存文章，`layouts/` 覆盖主题模板，`assets/css/extended/custom.css` 存自定义样式

## 部署机制（重要）
- `.github/workflows/deploy.yml` 仅保留 `workflow_dispatch`，**已移除 push 触发**
- `deploy.sh` 为部署钩子：环境检查 → 分支/工作区/远程同步校验 → 5 分钟冷却期 → 本地构建校验 → `gh workflow run` 触发
- 前置依赖：`gh auth login`（当前未登录，首次部署前需执行）
- 支持 `--dry-run`（只构建）、`--force`（跳过冷却期）
- `.deploy/last-deploy` 存冷却期时间戳，已加入 .gitignore
- 非交互环境（无 TTY）自动取消确认，避免阻塞

## 写作风格约定
参考 `content/sre/slo-error-budget.md` 等示例文章：
1. 开头用一个具体场景/痛点切入，而不是定义概念
2. 正文用表格、代码块、PromQL/命令等具体形式落地
3. 结尾给出「判断标准」或「清单」，而不是泛泛总结
4. 明确写出方法的**不适用边界**（如 AI 不可靠的场景、投资的纪律约束）

## 注意事项
- Hugo 0.171：`languageCode` 已废弃，用 `locale`
- `params.socialIcons` 用数组表语法，不要嵌套子表
- 改 `hugo.toml` 的 `baseURL` 时注意：本项目是用户主页仓库（`cnmill.github.io`），baseURL 为 `https://cnmill.github.io/`，**不带**仓库路径后缀

## 常用命令
```bash
hugo server -D --buildDrafts     # 本地预览 :1313
hugo new content sre/<name>.md   # 新文章
hugo --gc --minify               # 生产构建
./deploy.sh "原因"                # 手动部署（push 不会自动部署）
./deploy.sh --dry-run            # 只校验构建
```
