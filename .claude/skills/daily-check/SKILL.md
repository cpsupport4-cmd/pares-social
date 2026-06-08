---
name: daily-check
description: Morning entry point for Pares pipeline. Finds the next upcoming Mon/Wed/Fri slot from current Manila time and produces a draft for it via produce-post. Run when user says "daily check".
---

# daily-check

The "every morning" skill for Pares. Finds the next upcoming post slot (Mon/Wed/Fri) and kicks off draft production.

**Key difference from a 7-day pipeline:** Pares only posts Monday / Wednesday / Friday. On non-post days (Tue/Thu/Sat/Sun), this skill looks ahead to the next upcoming post day — it doesn't skip or fail.

## Inputs

None. Computes everything from current date/time (Manila / PHT, UTC+8).

## Required tools

- All tools that `produce-post` needs (delegates to it)
- `Bash` for date calculations

## Steps

### 1. Get current date in Manila

```bash
TZ='Asia/Manila' date '+%Y-%m-%d %u'
```

Returns: date + day-of-week number (1=Mon … 7=Sun)

### 2. Find next upcoming post slot

Pares posts on Mon (1), Wed (3), Fri (5) only. Map from today's day number to the next post slot:

| Today (`%u`) | Next post day | Days ahead | Target slot |
|-------------|---------------|------------|-------------|
| 1 (Mon) | Wed | +2 | `02-wed-cravings` |
| 2 (Tue) | Wed | +1 | `02-wed-cravings` |
| 3 (Wed) | Fri | +2 | `03-fri-gimik` |
| 4 (Thu) | Fri | +1 | `03-fri-gimik` |
| 5 (Fri) | Mon (next week) | +3 | `01-mon-hunger` |
| 6 (Sat) | Mon (next week) | +2 | `01-mon-hunger` |
| 7 (Sun) | Mon (tomorrow) | +1 | `01-mon-hunger` |

Compute target date:
```bash
TZ='Asia/Manila' date -d "+<days_ahead> days" +%Y-%m-%d
TZ='Asia/Manila' date -d "+<days_ahead> days" +%G-W%V
```

### 3. Check if draft already exists

- Look at `content/<iso_week>/<slot_id>/drafts/draft.json`.
- If it exists: REPORT "Draft for <slot.day> <slot.name> already exists. Edit URLs: <canva_edit_urls>. Re-run with `produce <slot-id> regenerate` if you want a fresh draft." Stop here.

### 4. Run produce-post

- If no draft exists: invoke `produce-post` with `slot_id` and `iso_week`.
- Wait for completion. Surface its output to the user.

### 5. Check today's slot state

After the upcoming slot is handled, check today's slot too.

- What slot is today (if any — Mon/Wed/Fri)?
- If today IS a post day:
  - If today's draft is in `drafts/` but not yet `approved/`: remind: "TODAY's slot (<slot.day> <slot.name>) is in drafts. Drop time is <drop_time_pht> PHT. Approve when ready: `approve <slot-id>`."
  - If today's approved post hasn't been marked `.posted`: remind: "TODAY's post is approved. Drop time is <drop_time_pht> PHT. Post and mark it done."
- If today is NOT a post day: no today-nudge needed.

## Output

```
Daily check — <today's PHT date> (<day name>)

NEXT POST: <slot.day> <slot.name> (<slot_id>, <target date>)
  Status:  <created | already exists>
  Canva:   <edit_url> [primary]
            <edit_url> [v2]
            <edit_url> [v3]
            <edit_url> [v4]
  Caption: <first line>...
  Path:    content/<iso_week>/<slot_id>/

TODAY: <today's slot status, or "Not a post day">

Next action: <approve today's draft | nothing until <date>>
```

## Failure modes

Inherits all `produce-post` failure modes. Adds:

| Failure | Surface to user |
|---------|-----------------|
| `date` command unavailable | Fall back to JS date math; surface as a warning. |
| Slot ID lookup fails | Inspect `templates.json` directly — there should be exactly 3 slots (Mon/Wed/Fri). |

## Operator notes

- Run **once per morning**, ~9–10 AM Manila. That gives you several hours to review, polish, and approve before the drop time.
- **D-2 workflow:** for a Monday 11AM post, the best time to run daily-check is Saturday morning. For Wed 10:30AM, run Monday morning. For Fri 5PM, run Wednesday morning.
- If you skip a day, the next daily-check still finds the correct upcoming slot — but if the upcoming slot's drop time is very close (less than 2 hours), surface a warning: "DROP WINDOW IS SOON — <drop_time_pht> PHT is in <X minutes>. Approve immediately after Canva review."
