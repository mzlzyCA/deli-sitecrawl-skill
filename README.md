# 友商每日更新爬取 Skill

把你关注的友商开发者网站（What's New、Release Notes、文档、新闻）每天自动爬一遍：快照存档、差异比对、变更截图，生成全中文可视化看板与月度洞察。零预置：爬哪些厂商、怎么分类打标，全部由你决定。

![每日看板](docs/dashboard.png)
![月度洞察](docs/insights.png)

看板每日按日期归档每家厂商的页面更新，自动打分类标签（模型更新、产品发版、文档改版…），每条更新可直达原站与本地 Diff；月度页自动汇总统计，并展示按标签分组的趋势洞察。

## 开始使用

本仓库是一个 AI Skill：装进 IDE 的 skills 目录后，日常操作全部用对话完成，无需手动改配置文件。

### 1. 安装

放进 Trae 的 `.trae/skills/`（或 Claude Code 的 `.claude/skills/`）：

```sh
git clone https://github.com/mzlzyCA/dev-site-crawler.git .trae/skills/dev-site-crawler
```

Windows 开箱即用；macOS / Linux 需先装 PowerShell 7（`brew install --cask powershell`，或参考 [aka.ms/powershell](https://aka.ms/powershell)）。

### 2. 告诉 AI 你想爬谁（首次必做）

Skill 不预置任何厂商，首次使用时直接对 AI 说，例如：

> 帮我把 https://developer.nvidia.com/whats-new 加进每日爬取，公司名 nvidia
> 再加 Anthropic 的 https://www.anthropic.com/news

AI 会替你改好 `config/sites.json`。之后随时可以「再加一个站点」「暂停追踪 xxx」「把爬取范围扩到整个一级域名」。每个站点可配置：种子 URL、是否顺带爬同域子页面（`crawl` + `maxPages`）、爬取范围（同主机 `host` / 同一级域名 `domain`）。

### 3. 跑一次爬取 & 挂上定时

对 AI 说：

> 跑一下今天的爬取
> 帮我注册每天 02:00 的定时任务，错过的唤醒后补跑

等价的手动命令（Windows / macOS+Linux）：

```powershell
powershell -ExecutionPolicy Bypass -File .trae\skills\dev-site-crawler\scripts\crawl.ps1
powershell -ExecutionPolicy Bypass -File .trae\skills\dev-site-crawler\scripts\install-task.ps1   # 注册定时
```

```sh
sh .trae/skills/dev-site-crawler/scripts/crawl.sh
sh .trae/skills/dev-site-crawler/scripts/install-task.sh   # 可传时间：install-task.sh 03:30
```

跑完打开 `dev-site-crawls/index.html`（每次爬取后自动重建）。首轮抓取只建基线，第二天起才有 diff。卸载定时任务说一声「卸载定时任务」或跑 `uninstall-task.ps1` / `uninstall-task.sh`。

### 4. 自定义分类标签

看板标签可增、可删、可排序，同样对话即可：

> 给看板加一个「安全公告」标签，匹配 CVE、security update 关键词
> 删掉「噪音」标签，把「模型更新」的优先级提到最前

AI 会改 `config/dashboard-strings.json`（标签规则、中文名、优先级都在这里，支持按 URL/路径关键词、diff 新增行关键词、新增行数阈值匹配，同组标签可互斥），重建看板即生效。颜色自动分配，不用管。

### 5. 月度洞察

**每月自动成稿**：月份切换后首次爬取/重建看板时，`build-dashboard.ps1` 会自动为上月写一份事实草稿到 `insights/YYYY-MM.md`（每标签一条：更新条数、涉及厂商、Top 更新），月度页当天就有内容可看，全程无人值守。草稿只写一次，之后永不覆盖。

想要更深入的观点与建议时，让 AI 精修：

> 读这个月的爬取数据与 diff，把 insights/2026-12.md 的草稿精修成带观点与建议的洞察

AI 会按「摘要：…观点：…建议：…」三段结构分标签改写，再重建看板就能在月度页看到。

## 输出目录

默认输出到 Skill 目录上溯四级的 `dev-site-crawls/`（可用 `-OutputRoot` 另指定），首次运行自动创建：

```text
dev-site-crawls/
├── index.html                         # 每日更新看板
├── insights.html                      # 月度统计与洞察看板
├── crawl-YYYY-MM-DD.log               # 每日抓取日志
├── summary/YYYY-MM-DD.md              # 每日更新摘要
├── insights/YYYY-MM.md                # 月度洞察（月初自动草稿，可让 AI 精修）
└── <company>/<site>/
    ├── snapshots/YYYY-MM-DD.md        # 页面快照（保留 60 天）
    ├── changes/YYYY-MM-DD.md          # 有变化时生成的 Diff
    ├── changes/YYYY-MM-DD.png         # 有真实变化时的页面长截图
    ├── latest.md                      # 最新 Diff 基准
    └── pages/<page-slug>/             # 已发现子页面的同类数据
```

## 文件结构

```text
dev-site-crawler/
├── SKILL.md                         # Skill 元数据与完整说明（AI 阅读入口）
├── README.md                        # 本文件
├── docs/                            # 看板截图
├── config/
│   ├── sites.json                   # 爬取站点清单（零预置，由 AI 按对话维护）
│   └── dashboard-strings.json       # 标签规则与看板中文文案
└── scripts/
    ├── crawl.ps1                    # 主抓取、快照、Diff、摘要与清理
    ├── build-dashboard.ps1          # 生成每日和月度 HTML 看板
    ├── crawl.sh                     # macOS/Linux 启动包装与防休眠
    ├── install-task.ps1 / .sh       # 注册每日定时任务
    └── uninstall-task.ps1 / .sh     # 卸载定时任务
```

## 已知限制

- 基于页面 HTML 提取的轻量抓取，不是完整浏览器爬虫；依赖 JS 渲染的页面只能抓到初始 HTML（截图尽力补偿）。
- 子页面从种子页发现且受 `maxPages` 上限约束，是**有界**爬取；复杂站点可多配几个种子页。
- 分类与中文翻译靠规则匹配，新厂商专有名词可能需要补一条规则（对话即可）。
- 数据与报告都在本地输出目录；跨机器共享、云端调度需自行部署。
- 请仅配置有权访问且允许自动抓取的公开页面，遵守目标网站使用条款。
