# 生态社区友商网站实践

本分支是「友商每日更新爬取 Skill」的一次**真实使用样例**：2026-11-11 ~ 2026-12-15，用 20+ 个种子页追踪 10 家厂商的开发者门户，共 29 个抓取日、累计 313 份变更 Diff、约 72MB 快照与长截图证据，全部原始数据在 `dev-site-crawls/` 目录。Skill 本体与使用说明在 **main 分支**，本分支只多两样东西：这批数据，和这篇实践总结。

![每日看板](docs/dashboard.png)
![月度洞察](docs/insights.png)

## 数据总览

- 时间窗：2026-11-11 ~ 2026-12-15，本地 02:00 定时抓取，共 **29 个抓取日**（错过会自动补跑）。
- 覆盖：**10 家厂商、20 个种子站点**，从种子页自动发现同域子页面，单日最多 **99 页**、其中 30 页检出变更。
- 累积：**313 份变更 Diff**、约 72MB / 2024 个文件（快照 + Diff + 变更长截图）。
- 产出：`index.html` 每日看板、`insights.html` 月度洞察、24 份每日摘要（`summary/`）、29 份抓取日志、2 份月度洞察（`insights/2026-11.md`、`2026-12.md`）。

## 具体爬了什么：站点清单

| 厂商 | 站点 | 种子页 | Diff 数 |
|---|---|---|---|
| NVIDIA | cuda | `docs.nvidia.com/cuda/cuda-toolkit-release-notes` | 103（含 cudnn/developer/llms-txt/nim） |
| NVIDIA | llms-txt | `docs.nvidia.com/llms.txt` | ↑ |
| NVIDIA | nim | `docs.nvidia.com/nim/` | ↑ |
| OpenAI | api-changelog | `platform.openai.com/docs/changelog` | 51（含 news） |
| AMD | rocm-hub | `amd.com/en/developer/resources/rocm-hub` | 43（含 release-notes） |
| AMD | rocm-release-notes | `rocm.docs.amd.com/en/latest/about/release-notes` | ↑ |
| Anthropic | claude-release-notes | `docs.anthropic.com/en/release-notes/overview` | 40（含 news） |
| Apple | developer | `developer.apple.com/` | 33（含 newsroom） |
| 昇腾 | cann-document | `hiascend.com/cann/document` | 17（含 developer-home） |
| Intel | oneapi | `intel.cn/.../oneapi/overview` | 13（另配 oneMKL whatsnew，本期无内容） |
| Qualcomm | ai-hub | `aihub.qualcomm.com/` | 10 |
| Google | gemini-api-changelog | `ai.google.dev/gemini-api/docs/changelog` | 2 |
| 鲲鹏 | devkit-release-notes | `hikunpeng.com/document/detail/...` | 1 |

## 得到的收获：每日更新如何帮你看清社区趋势

- **从"感觉友商在动"变成"哪天、哪个页面、改了哪几行"**。例如 12 月中旬的每日看板，几天内同时看到：Qualcomm AI Hub 上 GenieX 宣布支持 Qwen4-35B-A3B、AMD 博客同日连发四篇（Kria 机器人开发平台开售、Instinct+Helios 可信 AI、Vinci 硬件仿真、AI 助力 AMD IT 迁移）、Anthropic 发布 Claude Opus 5.5。
- **变更按日累积，自动长成月度趋势**。月初自动产出上月洞察草稿：如 11 月洞察直接给出「AMD 围绕 ROCm 10.2 发版，同步推出多篇带完整命令与数据的实操文章」这样的按标签汇总。
- **证据链可回溯**。60 天每日快照 + 变更长截图 + Diff，任何一条结论都能点回原站或本地留档比对（如 AMDGPU 驱动 31.70.1 修复 31.70.0 与 ROCm 10.2.0 配对的已知问题，当天 release-notes 页原文可查）。

## 各家网站自己的趋势（一个月观察）

