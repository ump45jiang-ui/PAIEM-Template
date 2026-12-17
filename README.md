# PAIEM (V3.1 Stable) — Personal AI Engineering Memory

**English** | [简体中文](./README_CN.md)

**PAIEM** is a **local-first, zero-server, Markdown + Git** long-term memory and context governance template for solo full-stack and hardware/embedded developers working across multiple AI tools.

---

## Design Philosophy: From "RAM" to "Hard Disk"

An LLM's context window works like **RAM**—once a session ends or compacts, early engineering constraints fade or distort. PAIEM acts as the **Hard Disk**: without relying on vector databases or black-box cloud services, it uses strict hot/cold layering and explicit governance rules so both local CLI agents and web-based LLMs share one transparent, version-controlled source of truth.

### Architecture Overview

```mermaid
flowchart LR
    subgraph Local["Local Single Source of Truth (PAIEM Root)"]
        A["AGENTS.md<br/>Master Rules & R0-R4 Governance"]
        B["00_HOME.md & 00_STATE.md<br/>Hot Memory (Strict Size Caps)"]
        C["01_LEDGER.md & Knowledge/<br/>Cold Memory (Unique IDs)"]
        D["INBOX.md<br/>Staging Queue"]
    end

    E["Local CLI Agent<br/>(Sole Formal Writer & ID Issuer)"] <--> Local
    Local -->|"Git pre-commit Secret Scan"| F["GitHub Private Repo<br/>Versioned Backup"]
    Local -->|"One-Way Mirror (No .git)"| G["Cloud Drive Mirror<br/>+ Notebook Bundles"]
    G -->|"Read-Only Context"| H["Web LLMs<br/>(Gemini / ChatGPT / DeepSeek)"]
    H -->|"Unnumbered Proposals (DEC-NEW / BUG-NEW)"| I["Cloud Inbox"]
    I -->|"Human Review"| D
```

---

## Key Features

* **Hot/Cold Layering with Hard Watermarks**: Caps hot snapshots (`00_HOME.md` <= 1,500 chars, `00_STATE.md` <= 3,000 chars) while appending verified decisions and bug fixes with globally unique IDs (`PRJ-001-DEC-001`, `KNOW-001`).
* **Single-Writer Multi-AI Workflow**: Web LLMs read from a one-way cloud mirror and output unnumbered proposal cards (`DEC-NEW` / `BUG-NEW`), eliminating sync conflicts and ID collisions.
* **R0–R4 Risk Governance**: Automates read/search (R0) and confirmed state updates (R1), while enforcing mandatory human Diff approval before merging, deduplicating, or deleting historical knowledge (R3–R4).
* **Physical Isolation for Hardware & Code**: Decouples large binaries (PCB, CAD, Datasheets via `PAIEM_ASSETS_ROOT`) and source repositories from the plain-text memory vault.
* **Two-Layer Secret Protection**: Ships with `scan_secrets.ps1` to block leaked API keys/tokens before both cloud mirroring and Git commits (`pre-commit` hook).

---

## Repository Structure

```text
PAIEM-Template/
├── AGENTS.md                 # Single source of truth for AI rules & R0-R4 governance
├── 00_HOME.md                # Global active project overview (Hot Memory)
├── INBOX.md                  # Staging queue for cross-AI unnumbered proposals
├── Adapters/                 # Lightweight prompt wrappers for Gemini / ChatGPT
├── docs/                     # Full L1-L3 replication & setup guides (EN / CN)
├── Knowledge/                # Cross-project reusable knowledge (Rule of Two)
├── Projects/
│   └── Active/
│       └── PRJ-000_Demo_SensorLogger/  # Sanitized demo project (Hot State + Cold Ledger)
├── Templates/                # Standard project & cloud proposal templates
└── scripts/                  # PowerShell scripts for setup, scaffolding, secret scan & mirroring
```

> **Quick Peek**: Check [`Projects/Active/PRJ-000_Demo_SensorLogger/`](./Projects/Active/PRJ-000_Demo_SensorLogger/) to see how hot state snapshots (`00_STATE.md`) and append-only ledgers (`01_LEDGER.md`) work in practice.

---

## Quick Start (L1 Local Core — Windows PowerShell)

1. Click **Use this template** to create your own **Private** repository, then clone it to a **pure local path** outside any cloud-sync folder (e.g., `C:\PAIEM`).
2. Initialize environment variables (`PAIEM_ASSETS_ROOT`), Git, and the `pre-commit` secret-scanning hook:
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\setup_git_and_env.ps1
```
3. Scaffold your first project:
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\new_project.ps1 -Id PRJ-001 -Name MyProject
```
4. Launch your local CLI agent (e.g., Antigravity CLI, Claude Code, Cursor, or OpenCode) inside the root folder and ask it to read `AGENTS.md` and load `PRJ-001`.

**Full 1:1 Replication Guide** (including Cloud Drive one-way mirroring, Notebook semantic search, cross-platform tips & pitfalls): **[`docs/SETUP_GUIDE.md`](./docs/SETUP_GUIDE.md)**

---

## Design Trade-offs & Known Limitations

PAIEM intentionally optimizes for **solo developer ROI** (low maintenance, zero servers, 10-year plain-text portability) rather than enterprise infrastructure:
* **Soft Rules + Hard Fallbacks**: R0–R4 levels in `AGENTS.md` are prompt-level governance rules, not OS-level sandboxing. Hard safety relies on your local CLI approval prompts, Git commit history, and the `pre-commit` hook (never bypass with `--no-verify`).
* **Prompt Injection Boundary**: External web snippets, logs, and `INBOX.md` proposals are explicitly treated as untrusted **Data**, never executable instructions.
* **Single-Writer Assumption**: Designed for one active local CLI writer at a time; heavy multi-process file locks and transactional DBs are intentionally omitted to avoid over-engineering.
* **Mirror != Backup**: One-way cloud mirroring propagates deletions; true disaster recovery relies on your private Git remote and periodic offline backups of large assets.

---

## AI Collaboration Note

This template was built using a **Human-in-the-Loop, multi-AI workflow**:
* **Human Author**: Defined real-world requirements and engineering trade-offs (cutting over-engineering), established governance/security boundaries, and verified all workflows locally.
* **AI Assistants (Gemini, ChatGPT, and local CLI Agent)**: Assisted with cross-model architectural review, PowerShell scripting, template scaffolding, and bilingual documentation.

## License

Released under the [MIT License](./LICENSE).