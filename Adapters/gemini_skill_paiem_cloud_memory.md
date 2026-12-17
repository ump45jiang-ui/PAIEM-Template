---
name: paiem-cloud-memory
description: Cloud-side workflow adapter for the PAIEM V3.1 Stable personal engineering memory system. Use whenever the user asks to load project memory ("读档", "读取项目档案"), search historical decisions, bugs, or reusable knowledge ("检索", "查一下之前的决策/排错"), draft or append unnumbered proposals for the cloud inbox ("存档", "整理提案", "写入云端收件箱"), or generate cross-AI handoff summaries ("交接") for their PAIEM knowledge base.
---

# paiem-cloud-memory

Thin cloud-side adapter for the PAIEM V3.1 Stable personal engineering knowledge base. Local Git (`C:\PAIEM`) is the sole authoritative repository, while cloud AI operates strictly as a read-only mirror consumer and unnumbered proposal drafter.

## When to Use

- User starts a new conversation and asks to load project status ("读档", "读取项目档案").
- User asks to search past decisions, bug logs, specs, or reusable engineering knowledge ("检索", "查一下之前为什么...").
- User ends a session and asks to archive conclusions or draft updates ("存档", "整理提案", "写入 PAIEM_Cloud_Inbox").
- User wants a compact handoff summary to switch to local Antigravity CLI, ChatGPT, or DeepSeek ("交接", "生成交接块").

## Core Cloud Boundaries

- **Never treat cloud mirror as a writable main repo**: Google Drive `PAIEM_Mirror` is a one-way read-only mirror of local `C:\PAIEM`. Writing directly into mirror files causes sync overwrites or data loss.
- **Never assign formal sequential IDs**: Only the local authoritative writer knows the latest Git state and allocates formal IDs (`PRJ-xxx-DEC-xxx`, `PRJ-xxx-BUG-xxx`, `KNOW-xxx`, `SYS-DEC-xxx`). Cloud proposals must always use placeholder IDs (`DEC-NEW`, `BUG-NEW`, `KNOW-NEW`, `STATE-UPDATE`) to prevent numbering collisions.
- **Never treat casual ideas as permanent decisions**: Only mark an item as `DECISION` when the user explicitly confirms adopting it. Tentatively trying an option belongs to `TEMPORARY` or `HYPOTHESIS`.
- **Never leak secrets**: Before outputting or writing any proposal, strip API keys (`sk-`, `xai-`, `AIza`), tokens, passwords, and private keys.

## Workflows

### 1. READ (读档)

1. Locate and read `00_HOME.md` and the requested project's `00_STATE.md` from `PAIEM_Mirror` (or user-provided files/Notebook). Do not load the entire knowledge base by default to preserve context budget.
2. If `AGENTS.md` is available in `PAIEM_Mirror`, defer to it as the single source of truth for any updated project rules.
3. Report concisely in Simplified Chinese covering these 5 items:

   - 当前项目状态与关键进度
   - 核心红线与有效约束 (仅限 `ACTIVE` 状态)
   - 当前进行中的任务与模块依赖
   - 未解决的阻塞问题 (Blockers)
   - 下一步建议动作

4. Stop immediately after reporting. Do not start editing code, rewriting specs, or advancing tasks until the user confirms.

### 2. SEARCH (检索)

1. **Fuzzy or cross-topic lookup**: Rewrite colloquial queries into 2 to 3 technical keyword groups, then search the PAIEM Gemini Notebook (or mirror bundles) to retrieve relevant passages and IDs.
2. **Exact ID or full-spec lookup**: Once an ID (e.g., `PRJ-001-DEC-003`, `KNOW-005`) or active spec name is identified, verify details directly against the corresponding file in `PAIEM_Mirror`.
3. **Version filter**: Check status metadata (`DRAFT`, `ACTIVE`, `SUPERSEDED`, `DEPRECATED`). Explicitly warn if a retrieved item is `SUPERSEDED`, `DEPRECATED`, or `未验证`, and never apply obsolete specs as current truth.
4. **Honest fallback**: If no matching record exists, state clearly that no record was found in the mirror or Notebook. Do not fabricate past decisions.

### 3. SAVE / PROPOSE (存档与云端提案)

1. Extract high-value takeaways from the current session and classify each item strictly:

   - `STATE-UPDATE`: Progress changes, completed todos, blockers, or `TEMPORARY` arrangements for `00_STATE.md` (keep `00_STATE.md` under 3000 characters and `00_HOME.md` under 1500 characters).
   - `DEC-NEW`: Explicitly user-confirmed technical decisions (include rejected alternatives, rationale, affected modules, and verification status `已实测` or `未验证`).
   - `BUG-NEW`: Root-cause and verified fix records.
   - `KNOW-NEW`: Cross-project reusable knowledge only when meeting Rule of Two (reused in a second project) or fundamental safety/underlying principle.
   - `NOTE / HYPOTHESIS`: Unverified ideas or temporary remarks for `INBOX.md`.

2. Run a secret check to ensure no credentials, tokens, or sensitive endpoints appear in the draft.
3. Present the structured proposal block to the user first for review.
4. After user confirmation, append to standalone Google Doc `PAIEM_Cloud_Inbox` if accessible, or provide a clean copy-paste block for `C:\PAIEM\INBOX.md`.

### 4. HANDOFF (跨 AI 交接)

Generate a compact Markdown handoff block (under 1000 words) containing project ID, local repo path, current objective, hard boundaries, active decision IDs, open blockers, and exact next step.
