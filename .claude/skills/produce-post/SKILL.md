---
name: produce-post
description: Produce 4 Canva draft variants + caption + hashtags for a single Pares slot in the current week. Pulls newest matching asset from Drive, generates 4 Canva designs with brand kit. Writes outputs LOCALLY to content/<week>/<slot>/drafts/ — NEVER commits or pushes. Run when user says "produce <slot-id> [for this week]" or as part of daily-check.
---

# produce-post

The workhorse skill. Takes one slot ID, produces one complete review-ready package with **4 design variants** so the designer can pick the strongest layout.

## Repo policy: LOCAL WRITES ONLY

This skill writes `draft.json`, `caption.md`, `hashtags.md` to `content/<week>/<slot>/drafts/` on disk. **It does NOT run `git add`, `git commit`, or `git push`.** Drafts are transient — they're regenerable and shouldn't pollute git history. The `.gitignore` excludes `content/*/drafts/*` so accidental `git add -A` won't catch them either.

The commit-and-push moment for any slot happens in `post-approve` and ONLY for the `approved/*` files. That's the single audit-trail entry per published post.

## Output policy: 4 designs per slot

Every produce-post run materializes **4 Canva designs** in the Pares folder, not 1.

- All 3 Pares slots use `mode: "fresh-generate"` — Canva returns 4 candidates from one `generate-design` call; materialize all 4. They're genuinely different (different crops, layouts, text positions).

The first design (index 0) is the default pick for `post-approve` if the operator doesn't override.

## Inputs

- **Slot ID** (required): one of `01-mon-hunger`, `02-wed-cravings`, `03-fri-gimik`
- **Week** (optional, defaults to current ISO week): e.g. `2026-W24`

## Required tools (run-time)

- Canva MCP: `generate-design`, `create-design-from-candidate`, `upload-asset-from-url`, `move-item-to-folder`, `list-brand-kits`, `get-design-content`
- Google Drive MCP: `search_files`, `get_file_metadata`
- File system: `Read`, `Write`, `Edit`, `Bash`

## Steps

### 1. Read context

- Read `CLAUDE.md` (strategy + voice).
- Read `templates.json` — find the slot config matching the slot ID.
- Read `brand/caption-pool.json` (for caption-library invocation in Step 9).

### 2. Resolve week folder

- Compute current ISO week if not supplied: `<year>-W<week>` (e.g. `2026-W24`).
- If `content/<year>-W<week>/` doesn't exist, copy `content/_template/` to it.
- Define `slot_dir = content/<year>-W<week>/<slot-id>/`.
- If `slot_dir/drafts/draft.json` already exists, ASK the user: "Draft already exists for this slot. Regenerate? (y/n)" Default: stop. Don't silently overwrite.

### 3. Read brief override

- If `slot_dir/brief.md` has content beyond the template default, capture it as `brief_override`.
- If empty / template-default, no override.

### 4. Find newest Drive asset

**For `02-wed-cravings`:** check `BTS & Kitchen` subfolder first. If no new assets found, fall back to `Food Shots`. Record which subfolder was used in `draft.json`.

**For all other slots:** use the slot's `drive_subfolder` from `templates.json`.

- Call Drive `search_files` to list contents of the target subfolder inside parent folder ID from `templates.json → drive.parent_folder_id`.
- Filter by `slot.prefers` (image / video / either).
- Sort by `modifiedTime desc`, pick the newest.
- If no files match: FAIL with `"No assets found in Drive subfolder '<name>'. Drop a file in this folder, then re-run."`

### 5. Verify file is link-shareable

- Call `get_file_metadata` with `fields=permissions,name,mimeType`.
- If permissions don't include `anyone with link viewer` (or higher): FAIL with `"File '<filename>' is not link-shared. In Drive: right-click → Share → 'Anyone with the link → Viewer'. Then re-run."`

### 6. Upload asset to Canva

- For images: build URL `https://lh3.googleusercontent.com/d/<fileId>=w2000`.
- For videos: use the Drive `webContentLink` from metadata.
- Call Canva `upload-asset-from-url`. Capture the returned `asset_id`.
- If upload fails: retry once with the alternate URL pattern. If still failing: FAIL with the exact URL and ask user to verify Drive sharing.

### 7. Fresh-generate path (all Pares slots)

All 3 slots use `mode: "fresh-generate"`.

1. Resolve brand kit ID: read `templates.json → canva.brand_kit_id`. If it's still a placeholder (`[PARES_CANVA_BRAND_KIT_ID]`): call `list-brand-kits` to find the Pares kit and update `templates.json` with the resolved ID.
2. Resolve destination folder ID: read `templates.json → canva.destination_folder_id`. If placeholder: create or find the Pares folder in Canva and update `templates.json`.
3. Build the generation prompt: start with `slot.generation_prompt` from `templates.json`. If `brief_override` is present, append it: `"<generation_prompt>. Additional context: <brief_override>"`.
4. Call `generate-design`:
   - `brand_kit_id`: resolved above
   - `prompt`: composed above
   - `assets`: `[asset_id]` from Step 6
   - `dimensions`: `slot.dimensions` from `templates.json`
