# Pares — Social Media Automation

Project context for Claude Code. Read this before doing anything in this repo.

---

## Mission

Fill tables and build a loyal local following for **Pares** through appetite-first, cravings-driven content. Three posts a week — Monday, Wednesday, Friday — timed to hit people right when they're deciding where to eat.

Instagram: @[PARES_IG_HANDLE]

**Address:** Clark Center, Bertaphil III, Clark Freeport Zone, Pampanga

---

## Voice & tone

Appetite-first. Warm. Community-forward. Never corporate, never pushy.

- Short, punchy captions — **1–2 lines max**
- Sensory language: steam, smell, heat, texture
- Real moments beat polished shoots — full tables, happy faces, kitchen action
- **No voice overs on videos** — let the food footage speak; text overlay only

### Approved CTAs (from the 3-Day Framework)

- "Come in for lunch today!"
- "Come in today."
- "Bring the barkada."
- "Pack Grupo is ready — Pack Tatlo (3 persons), Pack Anim (6), Pack Siyam (9)."
- "Friday Special — [SPECIAL OF THE WEEK]"
- "Sold out at [TIME] — see you [DAY]."
- "Clark Center, Bertaphil III, Clark Freeport Zone, Pampanga · Open [HOURS]"

### Banned phrases (never use)

- "Best in town"
- "Limited time offer"
- "Order now"
- "DM to reserve"
- "Book now"
- "Book a table"
- "Don't miss out"
- "Click the link"
- "Must try"
- "Level up"
- "Sarap guaranteed"

### Replace banned with

- Describe the food — "Still hot. Still steaming."
- Describe the moment — "Tables are filling up. Friday is that kind of night."
- Simple invite — "Come in today. [ADDRESS]."
- FOMO through reality — "Sold out by 1 PM. Back tomorrow."

---

## Key product: Pack Grupo

The flagship group offering — core to the barkada and Friday content angle.

| Pack | Persons | Price | Savings |
|------|---------|-------|---------|
| Pack Tatlo | 3 | ₱799 | ₱53 off individual |
| Pack Anim | 6 | ₱2,399 | ₱157 off individual |
| Pack Siyam | 9 | ₱1,599 | ₱105 off individual |

**Set A (Beef & Shrimp):** Sliced Beef · Stuffed Shrimp · Pancit (Bihon / Canton / Canton-Bihon) · Plain Rice
**Other combos:** Set B (Beef & Lumpia) · Set C (Chicken & Beef)

Mix-and-match Pancit allowed for 6-pax and 9-pax orders.

Use Pack Grupo framing in Friday Gimik posts — "Bring the barkada / Pack Anim for 6 / Come tonight."

---

## Audience

- **Local regulars** — people who eat pares often, know what they love, want the reminder
- **Barkada groups** — friends deciding where to go, especially Friday evenings
- **Families** — lunch crowd, mid-week planners
- **Foodies & casual eaters** — people scrolling at meal times, hunger-triggered

---

## The 3-Day Content Framework

Three posts per week. Timed to appetite moments. Every post includes **address + hours** in the caption.

| Slot | Day | Drop Time (PHT) | Pillar | Goal |
|------|-----|-----------------|--------|------|
| `01-mon-hunger` | Monday | 11:00 AM | Appetite trigger | Catch people planning their first big meal of the week |
| `02-wed-cravings` | Wednesday | 10:30 AM | Midweek lunch push | Hit people right before they decide where to eat |
| `03-fri-gimik` | Friday | 5:00 PM | Weekend crowd / FOMO | Capture groups choosing where to go tonight |

### Monday Hunger (11:00 AM)

Start-of-week appetite trigger. Catches people planning their first big meal of the week.

**Must have:**
- Steaming bowl close-up or combo shot
- Caption anchored to "Start the week right"
- CTA: "Come in for lunch today!"
- Address + operating hours in caption

### Cravings Wednesday (10:30 AM)

Midweek lunch push. Hit people right before they decide where to eat.

**Must have:**
- Close-up food visual (steam, color, texture)
- BTS prep clip or photo (kitchen, chopping, plating)
- Direct CTA: "Come in today!"
- Address + operating hours in caption

### Gimik Friday (5:00 PM)

Weekend crowd push. Capture groups choosing where to go tonight.

**Must have:**
- Energy visual: crowd, staff, full tables
- Group angle: "Bring the barkada"
- FOMO element: Friday Special callout or sold-out reference
- Address + closing time in caption

---

## Asset library — Google Drive

Parent folder ID: `[PARES_DRIVE_PARENT_FOLDER_ID]`

Three pillar subfolders — slot to subfolder mapping:

| Slot | Drive subfolder | What goes here |
|------|----------------|----------------|
| `01-mon-hunger` | `Food Shots` | Close-ups of pares bowl, combo plates, steaming shots |
| `02-wed-cravings` | `BTS & Kitchen` | Prep clips, chopping, plating, cooking action |
| `03-fri-gimik` | `Crowd & Events` | Full tables, barkada groups, staff energy shots |

**Wednesday (`02-wed-cravings`) uses BOTH `Food Shots` (primary) and `BTS & Kitchen` (secondary).** Skill checks `BTS & Kitchen` first; falls back to `Food Shots` if nothing new found.

Sharing must be **"Anyone with the link → Viewer"** so Canva can fetch assets via URL.

---

## Brand kit

Canva brand kit ID: `[PARES_CANVA_BRAND_KIT_ID]`
Canva destination folder ID: `[PARES_CANVA_FOLDER_ID]`

Visual spec lives in `brand/README.md`. Generation prompts per slot live in `templates.json`.

---

## Roles

- **[ASSET_TEAM]** — drop raw food/BTS/crowd shots into the correct Drive subfolder (D-3 ahead of post day)
- **[DESIGNER]** — polish Canva drafts, pick strongest of the 4 variants
- **[APPROVER]** — sign off on visual + caption before post
- **Vhinz (operator)** — runs `daily-check` each morning, approves, posts

Pipeline: **Assets → Design → Approval → Post**

---

## Daily workflow (D-2 to D-0)

| Timing | Action |
|--------|--------|
| D-2, morning | Raw assets dropped in Drive subfolder by asset team |
| D-2, 9–10 AM | Run `daily-check` — produces Canva draft + caption + hashtags |
| D-1 | Designer polishes Canva draft; operator sends to approval channel |
| D-0, before drop time | Approver signs off → run `approve <slot-id>` → post at drop time |

**Drop times:** Mon 11:00 PHT · Wed 10:30 PHT · Fri 17:00 PHT

---

## Skills (built for Pares)

Lives in `.claude/skills/`. Catalog:

- `daily-check` — finds the next upcoming Mon/Wed/Fri slot, delegates to produce-post
- `produce-post` — Drive → Canva → 4 draft variants + caption + hashtags for one slot
- `caption-library` — pillar-aware captions, banned-word filter, Pares hashtag pool
- `post-approve` — moves draft → approved, single git commit/push point
- `weekly-status` — read-only Mon/Wed/Fri dashboard for the week

Each skill reads this file for context. Strategy stays here; skills just reference it.

---

## When in doubt

- Hot food beats cold food
- Real crowds beat empty tables
- Sensory language beats generic praise
- "Come in today" beats "Follow for updates"
- The food sells itself — content's job is to make people walk in the door
