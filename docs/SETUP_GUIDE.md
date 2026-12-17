# PAIEM V3.1 Stable — 1:1 Replication & Setup Guide

**English** | [简体中文](./SETUP_GUIDE_CN.md) | [Back to README](../README.md)

This guide walks you through replicating the complete PAIEM architecture in three progressive tiers: **L1 (Local Core — Required)**, **L2 (Cloud One-Way Mirror & Proposals — Optional)**, and **L3 (Cold Semantic Search — Optional)**.

> **Platform Note**: Provided helper scripts target **Windows PowerShell**, but the core architecture (`AGENTS.md` + Markdown vault + Git) is 100% OS- and tool-agnostic. macOS/Linux users can replace `robocopy` with `rsync -av --delete --exclude='.git'` and use any CLI/IDE agent.

---

## Prerequisites

1. **Git** installed and configured globally (prevents first-commit failure):
```powershell
git config --global user.name "YourName"
git config --global user.email "you@example.com"
```
2. Any local AI coding agent that reads workspace files (e.g., Antigravity CLI, Claude Code, Cursor, OpenCode, Gemini CLI).
3. *(Optional for L2/L3)* A synced cloud drive desktop client (e.g., Google Drive for Desktop) and a semantic notebook tool (e.g., Gemini Notebook / NotebookLM).

---

## L1: Local Core Vault (Required, ~5 min)

### 1. Create Your Private Repository
* Click **Use this template** on GitHub and **strictly select `Private`**. Never push personal project states or local directory structures to a public repo.
* Clone it to a **pure local path** (e.g., `C:\PAIEM` or `D:\PAIEM`). **Never clone inside Google Drive / OneDrive / iCloud sync folders**, or bidirectional sync will corrupt `.git`.

### 2. Run One-Click Environment & Security Setup
```powershell
cd C:\PAIEM
powershell -ExecutionPolicy Bypass -File .\scripts\setup_git_and_env.ps1
```
**What this does**:
* Creates isolated sibling folders (`Code\` for source repos, `Engineering_Assets\` for large PCB/CAD/Datasheets).
* Sets user environment variable `PAIEM_ASSETS_ROOT`.
* Installs a Git `pre-commit` hook running `scripts\scan_secrets.ps1` to block plaintext API keys/tokens.

### 3. Scaffold Your First Real Project & Verify
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\new_project.ps1 -Id PRJ-001 -Name MyProject
```
*(You may remove the `PRJ-000_Demo_SensorLogger` demo folder once you are familiar with the format.)*

Launch your local CLI agent inside `C:\PAIEM` and send:
> `Read AGENTS.md and load PRJ-001. Register PRJ-001 in 00_HOME.md and Projects/INDEX.md, then report status and wait for confirmation.`

**Verification**: The agent updates the index files, prints the concise 5-part status brief, and **stops without making unrequested edits**.

---

## L2: Cloud One-Way Mirror & Proposal Flow (Optional, ~5 min)

This tier lets web-based LLMs (Gemini / ChatGPT) read your latest project state without causing sync conflicts or ID collisions.

### 1. Prepare Cloud Folders
In your synced cloud drive (e.g., `G:\My Drive\`):
* Create an empty folder named `PAIEM_Mirror` (receives one-way read-only copies).
* **Outside** `PAIEM_Mirror` (at the sibling level), create a blank document named `PAIEM_Cloud_Inbox` (prevents one-way mirroring from wiping your web proposals).

### 2. Dry-Run First, Then Sync
Always preview with `-DryRun` first (`robocopy /L` modifies nothing):
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\sync_mirror.ps1 -MirrorDir "<Your_Cloud_Drive>\PAIEM_Mirror" -DryRun
```
Once the preview looks clean, run the actual sync:
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\sync_mirror.ps1 -MirrorDir "<Your_Cloud_Drive>\PAIEM_Mirror"
```
**Verification**: Inside `PAIEM_Mirror`, confirm `AGENTS.md` and `_Notebook_Bundles\` exist, and **`.git` is completely absent**.

### 3. Configure Web AI Thin Wrappers
Copy the lightweight instructions from `Adapters/` into your Gemini Gem/Skill or ChatGPT Project. Web AIs will only output **unnumbered proposals** (`DEC-NEW` / `BUG-NEW` / `STATE-UPDATE`) to `PAIEM_Cloud_Inbox`, which you bring back to local `INBOX.md` for your local agent to verify and assign official IDs.

---

## L3: Zero-Code Cold Semantic Search (Optional, ~3 min)

`sync_mirror.ps1` preserves full `01_LEDGER.md` history (relying on per-card status tags) while filtering out single-topic knowledge/spec docs whose headers are marked `DEPRECATED` / `SUPERSEDED` / `REJECTED`, packaging them into two clean bundles inside `PAIEM_Mirror\_Notebook_Bundles\`:
* `01_Knowledge_Bundle.md`
* `02_Active_Projects_Bundle.md`

Upload these two files to a dedicated **Gemini Notebook** (or any RAG tool) as a read-only semantic index. Whenever you vaguely remember a past bug or decision, query the notebook to locate the ID, then **always verify against the local Markdown source of truth**.

---

## Common Pitfalls to Avoid

1. **Never bypass the pre-commit hook**: Never run `git commit --no-verify`. Once a secret enters Git history, deleting it in a later commit does not erase it from history.
2. **Mirror != Backup**: Cloud mirroring deletes cloud copies if you accidentally delete a local file. Always push to your **Private Git remote** for real versioned disaster recovery.
3. **Avoid bloated hot files**: Keep `00_HOME.md` <= 1,500 chars and each `00_STATE.md` <= 3,000 chars. Move resolved history to `01_LEDGER.md` and start fresh chat sessions after milestones.