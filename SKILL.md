---
name: "deli-sitecrawl-skill"
description: "每日定时爬取用户自选生态社区门户的 What's New / Release Notes 内容（站点清单与分类标签零预置，全部由用户在 config 中自行定制）。Invoke when 用户要求定时抓取生态社区站点更新、查看爬取日志、新增/删除爬取站点、自定义看板分类标签、或维护站点配置。"
---

# Deli Sitecrawl Skill

每日定时爬取**用户自选**生态社区门户的 What's New 与 Release Notes 页面，做整页快照 + diff 比对 + 变更页面截图，把"有变化"的内容按日期归档。支持从种子页自动发现并爬取同域子页面。

本 skill 默认**零预置**：不内置任何厂商站点，也不锁死分类标签体系——两者全部外置于 `config/` 下，由用户按需增删（见下文[个性化定制](#个性化定制)）。

## When to Use

- 用户说"跑一下爬取"、"抓一下今天的更新"、"看看厂商有什么新动态"
- 用户要求修改爬取站点列表、调整定时时间、查看爬取日志
- 用户要求"新增/删除爬取的厂商"、"自定义看板分类标签"、"调整标签优先级"
- 用户要求"重跑某天的爬取"、"清空历史快照"
- 用户要求"爬取范围扩到整个一级域名"、"给变更页面截图"

## Architecture

```
.trae/skills/deli-sitecrawl-skill/
├── SKILL.md                          # 本文件
├── config/
│   ├── sites.json                    # 站点配置（公司、URL、提取规则）
│   └── dashboard-strings.json        # 看板中文文案（外置避免 PS5 编码问题）
└── scripts/
    ├── crawl.ps1                     # 主爬取脚本（PowerShell 5 + 7 跨平台）
    ├── build-dashboard.ps1           # 爬取结束后自动重建 HTML 看板（跨平台）
    ├── crawl.sh                      # macOS/Linux 启动包装（定位 pwsh + 防休眠）
    ├── install-task.ps1              # 注册 Windows 任务计划
    ├── uninstall-task.ps1            # 卸载 Windows 任务计划
    ├── install-task.sh               # 注册 macOS LaunchAgent / Linux crontab
    └── uninstall-task.sh             # 卸载 macOS/Linux 定时任务

dev-site-crawls/                       # 数据输出根目录（运行时自动创建）
├── index.html                         # 可视化看板（每次爬取后自动重建）
├── crawl-YYYY-MM-DD.log               # 每日运行日志
├── summary/YYYY-MM-DD.md              # 每日更新汇总（bullet point，方便人看）
├── insights/YYYY-MM.md                # 月度洞察（月初自动生成事实草稿，可由 AI 精修）
└── <company>/                         # 每个站点一个子目录（来自 sites.json 配置）
    └── <site>/
        ├── snapshots/YYYY-MM-DD.md    # 当日整页快照（保留 60 天，自动清理）
        ├── changes/YYYY-MM-DD.md      # 与上一次的差异（仅在有变化时生成）
        ├── changes/YYYY-MM-DD.png     # 变更页面长截图（仅真实内容变更时生成）
        ├── latest.md                   # 最近一次抓取内容（diff 基准）
        └── pages/<page-slug>/          # 子页面数据（crawl=true 时）
            ├── snapshots/ changes/ latest.md
```

## 平台支持

| 平台 | 运行时 | 定时器 | 防休眠 | 截图浏览器 |
|------|--------|--------|--------|-----------|
| Windows | 内置 PowerShell 5 | 任务计划 02:00 | SetThreadExecutionState | Edge / Chrome |
| macOS | 需装 PowerShell 7（`brew install --cask powershell`） | LaunchAgent 02:00（睡眠错过唤醒后补跑） | caffeinate -is | Edge / Chrome for Mac |
| Linux | 需装 PowerShell 7（aka.ms/powershell） | 用户 crontab 02:00（关机错过不补跑） | systemd-inhibit（best-effort） | google-chrome / chromium 等（root 下自动加 --no-sandbox） |
| iOS | 不支持（手机 OS 无法运行定时脚本） | - | - | - |

脚本本体（crawl.ps1 / build-dashboard.ps1）双平台兼容：默认路径用 `/`（Windows 也接受）、GB18030 回退解码在 .NET Core 上先注册 CodePages 提供器、路径正则同时匹配 `\` 与 `/`、防休眠与截图按 `$IsWin / $IsMacOS` 分支处理。

## 默认执行时间

每天 02:00 触发：Windows 由任务计划程序触发 `crawl.ps1`；macOS/Linux 由 `install-task.sh` 注册的 LaunchAgent / crontab 触发 `crawl.sh`（再由它拉起 pwsh 运行 crawl.ps1）。

任务计划已开启防漏抓设置（2026-11-14/15 曾因机器睡眠漏抓）：

- `StartWhenAvailable`：错过 02:00（关机/睡眠）后，开机或唤醒时尽快补跑
- `WakeToRun`：到点唤醒计算机
- 电池模式下也允许启动、运行中切电池不中断
- `S4U` 登录类型：**不管用户是否登录都要运行**，无需存储密码（注册需管理员权限，`install-task.ps1` 会自动弹 UAC 自提升；已在无桌面会话下实测 16 站全部抓取成功）

## 个性化定制

本 skill 的核心理念是「**零预置、全配置**」：不预设任何厂商站点，也不锁死分类标签。所有定制都通过编辑 `config/` 下两个 JSON 文件完成，**无需改任何脚本**。

### 1. 定制要爬取的厂商站点（config/sites.json）

`sites` 数组默认**为空**——你想追踪哪些厂商，完全由你自己决定。往 `sites` 数组里追加条目即可（文件顶部的 `_example` 数组提供了完整示例，复制一条改造成你的目标页面）：

```json
{
  "sites": [
    {
      "company": "myvendor",
      "name": "whats-new",
      "url": "https://developer.myvendor.com/whats-new",
      "crawl": true,
      "maxPages": 6,
      "scope": "host"
    }
  ]
}
```

字段说明见下文[站点配置](#站点配置)。常见操作：

- **新增厂商**：往 `sites` 数组追加一个对象，保存后直接跑一次爬取（或等下一个定时触发）
- **删除厂商**：删掉对应对象即可；`dev-site-crawls/<company>/` 下的历史数据不自动清理，不需要可手动删
- **暂停某个站点**：删掉或注释掉该条目（`sites` 只认数组里的对象，`_example` 等其它字段会被忽略）
- 站点清单为空时运行爬取，脚本会直接报错退出并打印引导信息（提示你编辑 sites.json），不会产生空运行

> 提示：`config/dashboard-strings.json` 里的 `companyNames` / `siteNames` 是可选的中文显示名映射——新增厂商后可顺手加一条（如 `"myvendor": "我的厂商"`），不加则看板显示原始英文标识。

### 2. 定制分类标签（config/dashboard-strings.json 的 `tags` 数组）

看板为每条变更自动打标签（模型更新 / 产品发版 / 文档改版……）。标签体系**可增、可删、可排序**，全部定义在 `dashboard-strings.json` 的 `tags` 数组里，每项字段：

| 字段 | 作用 |
|------|------|
| `key` | 内部标识（小写字母/数字/连字符），同时是月度洞察文件 `## <key>` 分段的键 |
| `name` | 看板上显示的中文名 |
| `match` | 可选，正则数组，对「站点显示名 + URL」文本匹配，任一命中即打标 |
| `added` | 可选，正则数组，对 diff **新增行**拼接文本匹配，任一命中即打标 |
| `minAdded` | 可选整数，新增行数达到该值即打标 |
| `group` | 可选，同 `group` 的标签互斥（同组只取数组顺序里首个命中的），避免一条更新被打多个同类标签 |

**数组顺序即优先级**：主标签展示、看板排序、月度洞察渲染顺序，都按数组先后取。

常见操作：

- **新增标签**：往 `tags` 数组追加一个对象。颜色无需操心——脚本为每个标签自动生成配色（预置 10 色调色板按顺序取用）
- **删除标签**：删掉整个对象。历史数据里旧标签的条目会以灰色兜底样式显示，不报错
- **调整优先级**：移动对象在数组中的位置即可
- **兜底标签**：`fallbackTag` 字段指定未命中任何标签的条目归到哪个标签（默认 `news`）
- **内置标记**：`initial`（首次收录）、`sub`（子页）是 UI 内置标记，不在 `tags` 数组中配置

> 仓库自带一套通用默认标签（模型更新 / 产品发版 / 新产品发布 / 社区 AI 相关 / AI 产品 / 文档改版 / 最新博客 / 活动资讯 / 站点资讯 / 噪音），可按需删改；默认标签的完整匹配规则见该文件内 `_tagsComment` 注释。

### 3. 定制后的验证

改完配置跑一次即可生效，看板会即时反映新配置：

```powershell
powershell -ExecutionPolicy Bypass -File .trae\skills\deli-sitecrawl-skill\scripts\crawl.ps1            # 新站点首跑（建基线）
powershell -ExecutionPolicy Bypass -File .trae\skills\deli-sitecrawl-skill\scripts\build-dashboard.ps1  # 仅重建看板（验证标签改动）
```

## 站点配置

修改 `config/sites.json` 即可增删站点，无需改脚本（默认 `sites` 数组为空，按上文「个性化定制」添加）。每个站点包含：

- `company`：公司归类（用于创建一级子目录）
- `name`：站点标识（用于二级子目录）
- `url`：抓取 URL（种子页）
- `crawl`（可选，默认 false）：`true` 时从种子页提取同域子页面链接并逐页抓取
- `maxPages`（可选，默认 6）：子页面抓取数量上限（不含种子页）
- `scope`（可选，默认 `host`）：子页面链接范围
  - `host`：只爬种子页同主域的链接（如 `developer.nvidia.com` 下的页面）
  - `domain`：爬整个一级域名（registrable domain）下的链接（如 `nvidia.com` 所有子域）

子页面爬取行为：

- 从种子页 HTML 提取所有 `href`，过滤静态资源（css/js/图片/压缩包等）、隐私/登录类页面、锚点与跳转协议链接
- URL 解析为绝对路径后按 scope 过滤、去重、按字母排序（保证每天抓取集合稳定）
- 每个子页面独立维护 `pages/<page-slug>/` 下的 snapshots / changes / latest.md，与种子页同一套 diff + 截图逻辑
- page-slug 由 URL 的 host+path 规范化生成（非字母数字折叠为 `-`，最长 70 字符）
- 子页面间抓取间隔 1 秒（polite pacing）

## Diff 策略

1. 抓取页面 HTML → 转文本（剥 script/style，块级标签转行，多空行折叠）
2. 保存为 `snapshots/YYYY-MM-DD.md`（每日都留快照，不覆盖；快照保留 60 天，到期自动清理，diff 与 latest.md 永久保留）
3. 与 `latest.md` 做行级 diff（按行集合比对，新增行 `+`、删除行 `-`）
4. 若有差异：差异写入 `changes/YYYY-MM-DD.md`，更新 `latest.md`
5. 若无差异：仅留快照，不生成 changes 文件

## 变更截图

页面发生**真实内容变更**（非首次基线抓取）时，自动用 headless Edge/Chrome 截一张长图：

- 输出路径 `changes/YYYY-MM-DD.png`，与当日 diff md 同目录同名
- 浏览器自动定位：优先 Edge（Windows 10/11 自带），其次 Chrome；两者都找不到则记 WARN 跳过截图，不影响 diff
- 参数：`--headless --window-size=1280,2400 --virtual-time-budget=10000`（JS 页面留 10 秒虚拟时间渲染），独立 `--user-data-dir` 避免与日常浏览器会话冲突
- 截图失败（如目标站在该网络不可达）只记 WARN，不影响爬取主流程

### 防假变更机制（重要）

以下机制保证"CHANGE detected"只反映页面真实内容变化：

- **latest.md 只存正文（body-only）**：header 里的 `Fetched` 时间戳不参与 diff，否则每天全站点误报变更
- **自解码原始字节**：不信任 PS5 对 charset 的自动猜测（常猜错产生 mojibake）。从 `RawContentStream` 读原始字节，UTF-8 优先解码，U+FFFD 过多时回退 GB18030，避免中文乱码假 diff
- **不可见字符归一化**：NBSP (U+00A0) → 空格，零宽字符 (U+200B) / BOM 直接删除，避免页面只翻转隐形字符就误报
- **空响应/限流处理**：部分站点（如 intel.cn）限流时会返回 HTTP 200 + 空 body。视为可重试错误：重试 1 次（间隔 8 秒），仍失败则记 `ERROR` 日志并跳过，绝不静默失败
- **重试**：网络异常（超时、连接失败）同样重试 1 次

## 执行命令

### 手动跑一次

```powershell
powershell -ExecutionPolicy Bypass -File .trae\skills\deli-sitecrawl-skill\scripts\crawl.ps1
```

### 注册定时任务

```powershell
powershell -ExecutionPolicy Bypass -File .trae\skills\deli-sitecrawl-skill\scripts\install-task.ps1
```

### 卸载定时任务

```powershell
powershell -ExecutionPolicy Bypass -File .trae\skills\deli-sitecrawl-skill\scripts\uninstall-task.ps1
```

### macOS / Linux

```sh
# 手动跑一次（自动定位 pwsh，macOS 用 caffeinate / Linux 用 systemd-inhibit 防休眠）
sh .trae/skills/deli-sitecrawl-skill/scripts/crawl.sh

# 注册定时任务（macOS: LaunchAgent / Linux: crontab，默认 02:00，可传参改时间）
sh .trae/skills/deli-sitecrawl-skill/scripts/install-task.sh        # 或: install-task.sh 03:30

# 卸载定时任务
sh .trae/skills/deli-sitecrawl-skill/scripts/uninstall-task.sh
```

前置条件：安装 PowerShell 7 —— macOS `brew install --cask powershell`；Linux 参考 https://aka.ms/powershell（apt / dnf / snap / tar.gz）。

### 查看任务状态

```powershell
schtasks /query /tn "DeliSitecrawl-Daily" /v /fo list
```

## Output Format

每个快照文件头部包含元信息：

```markdown
# {site-name}

- URL: https://...
- Fetched: 2026-11-11_02-00-13
- Company: nvidia

---

{页面正文}
```

每个 diff 文件结构：

```markdown
# Diff for {site-name} on 2026-11-11

- URL: https://...
- Compared: 2026-11-11_02-00-13

## Added lines

+ 新增的内容行

## Removed lines

- 被删除的内容行
```

### 每日更新汇总 `summary/YYYY-MM-DD.md`

每天爬取完成后自动生成，按公司分组的 bullet point 总览，方便人快速浏览今日更新要点：

```markdown
# Daily Dev-Site Update Summary - 2026-11-11

- Fetched: 2026-11-11_02-00-13
- Stats: OK=13 FAIL=3 CHANGED=11
- Companies with changes: 7

---

## nvidia

### cuda

- Added CUDA 12.6 Update 3 release notes
- Fixed cuBLAS performance regression on H100
- ... 5 more added lines, see changes/2026-11-11.md

### nim

- New NIM container version 1.3.0 published
- Supported model list updated: added Llama 3.3 70B

## amd

### rocm-release-notes

- ROCm 6.3.1 hotfix released
- ...

## intel

### oneapi-toolkit-rn

- __First-time capture, baseline only, no diff info__
```

要点：
- 只列出 `## Added lines` 区段中长度 ≥5 的行（过滤噪音）
- 每个站点最多展示 20 条，超出会输出 "... N more added lines, see changes/..."
- 首次抓取的站点会标注 `__First-time capture, baseline only, no diff info__`
- 完全无变化的站点不出现在汇总里
- 全英文输出，避免 PowerShell 5 在中文环境下编码问题

### 可视化看板 `index.html`（全中文）

每次爬取结束后（summary 生成之后）自动由 `build-dashboard.ps1` 重建，纯静态无 JS 依赖，浏览器直接打开即可：

- **按日期倒序**：最新日期置顶，当日有真实更新的页面排在前面（按新增行数降序），噪音类条目排最后
- **今日要点**：每日详情块顶部按公司聚合的中文要点总结，每家公司提炼最多 3 条最有价值的更新（模型更新/发版类优先），过滤导航残留、页脚、营销噪音与重复行；保证全中文——可翻译的英文标题经 `zhRules` 译为中文，无法翻译的自动退化为「[标签] + 中文站点名」摘要，不出现裸英文标题
- **每日折叠分组**：最新一天默认展开，其余日期默认收起；每组 summary 行显示"N 个页面有更新 / N 无变化 / N 失败"
- **全中文站点名**：站点名与子页名均转中文（如"NVIDIA 开发者门户 - 博客：xxx"），悬停可查看原始英文标识
- **变更摘要中文化**：从 diff 的 Added lines 蒸馏出的标题级条目自动做规则式翻译（"发布：/弃用：/新增：/现已可用：/教程：如何 …"等），专有名词保留原文；首次抓取的子页显示基线提示
- **分类标签**（规则式，基于路径/URL/新增行关键词自动匹配）：标签体系定义在 `dashboard-strings.json` 的 `tags` 数组，可增可删可排序（详见[个性化定制](#个性化定制)）。默认提供：模型更新 / 产品发版 / 新产品发布 / 社区 AI 相关 / AI 产品 / 文档改版 / 最新博客 / 活动资讯 / 站点资讯 / 噪音；未命中任何标签的条目归入 `fallbackTag`。子页面额外带灰色 `子页` 标识，首次收录带 `首次收录` 标识
- **页面直达图标**：每条变更右侧外部链接图标（↗），点击新标签页打开原始页面；旁边 "Diff →" 链接查看本地差异文件
- **Diff 直达链接**：每条变更可跳转对应的 changes/*.md
- **无变化/失败分组**：每日底部折叠展示，默认收起不占篇幅
- 所有中文文案外置于 `config/dashboard-strings.json`（脚本本体保持 ASCII，规避 PS5 中文编码问题），其中包含：
  - `siteNames`：站点名中文映射（`company/site` → 中文名）
  - `slugRules`：子页 slug → 中文标签的有序正则规则（如 `developer-nvidia-com-blog-xxx` → `博客：xxx`），未命中的走通用清理（去域名前缀/后缀、连字符转空格）
  - `zhRules`：英文标题行 → 中文的有序翻译规则（动词短语前置翻译，专有名词保留）
  - `companyNames` / 标签文案 / 今日要点标题等
  - 新增站点或发现翻译不理想时，直接往对应规则表追加条目即可（靠前的规则优先）
- 手动重建：`powershell -ExecutionPolicy Bypass -File .trae\skills\deli-sitecrawl-skill\scripts\build-dashboard.ps1`

### 月度洞察页 `insights.html`（全中文）

与每日看板同源重建（顶部 tab 互相切换），按月份聚合展示趋势总结：

- **月度统计（自动）**：每月卡片显示"N 个页面有变更 / N 家厂商"徽章 + 标签分布 chips（模型更新 ×N、文档改版 ×N…，按数量降序），从当日 changes 数据实时计算，无需人工维护
- **洞察草稿（自动生成）**：每次重建看板时，凡"已完结月份"（早于当前月份）有变更数据却还没有 `insights/YYYY-MM.md` 的，`build-dashboard.ps1` 会自动写一份**规则式事实草稿**（每标签一条 bullet：更新条数、涉及厂商、新增行数 Top2 更新）；草稿只写一次，文件已存在（含 AI 精修版）永不覆盖。因此每月第一天首次爬取/重建时，上月洞察自动成稿，无需任何人工介入
- **洞察内容（AI 精修）**：前瞻性 bullet 按标签分组，主题贴向生态社区发展方向、AI 时代 UI 改版趋势、Agent 时代信息获取方式；自动草稿只有事实摘要、没有观点与建议，用户希望更深入时可让 AI 基于上月 summary 与 changes 精修 `dev-site-crawls/insights/YYYY-MM.md`，再跑一次 `build-dashboard.ps1` 即可显示
- 洞察文件格式：`## <tag-key>`（如 `## model`、`## aicommunity`，与 dashboard-strings.json 的 tags 键一致）分段，段内每行 `- 中文要点`；未知 key 原样显示，渲染顺序按 tags 数组顺序（即标签优先级）；草稿模板文案（说明行、bullet 格式串）外置于 `dashboard-strings.json`（`insDraftNote` / `insDraftTagFmt` 等）
- **条目撰写规范**：每条按「摘要：…观点：…建议：…」三段结构成文（事实概括 → 趋势判断 → 行动建议），纯中文表达、避免中英夹杂（产品名等专有名词可保留原文）；「摘要：」「观点：」「建议：」三个关键词在页面上自动加粗（关键词表 `insBoldKeys` 外置于 strings）
- 无洞察文件的当前/未来月份显示统计 + "撰写中"提示；月度页面相关文案（标题/副标题/徽章）外置于 `dashboard-strings.json`

## 注意事项

- 跨平台：Windows 用内置 PowerShell 5 即可；macOS/Linux 需 PowerShell 7（pwsh）。脚本不依赖任一版本独有特性
- 启用 TLS 1.2 以避免部分站点握手失败（.NET Core 自行协商，该行等效空操作）
- User-Agent 使用桌面 Chrome UA（部分站点对非常规 UA 返回 403/空响应）
- 抓取超时 60 秒，网络异常或空响应自动重试 1 次，仍失败则记 ERROR 日志跳过，不中断其他站点
- 部分站点（如 Apple Developer）可能依赖 JS 渲染，抓到的是初始 HTML，仅做 best-effort
- 若站点长期 404/403，优先在 `config/sites.json` 换官方可访问的 changelog/release notes URL，而非放宽脚本容错
