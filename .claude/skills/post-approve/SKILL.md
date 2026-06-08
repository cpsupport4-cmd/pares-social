---
name: post-approve
description: Move a Pares slot's draft into approved state, render the final paste-ready post text, surface a drop-time reminder, AND commit + push the approved files to GitHub. This is the SINGLE commit-and-push point in the system. Run when user says "approve <slot-id>" after the design has been signed off.
---

# post-approve

The handoff between draft and live. Preps everything so the operator can post by hand at the right drop time. **This skill is the SINGLE place in the system that touches git.**

## Repo policy: SINGLE commit-and-push point

- `produce-post` writes drafts locally; never commits.
- `weekly-status` reads locally; never commits.
- **`post-approve` is the ONLY skill that commits + pushes**, and only commits the slot's `approved/*` files.

Git history stays clean — one commit per published post.

## Inputs

- `slot_id` (required) — e.g. `01-mon-hunger`
- `iso_week` (optional, defaults to current ISO week in PHT)
- `variant_index` (optional, default 0) — which of the 4 Canva designs to approve. 0 = primary. Pass `--variant-index 2` to approve variant index 2.
- `caption_edits` (optional) — if provided, overrides the existing `caption.md` before approval
- `skip_push` (optional, default false) — commit locally but don't push. Useful when offline or batching.

## Required tools

- `Read`, `Write`, `Edit`, `Bash`. No MCPs needed.

## Steps

### 1. Resolve paths

- `slot_dir = content/<iso_week>/<slot_id>/`
- `drafts_dir = slot_dir/drafts/`
- `approved_dir = slot_dir/approved/`

### 2. Verify draft exists

- Must have `drafts/draft.json`, `drafts/caption.md`, `drafts/hashtags.md`.
- If anything missing: FAIL with "Draft incomplete for <slot_id> — missing <file>. Run `produce-post <slot_id>` first."

### 3. Read draft.json and resolve variant

- Parse `drafts/draft.json`.
- Find the entry in `canva_designs[]` where `index == variant_index`.
- If `variant_index` was not passed, use the entry where `is_primary: true` (index 0).
- If the selected variant has `status: "banned_phrase"` or `status: "error"`: WARN the operator: "Variant <index> has status '<status>' — it may contain banned phrases or failed generation. Approve anyway? (y/n)" Default: stop.

### 4. Apply caption edits (if any)

If `caption_edits` was supplied:
- Re-run banned-phrase filter from `brand/caption-pool.json` against the edits.
- If clean: overwrite `drafts/caption.md` with the edits.
- If dirty: FAIL with the offending phrase — don't silently strip.

### 5. Build paste-ready post text

Compose `approved/post.md`:

```
<caption from caption.md>

.
.
.

<all hashtags from hashtags.md, space-separated, single line>
```

The three `.` lines create the IG-style gap before hashtags (standard IG convention — hides hashtags below "more").

### 6. Write approved/ files

- Create `approved/` directory if it doesn't exist.
- Write `approved/post.md` (paste-ready post text from Step 5).
- Copy `drafts/draft.json` to `approved/draft.json`, with these updates:
  - `status`: `"approved"`
  - `approved_at_utc`: current ISO8601
  - `approved_variant_index`: `<variant_index>`
  - `approved_canva_edit_url`: `<canva_designs[variant_index].edit_url>`
  - `approved_caption_path`: `approved/post.md`
- Write `approved/.pending` containing the planned drop time (used by `weekly-status`).

### 7. Compute drop-time reminder

- Read `slot.drop_time_pht` from `templates.json` for the matched slot.
- Compute the target datetime: the slot's day in the current `iso_week` at the drop time PHT (UTC+8).
- If target is in the past: flag "DROP WINDOW ALREADY PASSED — post immediately or roll to next week."
- Else: compute `time_until_drop_minutes`.

Drop times to expect: Mon 11:00 PHT · Wed 10:30 PHT · Fri 17:00 PHT.

### 8. Commit and push (SINGLE commit point)

Scope: only the `approved/*` files for this slot.

1. `git add content/<iso_week>/<slot_id>/approved/`
2. `git status` — confirm NOTHING outside `approved/` is staged. If other files are staged: STOP and surface to operator.
3. Commit:
   ```
   Approve <slot.day> <slot.name> — <iso_week>

   Slot:           <slot_id>
   Drop:           <slot.day> <drop_time_pht> PHT
   Canva draft:    <approved_canva_edit_url>
   Source asset:   <source_asset.drive_file_name>
   Variant:        index <variant_index>
   Caption (line 1): "<first line of caption>"
   Approved at:    <approved_at_utc>
   ```
4. If `skip_push` is false: `git push origin main`.
5. Report commit SHA and push result.

If `git push` fails (network, auth, conflict): commit stays local. Surface error verbatim. Operator runs `git push origin main` themselves later.

### 9. Report to user

```
Approved — <slot.day> <slot.name> (<slot_id>, week <iso_week>)

Canva (variant <index>): <edit_url>
Drop time:  <slot.day> <drop_time_pht> PHT (<absolute datetime>)
Time until: <X hours Y minutes> | OR | DROP WINDOW PASSED

Paste-ready post:
  content/<iso_week>/<slot_id>/approved/post.md

Next steps:
  1. Export the approved Canva design as JPG/MP4
  2. Open IG/Meta Business Suite at <drop_time_pht> PHT
  3. Upload the exported asset
  4. Paste post.md content as caption
  5. Publish
  6. Create content/<iso_week>/<slot_id>/approved/.posted to mark it done
```

## Failure modes

| Failure | Surface to user |
|---------|-----------------|
| Draft files missing | Tell user which file; suggest re-running `produce-post`. |
| Selected variant has banned_phrase status | Warn operator; confirm before proceeding. |
| Caption edits hit banned phrase | Show offending phrase; ask user to revise. |
| Drop window passed | Flag clearly — don't auto-roll to next week. Ask user. |
| Already approved | Ask: "Already approved at <timestamp>. Re-approve? (overwrites post.md)" |
| git push fails | Surface error verbatim; leave commit local for operator to push manually. |

## Operator notes

- This skill assumes manual posting via IG/Meta Business Suite. If an IG API / Meta MCP is added later, add a step 8b that calls schedule-post — the rest of the pipeline doesn't change.
- `post.md` is formatted for Instagram. For Facebook or other platforms, adapt the format without changing this skill — those platforms can get a separate re-format step.
- The 3 unselected Canva variants remain in the Pares Canva folder. They're useful for reference but accumulate over time. Consider a periodic cleanup (delete variants older than 30 days) as a future V2 task.
