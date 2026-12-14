# Dev Site Crawler

面向竞争情报与产品研究的开发者网站更新追踪 Skill。它每天抓取厂商的 What's New、Release Notes、新闻和文档页面；通过页面快照与差异比对识别更新，并把更新整理为每日看板和月度洞察入口。适用于 AI、云服务、芯片、开发工具等需要持续观察公开网站变化的业务场景。

> 当前仓库提供的是本地定时抓取与静态报告工具，不是托管式云服务。月度洞察的观点和建议需由 AI 或研究人员撰写，抓取脚本不会自动生成战略结论。

## 能解决什么问题

友商信息分散在新闻、文档、版本说明和产品子页面中，网站结构层级深、更新频繁，人工逐站检查难以持续，也不容易回到原始页面核实。本工具从配置的种子页出发，可按同主机或同一级域名发现有限数量的子页面，保存每日快照并与上次内容比较；看板提供原站链接、差异文件和快照作为证据，便于追溯与复核。

## 功能

- **每日更新**：每天定时运行；默认本地时间 02:00。Windows 使用任务计划程序，macOS 使用 LaunchAgent，Linux 使用用户 crontab。也可以手动触发。
- **每日看板**：自动生成中文静态 `index.html`，按日期查看有更新、无变化和失败的页面，提供更新摘要、分类标签、原站页面链接及本地 Diff 链接。
- **月度看板与洞察**：自动统计月度更新页面、厂商和标签分布。将研究人员或 AI 撰写的观点放入对应月份的洞察文件，即可在 `insights.html` 展示摘要、观点与建议。
- **多业务定制**：通过 `config/sites.json` 配置公司/产品、种子 URL、子页面范围及数量上限；可用于不同领域和不同厂商。看板中文名称、标签文案及标题翻译规则可在 `config/dashboard-strings.json` 调整。需要新的分类识别逻辑时，可扩展 `scripts/build-dashboard.ps1` 中的规则。
- **更新分类**：看板按规则给更新添加标签，例如模型更新、产品发版、新产品发布、文档改版、社区 AI 相关、AI 产品、博客、活动和站点资讯；分类文案与显示名称支持定制。
- **证据链**：保留每日快照、变化 Diff、抓取日志，真实内容变化时尽力生成页面长截图。每条看板更新可跳回原始网站，也可打开本地 Diff；快照可用于回归比对。
- **多系统支持**：Windows、macOS、Linux。Windows 可使用内置 PowerShell 5；macOS/Linux 需要 PowerShell 7。截图需要系统可用的 Edge 或 Chrome/Chromium。

## 快速开始

### 前置条件

