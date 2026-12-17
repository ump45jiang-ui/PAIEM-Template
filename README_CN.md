# PAIEM (V3.1 Stable) — 个人 AI 工程长期记忆架构模板

[English](./README.md) | **简体中文**

**PAIEM (Personal AI Engineering Memory)** 是一套**本地优先（Local-First）、零服务器、纯 Markdown + Git** 的跨平台 AI 长期记忆与上下文治理模板，专为个人全栈及软硬件开发者设计。

---

## 为什么做这套系统？（从“内存”到“硬盘”）

大语言模型的单次对话窗口就像计算机的 **RAM（内存）**——会话结束或上下文压缩后，早期工程约束会丢失或失真。PAIEM 扮演的是 **Hard Disk（硬盘）** 角色：不依赖向量数据库或云端黑盒服务，通过严格的冷热分层与工程护栏，让多个 AI 工具（本地 CLI Agent + 网页端模型）共享同一份透明、可版本追溯的长期记忆。

### 核心架构图

```mermaid
flowchart LR
    subgraph Local["本地唯一权威主库 (PAIEM Root)"]
        A["AGENTS.md<br/>唯一规则源 & R0-R4 权限"]
        B["00_HOME.md & 00_STATE.md<br/>热记忆（严格字数上限）"]
        C["01_LEDGER.md & Knowledge/<br/>冷记忆（全局唯一编号台账）"]
        D["INBOX.md<br/>待审核提案箱"]
    end

    E["本地 CLI Agent<br/>(唯一正式写入与编号分配权)"] <--> Local
    Local -->|"Git pre-commit 密钥拦截"| F["GitHub Private Repo<br/>历史版本真备份"]
    Local -->|"单向只读镜像 (不含 .git)"| G["Cloud Drive Mirror<br/>+ Notebook 语义检索包"]
    G -->|"只读上下文"| H["网页端 AI<br/>(Gemini / ChatGPT / DeepSeek)"]
    H -->|"输出无编号提案 (DEC-NEW / BUG-NEW)"| I["Cloud Inbox"]
    I -->|"人工审核回流"| D
```

---

## 核心工程特性

* **冷热分层与防膨胀水位线**：`00_HOME.md` 限 1500 字、单项目 `00_STATE.md` 限 3000 字；状态快照覆写更新，历史决策与排错以全局唯一编号（如 `PRJ-001-DEC-001`、`KNOW-001`）只追加归档。
* **多 AI 协作与单点写入原则**：网页端 AI 仅通过单向镜像只读上下文，并输出无编号提案卡片（`DEC-NEW` / `BUG-NEW`），彻底避免多端并发写冲突与编号撞车。
* **R0–R4 权限与防篡改治理**：只读/检索全自动（R0）；状态更新与明确拍板的记录先执行后汇报（R1）；**历史知识合并、去重与删除强制人工审核 Diff（R3–R4）**，防止 AI 悄悄删掉关键踩坑经验。
* **软硬件资产物理隔离**：通过环境变量 `PAIEM_ASSETS_ROOT` 将大型 PCB、CAD、Datasheet 等二进制文件、业务源码库与纯文本记忆库三者解耦，保证记忆库轻量可迁移。
* **双层明文密钥拦截**：内置 `scan_secrets.ps1`，在云端镜像同步前与 Git `pre-commit` 提交前自动扫描并阻断 API Key / Token 泄漏。

---

## 目录结构

```text
PAIEM-Template/
├── AGENTS.md                 # 唯一权威行为与权限规范
├── 00_HOME.md                # 全局活跃项目总览（热记忆）
├── INBOX.md                  # 跨平台无编号提案回收站
├── Adapters/                 # 网页端 AI 轻量适配指令（薄壳）
├── docs/                     # 完整 L1-L3 分级复刻与避坑指南（中英双语）
├── Knowledge/                # 跨项目通用知识库（遵循 Rule of Two）
├── Projects/
│   └── Active/
│       └── PRJ-000_Demo_SensorLogger/  # 脱敏演示项目（热状态 + 冷台账样本）
├── Templates/                # 标准项目与云端提案模板
└── scripts/                  # 初始化、新建项目、密钥扫描与单向镜像脚本
```

> **快速预览**：可直接点开 [`Projects/Active/PRJ-000_Demo_SensorLogger/`](./Projects/Active/PRJ-000_Demo_SensorLogger/) 查看热记忆快照（`00_STATE.md`）与只追加台账（`01_LEDGER.md`）的实际样例。

---

## 极速上手（L1 本地核心底座 — Windows PowerShell）

1. 点击本仓库右上角 **Use this template** 创建你的**私有仓库（Private）**，并克隆到**纯本地非同步目录**（例如 `C:\PAIEM`）。
2. 初始化环境变量（`PAIEM_ASSETS_ROOT`）、本地 Git 与 `pre-commit` 密钥拦截钩子：
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\setup_git_and_env.ps1
```
3. 创建你的第一个项目：
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\new_project.ps1 -Id PRJ-001 -Name MyProject
```
4. 在根目录启动你常用的本地 CLI Agent（如 Antigravity CLI、Claude Code、Cursor 或 OpenCode），让它读取 `AGENTS.md` 并执行 `读档 PRJ-001`。

**完整 1:1 复刻指南**（含云盘单向镜像、Notebook 语义检索、跨平台替代方案与实测避坑清单）：**[`docs/SETUP_GUIDE_CN.md`](./docs/SETUP_GUIDE_CN.md)**

---

## 设计取舍与已知边界

PAIEM 刻意追求**个人开发者的长期维护 ROI**（零服务器、低维护成本、十年纯文本可读），而非缩小版企业级平台：
* **软权限约束 + 硬工程兜底**：`AGENTS.md` 中的 R0–R4 属于提示词级行为规范，而非操作系统级强制隔离；硬安全由本地 CLI 人工审批、Git 历史回滚与 `pre-commit` 钩子共同兜底（严禁使用 `--no-verify` 绕过）。
* **数据与指令分离**：外部网页、第三方文档、报错日志与 `INBOX.md` 提案一律视为不可信**数据**，严禁获得修改核心规则或执行命令的权限。
* **轻量单人并发假设**：面向单人开发场景，约定同一时间仅由一个本地 Agent 执行正式写入，刻意省略复杂进程锁与事务引擎以防过度工程。
* **镜像不等于真备份**：单向云盘镜像会同步本地删除操作，真正的灾难恢复依赖私有 Git 远程仓库以及外部大资产的定期离线冷备。

---

## 致谢与 AI 协作说明

本项目在架构设计与落地过程中采用了**多 AI 协作工作流（Human-in-the-Loop）**：
* **人类作者（架构拍板与工程验证）**：负责提出真实跨平台痛点、界定系统边界（裁剪过度工程设计）、制定安全与权限规范，并在 Windows 本地环境完成全部实测与迭代验证。
* **AI 协作者（Gemini / ChatGPT / 本地 CLI Agent）**：参与多视角架构评审、PowerShell 自动化脚本起草、模板结构生成与中英双语文档整理。

## 开源协议

本项目基于 [MIT License](./LICENSE) 开源。