- **NVIDIA（103 份 Diff，最活跃）**：文档站已是"AI 产品货架"——目录持续冒出 Riva、Dynamo、AIStore、AI Aerial 等新条目；`llms.txt` 机器可读索引单日新增百余行；运维向教程密集上线（AI 工厂部署前验证、BaseOS 10 用户指南）。
- **OpenAI（51）**：API changelog 与新闻室双线高频；OpenAI 学院上线引导式 API 实战训练营；月底与 Anthropic 发布密码学安全联合声明。
- **AMD（43）**："发版 + 配套内容"节奏典型——ROCm 10.2 发版当天即见驱动 hotfix 与多篇实操博客；另有 Kria 机器人平台开售、面向中学生的 Stardance AI 硬件挑战、官方博客披露 MOAT 智能体流水线移植 100+ CUDA 项目。
- **Anthropic（40）**：Claude Opus 5.5 发布页内嵌企业客户证言、模型与定价独立成页高频更新、Chartography 图表理解进能力清单；release notes 文档树多次大改（单日 +277/-812 行）。
- **Apple（33）**：营销官网橱窗式整版轮换，变更多但几乎全是营销内容。
- **昇腾（17）**：CANN 文档页整月基本只有时间戳级微调，实质内容更新很少。
- **Intel（13）**：oneAPI 发版说明与工具箱页条目级小幅增量。
- **Qualcomm（10）**：AI Hub 低频更新，但每条都是新模型上架（GenieX 支持 Qwen4-35B-A3B）。
- **Google（2）/ 鲲鹏（1）**：Gemini API changelog 与 DevKit release notes 本期几乎零变化（仅基线噪音）。

## 月度洞察给出的社区设计启示（主要来自【观点】）

**2026-11（`insights/2026-11.md`）：**

1. 社区内容的价值单元正从"功能说明"转向**"可复现的完整方案"**——ROCm 10.2 发版同步产出带完整命令与数据的实操文章，"拿到就能跑通"是留住开发者的关键。
2. **"给智能体读的站点地图"**（如 NVIDIA llms.txt）正从可选项变成官方基础设施；低精度与多租户已是平台标配能力。
3. 开发者门户与营销官网的**改版节律正在分化**：门户走向增量、可比对、可订阅，官网保持橱窗式整版更换；文档导航深度已超出人工目录，信息架构从树状走向网状。
4. 生态社区的**用户培养明显前移至青少年阶段**——硬件厂商用教育项目换长期心智。
5. 门户信息面指数级增长，人工浏览已无法覆盖——**订阅式获取、智能体代读是必然方向**，内容发布应假设"读者的第一触达来自机器摘要"。

**2026-12（`insights/2026-12.md`）：**

6. 模型发布页正演进为**"信任背书 + 定价 + 能力演示"一体化的电商式落地页**；定价透明化已成行业底线；多模态正从"看图说话"深入到"读图表做分析"。
7. **"智能体执行 + 人工审批"首次成为官方社区叙事的主角**（AMD MOAT）——社区贡献形态将从代码扩展到智能体工作流。
8. **文档目录变更频率就是生态扩张速度的直接读数**——跟踪竞品可直接订阅其产品目录变更；AI 平台栈正从云端推理向物理智能（机器人、边缘）纵深。
9. 文档重心正从功能介绍转向**交付后运维**（验证、升级、故障排查）；"内容先被机器消费、再被人消费"的顺序反转已经发生。
10. 头部厂商开始以**联合署名方式对行业标准发声**（OpenAI × Anthropic 密码学安全联合声明）——新闻室的内容形态正从产品公告扩展为生态立场声明。

## 如何复现 / 复用

- Skill 本体与安装方法见 **main 分支** README；克隆本分支后浏览器直接打开 `dev-site-crawls/index.html`、`dev-site-crawls/insights.html` 即可离线阅读本实践的全部看板。
- 想照着爬一遍：装好 skill 后把上表种子页告诉 AI（"帮我把这些页面加进每日爬取"）即可，配置全由 AI 代改。
