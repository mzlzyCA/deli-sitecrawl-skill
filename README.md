# 友商每日更新爬取 Skill

自动抓取你关注的友商开发者动态（What's New、Release Notes、文档、新闻），保存页面快照、高亮变更内容并截取变更画面，最终生成全中文每日看板与月度趋势洞察。

- **完全自定义**：不预置任何厂商和标签。追踪谁、怎么分类，全由你决定。
- **对话式操作**：装好后日常管理靠自然语言对话完成，不用手动改代码或配置文件。
- **双视图呈现**：
  - **每日看板**：按日期归档各家更新，自动打标签（如模型更新、产品发版、文档改版），支持跳转原站与查看本地差异（Diff）。
  - **月度洞察**：自动汇总当月数据，并按标签展示趋势分析。

![每日看板](docs/dashboard.png)
![月度洞察](docs/insights.png)

## 核心功能

### 1. 每日自动与手动更新

每天定时自动抓取监控页面（默认本地时间 02:00），也支持手动触发；Windows 用任务计划程序，macOS 用 LaunchAgent，Linux 用用户 crontab。

### 2. 灵活的更新分类与标签

按规则自动打标（如模型更新、产品发版、新产品发布、文档改版、社区 AI 相关、AI 产品、博客、活动、站点资讯等），标签名称、规则与文案均可自定义。

### 3. 完整证据链与变更留存

每次抓取保留每日快照、变化 Diff 与日志，检测到真实变更时会尽力截取页面长截图；每条更新均可跳转原站或查看本地 Diff，快照可用于回归比对。

### 4. 多系统与运行环境支持

支持 Windows、macOS 和 Linux。Windows 可用内置 PowerShell 5，macOS / Linux 需安装 PowerShell 7；页面长截图需要可用的 Edge 或 Chrome / Chromium。

### 5. 每日看板与月度洞察查看

浏览器打开 `index.html` 即可阅读。每日看板随爬取自动更新，展示今日要点总结、各更新网站的具体更新内容、分类标签与原站跳转；月度洞察每月自动更新，汇总当月统计并由 AI 按标签输出包含「摘要」「观点」「建议」三部分的洞察。

## 快速上手

### 1. 安装 Skill

将仓库克隆到对应 AI 工具的 `skills` 目录中（以下以 Trae 为例，Claude Code 可放入 `.claude/skills/`）：

```bash
git clone https://github.com/mzlzyCA/dev-site-crawler.git .trae/skills/dev-site-crawler
```

Windows 可直接运行；当前 macOS 与 Linux 需先安装 PowerShell 7（可通过 `brew install --cask powershell` 或前往 [aka.ms/powershell](https://aka.ms/powershell) 安装），未来进行 bash 改造。

### 2. 添加要追踪的友商（首次必做）

首次使用没有默认站点，直接用自然语言告诉 AI 你要监控哪些页面即可，例如：

> 「帮我把 `https://developer.nvidia.com/whats-new` 加进每日爬取；再加 Anthropic 的 `https://www.anthropic.com/news`。」

AI 会自动更新 `config/sites.json`。后续随时可以用对话调整，例如「再加一个站点」「暂停追踪 xxx」或「把 xxx 的爬取范围扩大到整个一级域名」。每个站点支持配置种子 URL、是否顺带抓取同域子页面（`crawl` 与 `maxPages`），以及爬取范围限制在同主机（`host`）还是同一级域名（`domain`）。

### 3. 运行爬取与设置定时任务

直接对 AI 说「跑一下今天的爬取」，或「帮我注册每天 02:00 的定时任务，如果电脑休眠错过了，唤醒后自动补跑」。

如需手动执行命令，可使用以下等价脚本：

**Windows (PowerShell)**

```powershell
# 立即执行一次爬取
powershell -ExecutionPolicy Bypass -File .trae\skills\dev-site-crawler\scripts\crawl.ps1

# 注册定时任务
powershell -ExecutionPolicy Bypass -File .trae\skills\dev-site-crawler\scripts\install-task.ps1

# 卸载定时任务
powershell -ExecutionPolicy Bypass -File .trae\skills\dev-site-crawler\scripts\uninstall-task.ps1
```

**macOS / Linux (Shell)**

```bash
# 立即执行一次爬取
sh .trae/skills/dev-site-crawler/scripts/crawl.sh

# 注册定时任务（可指定时间，如 03:30）
sh .trae/skills/dev-site-crawler/scripts/install-task.sh 03:30

# 卸载定时任务
sh .trae/skills/dev-site-crawler/scripts/uninstall-task.sh
```

每次爬取完成后会自动更新看板，打开 `dev-site-crawls/index.html` 即可查看。首次爬取仅建立初始基线，没有历史版本可对比，从第二次爬取起才会生成变更差异（Diff）。

### 4. 自定义分类标签

标签支持新增、删除和调整优先级，同样通过对话完成，例如：

> 「给看板加一个『安全公告』标签，匹配 CVE、security update 关键词」
> 「删掉『噪音』标签，把『模型更新』的优先级调到最高」

AI 会自动修改 `config/dashboard-strings.json` 并重建看板，标签颜色会自动分配。规则支持配置中文显示名称与优先级排序、按 URL 或路径关键词匹配、按 Diff 新增行关键词或新增行数阈值匹配，以及同组标签互斥设置。

### 5. 查看看板与月度洞察

浏览器打开 `dev-site-crawls/index.html` 阅读每日看板：随爬取自动更新，包含今日要点总结和每个更新的网站的具体更新内容，以及更新的内容标签分类，可以跳转到原网站。

月度洞察每月自动更新：月初自动为上月生成事实草稿（汇总当月统计、涉及厂商与 Top 更新），想要更深入的趋势判断时，再让 AI 按标签精修为包含「摘要」「观点」「建议」三部分的洞察即可。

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