- Windows：PowerShell 5 或更高版本。
- macOS：安装 PowerShell 7，例如 `brew install --cask powershell`。
- Linux：安装 PowerShell 7，参考 [PowerShell 安装说明](https://aka.ms/powershell)。
- 可访问目标公开网站的网络。截图为可选功能；未找到浏览器或截图失败不会中断主要抓取和 Diff。

将仓库放到 Skill 目录（例如 `.trae/skills/dev-site-crawler/`），或按实际位置调整以下命令。

### 手动抓取

Windows：

```powershell
powershell -ExecutionPolicy Bypass -File .trae\skills\dev-site-crawler\scripts\crawl.ps1
```

macOS / Linux：

```sh
sh .trae/skills/dev-site-crawler/scripts/crawl.sh
```

### 安装每日定时任务

Windows（可能需要管理员权限）：

```powershell
powershell -ExecutionPolicy Bypass -File .trae\skills\dev-site-crawler\scripts\install-task.ps1
```

macOS / Linux（默认 02:00；可传入其他时间，例如 `03:30`）：

```sh
sh .trae/skills/dev-site-crawler/scripts/install-task.sh
# 或 sh .trae/skills/dev-site-crawler/scripts/install-task.sh 03:30
```

### 卸载定时任务

```powershell
powershell -ExecutionPolicy Bypass -File .trae\skills\dev-site-crawler\scripts\uninstall-task.ps1
```

```sh
sh .trae/skills/dev-site-crawler/scripts/uninstall-task.sh
```

定时任务由运行脚本的本地机器执行；机器关机或系统调度器的行为会影响实际运行时间。macOS 睡眠后可补跑，Linux 关机期间错过的任务不会自动补跑。

## 配置

### 站点与子页面

编辑 `config/sites.json` 的 `sites` 数组。每个站点常用字段：

| 字段 | 说明 |
| --- | --- |
| `company` | 厂商或业务分组，用于输出目录 |
| `name` | 站点标识，用于输出目录 |
| `url` | 种子页面 URL |
| `crawl` | 是否从种子页发现并抓取同域子页面，默认关闭 |
| `maxPages` | 最多抓取的子页面数量，不含种子页 |
| `scope` | 子页面范围：`host` 为同主机，`domain` 为同一级域名；默认 `host` |

新增领域时，可添加新的站点配置并为其设置业务分组。子页面发现仅针对种子页提取到的链接，并受范围与数量上限约束；这是有界抓取，不保证遍历网站所有层级。请仅配置有权访问且允许自动抓取的页面，并遵守目标网站的使用条款及访问限制。

### 看板文案与标签

编辑 `config/dashboard-strings.json` 可维护站点中文名称、公司名称、标签文案、标题翻译规则及月度看板文案。标签识别由看板构建脚本中的规则完成；若要新增识别条件，请同时调整 `scripts/build-dashboard.ps1`，再检查每日看板结果。

### 月度洞察

在抓取输出目录的 `insights/YYYY-MM.md` 中按标签编写洞察，标签 key 对应 `dashboard-strings.json` 中的标签配置。每条建议采用「摘要：…观点：…建议：…」结构，例如：

```markdown
## model
- 摘要：本月多个厂商更新了模型能力。观点：竞争重点正从单一模型效果转向平台化能力。建议：评估现有产品的模型接入与迁移成本。
```

随后运行看板构建脚本即可刷新月度页面：

```powershell
powershell -ExecutionPolicy Bypass -File .trae\skills\dev-site-crawler\scripts\build-dashboard.ps1
```

## 输出与证据链

默认输出到 Skill 目录上溯四级的 `dev-site-crawls/`；可在运行 `crawl.ps1` 时通过 `-OutputRoot` 指定其他位置。目录在首次运行时自动创建。

```text
dev-site-crawls/
├── index.html                         # 每日更新看板
├── insights.html                      # 月度统计与洞察看板
├── crawl-YYYY-MM-DD.log               # 每日抓取日志
├── summary/YYYY-MM-DD.md              # 每日更新摘要
├── insights/YYYY-MM.md                # 研究人员/AI 编写的月度洞察
└── <company>/<site>/
    ├── snapshots/YYYY-MM-DD.md        # 页面快照
    ├── changes/YYYY-MM-DD.md           # 有变化时生成的 Diff
    ├── changes/YYYY-MM-DD.png          # 有真实变化且截图可用时生成
    ├── latest.md                      # 最新 Diff 基准
    └── pages/<page-slug>/              # 已发现子页面的同类数据
        ├── snapshots/
        ├── changes/
        └── latest.md
```

每日快照默认保留 60 天并自动清理；Diff 与 `latest.md` 会持续保留。首轮抓取用于建立基线，通常不会生成变化 Diff。页面无法访问、限流或返回空内容时会记录错误并跳过该页面，不会把失败静默当成无变化。

## 项目结构

```text
dev-site-crawler/
├── SKILL.md                         # Skill 元数据、调用场景及详细运行说明
├── README.md                        # 项目介绍、配置、使用及输出说明
├── config/
│   ├── sites.json                   # 厂商、URL 与子页面抓取配置
│   └── dashboard-strings.json       # 看板中文文案、标签与翻译映射
└── scripts/
    ├── crawl.ps1                    # 主抓取、快照、Diff、摘要与清理逻辑
    ├── build-dashboard.ps1          # 生成每日和月度 HTML 看板
    ├── crawl.sh                     # macOS/Linux 启动包装与防休眠
    ├── install-task.ps1             # 注册 Windows 每日任务
    ├── uninstall-task.ps1           # 卸载 Windows 每日任务
    ├── install-task.sh              # 注册 macOS LaunchAgent / Linux crontab
    └── uninstall-task.sh            # 卸载 macOS/Linux 定时任务
```

## 工作流程

1. 读取 `sites.json`，抓取种子页；启用子页面抓取时，按配置范围发现链接并依次访问。
2. 将页面正文标准化后保存快照，并与 `latest.md` 做行级比较；有变化时生成 Diff 并更新基准。
3. 汇总当日变化，刷新每日中文看板；看板构建时按规则分类并链接回来源和 Diff。
4. 月度统计从已有抓取数据汇总；研究者或 AI 整理月度证据、趋势观点和建议，写入洞察 Markdown 后重建看板。

## 已知限制

- 这是基于页面 HTML/文本提取的轻量抓取器，不是完整浏览器爬虫。依赖 JavaScript 才能呈现的页面可能只抓到初始 HTML。
- 子页面只从配置种子页发现，且受 `maxPages` 限制；复杂站点需配置多个种子页以提升覆盖率。
- 分类与中文翻译采用规则匹配，新增站点或特殊术语可能需要补充配置/规则。
- 报告和历史数据保存在本地输出目录；跨机器共享、权限控制与云端调度需由部署环境另行提供。