5. Receive 4 candidates (a job_id + candidate list).
6. **Materialize ALL 4 candidates.** For each candidate (index 0–3):
   a. Call `create-design-from-candidate(job_id, candidate_id)`. Capture `design_id` and `edit_url`.
   b. **Banned-phrase post-check (mandatory):** call `get-design-content(design_id, content_types: ["richtexts"])`. Aggregate all returned text, lowercase it. For each phrase in `brand/caption-pool.json → banned_phrases`, check if phrase is present.
      - Clean → append to `canva_designs[]` as `{ index, design_id, edit_url, status: "ok" }`.
      - Banned phrase found → append as `{ index, design_id, edit_url, status: "banned_phrase", offending_phrase: "<phrase>" }`. Don't skip — surface the variant in the report for the operator.
   c. Call `move-item-to-folder(item_id: design_id, folder_id: <destination_folder_id>)`.
7. If **all 4 candidates have banned phrases**: FAIL with `"All 4 generated candidates contain banned phrases. Re-run with a tighter generation_prompt in templates.json that explicitly forbids the leaked phrase, or open one design and edit manually."`
8. If at least 1 variant is clean: proceed to Step 9.

### 9. Generate caption + hashtags

- Invoke the `caption-library` skill with:
  - `slot_id`
  - `pillar` = `slot.pillar`
  - `iso_week_number` = current ISO week number (integer)
  - `brief_override` if present
  - `concept` from `brief.md` if present
- Receive `caption_text` (1–2 lines + address, banned-word verified) and `hashtags_list` (~15 tags).

### 10. Write outputs to repo

Write three files into `slot_dir/drafts/`:

- `draft.json`:
  ```json
  {
    "slot_id": "<slot.id>",
    "iso_week": "<year>-W<week>",
    "generated_at_utc": "<iso8601>",
    "mode_used": "fresh-generate",
    "drive_subfolder_used": "<subfolder name actually queried>",
    "canva_designs": [
      { "index": 0, "design_id": "<id>", "edit_url": "<url>", "status": "ok", "is_primary": true },
      { "index": 1, "design_id": "<id>", "edit_url": "<url>", "status": "ok" },
      { "index": 2, "design_id": "<id>", "edit_url": "<url>", "status": "ok" },
      { "index": 3, "design_id": "<id>", "edit_url": "<url>", "status": "banned_phrase", "offending_phrase": "<phrase>" }
    ],
    "canva_design_id": "<primary design_id — canva_designs[0].design_id>",
    "canva_edit_url": "<primary edit_url — canva_designs[0].edit_url>",
    "source_asset": {
      "drive_file_id": "<fileId>",
      "drive_file_name": "<filename>",
      "canva_asset_id": "<asset_id>"
    },
    "brief_override_used": "<text or null>",
    "status": "draft"
  }
  ```
- `caption.md`: just the caption text (no frontmatter, ready to paste)
- `hashtags.md`: 15 hashtags, space-separated single line (IG paste-friendly)

### 11. Report to user

Surface back:

- Slot + week + which Drive subfolder was used
- **All 4 Canva edit URLs**, numbered, primary marked. Flag any `banned_phrase` or `error` variants.
- Caption preview (first line)
- First 5 hashtags + total count
- File path to the slot dir
- Hint: "Designer picks the strongest of the 4 in Canva. To approve a non-primary variant, run `approve <slot-id> --variant-index <0-3>`."

## Failure modes

| Failure | Surface to user |
|---------|-----------------|
| Drive subfolder not found | "Drive subfolder '<name>' not found. Verify exact name in Drive matches templates.json → drive.subfolders." |
| No assets in subfolder | "No assets in '<name>'. Drop a new file in that Drive subfolder, then re-run." |
| File not link-shared | "File not link-shared — fix sharing in Drive then re-run." |
| Canva URL fetch fails | Show exact URL that returned non-200; suggest checking Drive sharing settings. |
| Brand kit placeholder not yet updated | "templates.json → canva.brand_kit_id is still a placeholder. Create the Pares brand kit in Canva, find its ID via list-brand-kits, and update templates.json." |
| `generate-design` returns 0 candidates | "Canva returned no candidates — usually transient. Re-run; if it fails twice, simplify the generation_prompt in templates.json." |
| All 4 candidates have banned phrases | Surface all 4 offending phrases; ask operator to tighten the generation_prompt. |
| Existing draft, user says no | Stop cleanly. Report path to existing draft. |

## Operator notes

- Test with `01-mon-hunger` first — food shots are the most straightforward asset type.
- After the first successful run, update `templates.json → canva.brand_kit_id` and `canva.destination_folder_id` with resolved values so subsequent runs skip the lookup.
- After 2–3 weeks of drafts, the designer will identify a preferred layout. Document it in `brand/README.md` as the locked aesthetic and update `generation_prompts` in `templates.json` to reinforce it.
- **Wednesday note:** If `02-wed-cravings` produces better results with food shots than BTS shots, update `templates.json → slots[1].drive_subfolder` to `Food Shots` and drop the secondary subfolder logic.
