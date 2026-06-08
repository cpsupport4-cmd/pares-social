---
name: caption-library
description: Generate text in one of two modes — (1) "caption" mode produces an Instagram post caption + ~15 hashtags for a Pares slot; (2) "overlay" mode produces short text for replacing a Canva design's overlay. Both modes use pillar tones and banned-phrase filter from brand/caption-pool.json.
---

# caption-library

Pure copywriting for Pares. No MCPs. Reads config, writes text. Two modes.

## Inputs

- `slot_id` (required) — one of `01-mon-hunger`, `02-wed-cravings`, `03-fri-gimik`
- `pillar` (required) — one of `monday_hunger`, `wednesday_cravings`, `friday_gimik`
- `iso_week_number` (required) — integer 1–53, used for hashtag rotation
- `mode` (optional, defaults to `"caption"`) — `"caption"` for IG post caption + hashtags; `"overlay"` for on-design text
- `brief_override` (optional) — override from the slot's `brief.md`
- `concept` (optional) — short description of what this specific post is about ("beef pares close-up with steam rising", "chef plating Friday special", "Saturday barkada group at full table")

## Required tools

- `Read` only. Pure local.

## Steps

### 1. Read inputs

- Read `CLAUDE.md` (voice rules and approved CTAs).
- Read `brand/caption-pool.json` (editable config — pillar tones, banned phrases, hashtag pools).
- Read the slot's row in `templates.json` (for `goal`, `drop_time_pht`, `approved_ctas`).

### 2. Branch on mode

- **`mode: "caption"`** → Step 2A
- **`mode: "overlay"`** → Step 2B

### 2A. Generate IG post caption (mode: caption)

Compose 1–2 lines that:

1. Match `pillar.tone_notes` from `caption-pool.json`
2. Reference the slot's `goal` from `templates.json` as the emotional anchor
3. **Pass banned-phrase filter** — case-insensitive substring check against all `banned_phrases`
4. **Max 2 lines** (split by sentence or `\n`)
5. **No hashtags** in the caption body — those are written separately
6. **No emojis** unless `brief.md` explicitly asks for them
7. If `brief_override` is supplied, lean into it — that's the operator telling you what this specific post is about
8. If `concept` is supplied, let the caption reference or extend the concept without repeating it verbatim
9. **Append address + hours as the last line** of the caption (from `voice.address_template` in `caption-pool.json`). The `[ADDRESS]` and `[HOURS]` placeholders should be left as-is if not filled in `CLAUDE.md` — the operator fills these before approving.

**Final caption format:**
```
<1-2 lines of main copy>

Come in [today / for lunch today / [CTA]].
[ADDRESS] · Open [HOURS]
```

### 2B. Generate overlay text (mode: overlay)

Short text for the Canva design itself — appears on the image, not in the caption.

Compose overlay text that:

1. **Matches the slot's visual tone** (food, BTS, crowd — see `templates.json → slots[N].generation_prompt` for context)
2. **Is shape-constrained if `master_text_shape` is provided:** same number of lines, max chars per line, matching case pattern
3. **Matches pillar tone** from `caption-pool.json`
4. **Passes banned-phrase filter** (same hard check)
5. **No emojis, no hashtags, no @handles, no CTAs** — overlay text is visual, not a sales pitch
6. **Short: 1–3 lines, 1–4 words per line**

Return as structured data:
```json
{
  "mode": "overlay",
  "overlay_text": "<new text with line breaks>",
  "overlay_lines": ["line1", "line2"],
  "concept_referenced": "<what was used>",
  "alternatives": ["<2-3 alternative phrasings>"]
}
```

### 3. Banned-phrase filter (HARD)

- Lowercase the candidate text.
- For each phrase in `banned_phrases` from `caption-pool.json`: check if `phrase.lower()` is in `candidate.lower()`.
- If ANY match: regenerate. Try up to 3 times.
- After 3 failures: FAIL explicitly with the offending phrase — ask user for guidance.

### 4. Generate hashtags (caption mode only)

Use `rotation_strategy` from `caption-pool.json`:
- 4 `brand_anchors` (always all four)
- 5 from `food_general` (rotated)
- 2 from `local` (rotated)
- 4 from `by_pillar[<pillar>]` (rotated)
- Total: 15

**Rotation formula** (different set each week, avoids IG repetition flags):
```
start_index = (iso_week_number * 7) mod pool_length
selected = pool[start_index : start_index + take]
# wrap to start if fewer items remain than needed
```

### 5. Format outputs

- `caption_text`: final caption string including address line at bottom
- `hashtags_list`: array of 15 hashtag strings

If invoked by `produce-post`, return structured data (don't write files — caller writes them).
If invoked standalone by user, write to:
- `content/<iso_week>/<slot_id>/drafts/caption.md`
- `content/<iso_week>/<slot_id>/drafts/hashtags.md`

## Output (when called directly)

```
Caption (slot 01-mon-hunger, week 2026-W24):

  Start the week right. Pares is ready.

  Come in for lunch today.
  [ADDRESS] · Open [HOURS]

Hashtags (15):
  #Pares #ParesPH #ParesLovers #[LOCAL_AREA_TAG]
  #PinoyFood #FilipinoCuisine #BeefPares #PinoyEats #Kainan
  #EatLocalPH #LocalEats
  #MondayMeal #LunchGoals #StartTheWeek #HotBowl

Files written:
  content/2026-W24/01-mon-hunger/drafts/caption.md
  content/2026-W24/01-mon-hunger/drafts/hashtags.md
```

## Failure modes

| Failure | Surface to user |
|---------|-----------------|
| 3 banned-word retries fail | Show the offending phrase; ask user if it should be removed from `banned_phrases` or if a different approach is needed |
| Pillar key not in `caption-pool.json` | "Pillar '<key>' not configured — add it to brand/caption-pool.json" |
| Hashtag pool empty | "Pool '<name>' is empty in caption-pool.json — populate before regenerating" |

## Operator notes

- Edit `brand/caption-pool.json` freely — the skill re-reads it every run.
- The `address_template` in `caption-pool.json` is the pattern; fill in actual address/hours in `CLAUDE.md` or `brief.md` per slot.
- If IG flags hashtag repetition, expand the `food_general` or `local` pools so the rotation formula has more variety.
- Friday posts should always include either a Friday Special callout or a sold-out reference in the caption — check `templates.json → slots[2].approved_ctas` for the approved phrasings.
