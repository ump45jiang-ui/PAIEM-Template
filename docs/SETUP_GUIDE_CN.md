# PAIEM V3.1 Stable — 1:1 完整复刻与避坑指南

[English](./SETUP_GUIDE.md) | **简体中文** | [返回中文首页](../README_CN.md)

本指南按 **L1（本地核心底座，必选）→ L2（云端单向镜像与提案回流，可选）→ L3（冷库语义检索，可选）** 三个层级，带你 1:1 复刻完整工作流。

> **跨平台说明**：仓库自带脚本默认面向 **Windows PowerShell**，但核心规范（`AGENTS.md` + Markdown 目录 + Git 护栏）完全平台无关。macOS / Linux 用户可用 `rsync -av --delete --exclude='.git'` 替代 `robocopy`，任意 CLI 或 IDE Agent 均可直接使用。

---

## 前置准备

1. **安装 Git 并配置全局身份**（防止初始化脚本在首次提交时卡住）：
```powershell
git config --global user.name "你的名字"
git config --global user.email "你的邮箱"
```
2. 任意支持读取本地工作区文件的 AI 编程工具（如 Antigravity CLI `agy`、Claude Code、Cursor、OpenCode、Gemini CLI 等）。
3. *（仅 L2 / L3 需要）* 云盘桌面同步客户端（如 Google Drive 桌面版）与语义检索笔记本（如 Gemini Notebook / NotebookLM）。

---

## L1：本地核心底座（必选，约 5 分钟）

### 1. 创建你自己的私有仓库
* 点击本模板右上角 **Use this template**，可见性**务必选择 `Private`（私有）**，切勿将真实项目进度或本机路径推到公开仓库。
* 将你的私有仓库克隆到**纯本地非同步目录**（如 `C:\PAIEM` 或 `D:\PAIEM`）。**严禁克隆进 Google Drive / OneDrive / iCloud 同步目录**，否则双向同步极易损坏 `.git` 索引。

### 2. 运行一键环境与安全护栏脚本
```powershell
cd C:\PAIEM
powershell -ExecutionPolicy Bypass -File .\scripts\setup_git_and_env.ps1
```
**脚本会自动完成以下工作**：
* 创建物理隔离的同级目录（`Code\` 放业务代码仓库，`Engineering_Assets\` 放大型 PCB/CAD/Datasheet 二进制资料）。
* 写入用户级环境变量 `PAIEM_ASSETS_ROOT`。
* 安装 Git `pre-commit` 钩子，每次提交前自动运行 `scripts\scan_secrets.ps1` 拦截明文 API Key 与 Token。

### 3. 创建首个真实项目并验证读档
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\new_project.ps1 -Id PRJ-001 -Name MyProject
```
*(熟悉结构后，可随时删除自带的 `PRJ-000_Demo_SensorLogger` 演示项目。)*

在 `C:\PAIEM` 目录下启动你的本地 CLI Agent，发送：
> `请先读取 AGENTS.md 并执行读档 PRJ-001，将 PRJ-001 登记到 00_HOME.md 和 Projects/INDEX.md，汇报完当前状态后立即停手等我确认。`

**验收标准**：Agent 更新两个索引文件、按 5 项清单简明汇报，并**主动停手不擅自改写其他文件**。

---

## L2：云端单向镜像与提案回流（可选，约 5 分钟）

这一层用于让网页端 AI（Gemini / ChatGPT）读取你的最新项目状态，同时彻底杜绝多端并发写冲突与编号撞车。

### 1. 准备云盘目录（注意内外隔离）
在你的云盘同步目录中（例如 `G:\我的云端硬盘\`）：
* 新建空文件夹 `PAIEM_Mirror`（专门接收本地单向镜像）。
* 在 `PAIEM_Mirror` **文件夹外部**（同级位置）新建一份空白云端文档 `PAIEM_Cloud_Inbox`（专门承接网页端 AI 输出的无编号提案，避免被单向镜像覆盖清空）。

### 2. 先预演（-DryRun），再正式同步
首次运行务必加 `-DryRun` 参数预演（底层调用 `robocopy /L`，绝不修改任何文件）：
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\sync_mirror.ps1 -MirrorDir "<你的云盘同步路径>\PAIEM_Mirror" -DryRun
```
核对计划输出无误且密钥扫描通过后，去掉 `-DryRun` 正式执行：
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\sync_mirror.ps1 -MirrorDir "<你的云盘同步路径>\PAIEM_Mirror"
```
**验收标准**：打开云盘里的 `PAIEM_Mirror`，确认存在 `AGENTS.md` 和 `_Notebook_Bundles\`，且**绝对没有 `.git` 隐藏文件夹**。

### 3. 配置网页端 AI 薄壳指令
将 `Adapters/` 目录下的轻量提示词复制到你的 Gemini Skill/Gem 或 ChatGPT Project 中。网页端 AI 严格只读上下文，所有归档建议均以**无编号提案卡片**（`DEC-NEW` / `BUG-NEW` / `STATE-UPDATE`）形式输出到 `PAIEM_Cloud_Inbox`，由你带回本地 `INBOX.md` 交由本地唯一写入者核验并分配正式编号。

---

## L3：零代码冷库语义检索（可选，约 3 分钟）

`sync_mirror.ps1` 在每次同步时会保留 `01_LEDGER.md` 中的全部历史台账（由卡片自身状态标签区分现行与已替代记录），并自动过滤单篇知识/规范文档头部标记为 `DEPRECATED` / `SUPERSEDED` / `REJECTED` 的旧文档，在 `PAIEM_Mirror\_Notebook_Bundles\` 下打包生成两份精简汇总文件：
* `01_Knowledge_Bundle.md`
* `02_Active_Projects_Bundle.md`

将这两份文件上传至你的专属 **Gemini Notebook**（或任意语义检索工具）即可获得零代码 RAG 体验。需要模糊翻旧账时先从 Notebook 查出对应编号，再**务必回到本地 Markdown 原文核实**。

---

## 实测避坑清单

1. **严禁绕过密钥拦截钩子**：提交时绝不要使用 `git commit --no-verify`。密钥一旦写入 Git 历史，即使后续提交删除该行，历史记录中依然可被翻出。
2. **镜像不等于真备份**：单向镜像会把本地误删的文件同步删除，因此日常更新后务必执行 `git commit && git push` 推到你的私有远程仓库做真正的多版本备份。
3. **死守热记忆水位线**：`00_HOME.md` 不超过 1500 字、单项目 `00_STATE.md` 不超过 3000 字；每完成一个小闭环就存档并新开干净对话窗口，防止上下文膨胀和注意力衰减。