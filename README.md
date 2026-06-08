# Pares — Social Media Automation

3-post-per-week Instagram pipeline for Pares restaurant. Monday Hunger · Cravings Wednesday · Gimik Friday.

---

## Quick start

Open this folder in Claude Code. Read `CLAUDE.md` first — it's the strategy + voice doc.

### Daily commands

```
daily-check              # Find next slot, produce draft automatically
produce 01-mon-hunger    # Produce a specific slot manually
approve 01-mon-hunger    # Approve draft → commit → ready to post
weekly status            # See Mon/Wed/Fri state for the current week
```

### Setup checklist (one-time, before first run)

- [ ] Create Pares brand kit in Canva → update `templates.json → canva.brand_kit_id`
- [ ] Create `Pares` folder in Canva → update `templates.json → canva.destination_folder_id`
- [ ] Create `Pares Social` parent folder in Google Drive → update `templates.json → drive.parent_folder_id`
- [ ] Create 3 Drive subfolders: `Food Shots`, `BTS & Kitchen`, `Crowd & Events` — share each as "Anyone with link → Viewer"
- [ ] Fill in real address + hours in `CLAUDE.md → Approved CTAs` and `brand/caption-pool.json → voice.address_template`
- [ ] Fill in IG handle in `CLAUDE.md` (replace `@[PARES_IG_HANDLE]`)
- [ ] Fill in `#[LOCAL_AREA_TAG]` in `brand/caption-pool.json → hashtag_pool.brand_anchors`
- [ ] Replace `[CITY]` placeholder tags in `brand/caption-pool.json → hashtag_pool.local`
- [ ] Create GitHub repo, push this repo: `git remote add origin <repo_url> && git push -u origin main`

---

## The 3-day framework

| Post | Day | Time (PHT) | Goal |
|------|-----|-----------|------|
| Monday Hunger | Monday | 11:00 AM | Appetite trigger — catch people planning the week's first big meal |
| Cravings Wednesday | Wednesday | 10:30 AM | Midweek lunch push — hit before they decide where to eat |
| Gimik Friday | Friday | 5:00 PM | Weekend FOMO — capture groups choosing tonight's spot |

---

## Weekly workflow

| Day | Who | Action |
|-----|-----|--------|
| Sat/Sun | Asset team | Drop food/BTS/crowd shots into correct Drive subfolder |
| Mon AM | Operator | `daily-check` → produces Mon draft (for Wed slot) |
| Mon/Tue | Designer | Polish Canva draft, pick strongest of 4 variants |
| Tue | Approver | Sign off on design + caption |
| Tue | Operator | `approve 02-wed-cravings` → commits to git |
| Wed 10:30 AM | Operator | Post from Meta Business Suite; mark `.posted` |
| Wed AM | Operator | `daily-check` → produces draft for Fri slot |
| Thu | Designer | Polish + approve Fri draft |
| Fri 5:00 PM | Operator | Post Fri slot; mark `.posted` |
| Sat AM | Operator | `daily-check` → produces draft for Mon slot |

---

## Folder structure

```
Pares-claude/
├── CLAUDE.md                 ← Strategy + voice (read first)
├── templates.json            ← Slot config (Drive IDs, Canva IDs, prompts)
├── brand/
│   ├── README.md             ← Visual identity guide
│   └── caption-pool.json     ← Pillar tones, banned phrases, hashtag pools
├── .claude/
│   ├── settings.local.json   ← MCP permissions
│   └── skills/               ← 5 Claude Code skills
├── content/
│   ├── _template/            ← Week template (copy each new week)
│   └── 2026-W{NN}/           ← Live week folders
│       └── {slot}/
│           ├── drafts/       ← Transient (gitignored)
│           └── approved/     ← Tracked in git (audit trail)
└── scripts/
    └── weekly-status.sh      ← Bash dashboard helper
```

---

## Roles

- **Asset team** — drop raw photos/videos into the correct Drive subfolder (D-2 ahead of post day)
- **Designer** — polish Canva drafts, pick strongest variant from the 4 produced
- **Approver** — sign off on design + caption before post
- **Operator (Vhinz)** — runs `daily-check` each morning, approves, posts at drop time

---

## Reference

- Full strategy: `CLAUDE.md`
- Visual guide: `brand/README.md`
- Caption tone + hashtags: `brand/caption-pool.json`
- Slot config + generation prompts: `templates.json`
- Alliance Clark pipeline (reference architecture): `../alliance-cobrinha-clark-social/`
