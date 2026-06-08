---
name: weekly-status
description: Read-only dashboard of the current week's Pares posts. Runs scripts/weekly-status.sh which does the file-tree walk in pure bash for token efficiency. Shows Mon/Wed/Fri slot states (draft/approved/posted/missing) plus a today's-nudge. Run when user says "weekly status" or "what's the state of this week".
---

# weekly-status

Pure local read-only dashboard. **Delegates to `scripts/weekly-status.sh`** for token efficiency — that script does the file-tree walk in bash in one invocation instead of Claude orchestrating multiple Read calls.

## Repo policy

This skill does NOT touch git. It only reads.

## Inputs

- **Week** (optional, defaults to current ISO week in Manila): e.g. `2026-W24`
- **`--quiet`** flag (optional): just the status table, no nudges

## Required tools

- `Bash` only.

## Steps

1. Run the script:
   ```bash
   bash scripts/weekly-status.sh [<iso_week>] [--quiet]
   ```
2. Print the output verbatim. **Do not summarize, paraphrase, or improve.** The script's output is the canonical format.
3. If the user asks about a specific slot's draft contents, THEN do a targeted `Read` on that one file. Don't pre-fetch.

## Output (verbatim from script)

```
Weekly status — 2026-W24
Today: Wednesday 2026-06-10 PHT (day 3 of 7)

| Slot                      | Day | State     | Drop (PHT) |
|---------------------------|-----|-----------|------------|
| 01-mon-hunger             | MON | approved  | 11:00      |
| 02-wed-cravings           | WED | draft     | 10:30      | *TODAY*
| 03-fri-gimik              | FRI | missing   | 17:00      |

Drafted: 1/3 · Approved: 1/3 · Posted: 0/3 · Missing: 1/3

TODAY'S NUDGE: 02-wed-cravings has a draft awaiting approval. Run 'approve 02-wed-cravings' once reviewed.
```

## Failure modes

| Failure | Surface to user |
|---------|-----------------|
| Script not found | "scripts/weekly-status.sh not found. Re-run `git pull origin main` or check that the scripts/ folder exists." |
| Week folder missing | The script handles this: outputs "No content folder for <week> yet." Just print it. |
| Script returns non-zero | Print the error verbatim. |
