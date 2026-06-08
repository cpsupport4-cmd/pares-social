#!/usr/bin/env bash
#
# weekly-status.sh — print the state of a Pares week as a formatted table.
#
# Usage:
#   scripts/weekly-status.sh                  # current ISO week (Manila)
#   scripts/weekly-status.sh 2026-W24         # specific week
#   scripts/weekly-status.sh 2026-W24 --quiet # status table only, no nudges
#
# 3-day cadence: Mon 11:00AM / Wed 10:30AM / Fri 5:00PM PHT

set -uo pipefail

# --- Resolve which week to inspect -----------------------------------------

WEEK="${1:-}"
QUIET=""
if [[ "${1:-}" == "--quiet" ]]; then QUIET="1"; WEEK=""; fi
if [[ "${2:-}" == "--quiet" ]]; then QUIET="1"; fi

if [[ -z "$WEEK" ]]; then
  WEEK=$(TZ='Asia/Manila' date +%G-W%V)
fi

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
WEEK_DIR="$REPO_ROOT/content/$WEEK"
TODAY_PHT=$(TZ='Asia/Manila' date '+%Y-%m-%d')
TODAY_DAY=$(TZ='Asia/Manila' date '+%A')
TODAY_DAY_NUM=$(TZ='Asia/Manila' date '+%u')

# --- Banner ----------------------------------------------------------------

echo "Weekly status — $WEEK"
echo "Today: $TODAY_DAY $TODAY_PHT PHT (day $TODAY_DAY_NUM of 7)"
echo ""

# --- Early exit if week folder doesn't exist -------------------------------

if [[ ! -d "$WEEK_DIR" ]]; then
  echo "No content folder for $WEEK yet."
  if [[ -z "$QUIET" ]]; then
    echo "Run 'daily-check' or 'produce 01-mon-hunger' to bootstrap."
  fi
  exit 0
fi

# --- Slot table (3 slots: Mon/Wed/Fri) -------------------------------------

SLOTS=(
  "01-mon-hunger:MON:1:11:00"
  "02-wed-cravings:WED:3:10:30"
  "03-fri-gimik:FRI:5:17:00"
)

draft_count=0
approved_count=0
posted_count=0
missing_count=0

printf "| %-22s | %-3s | %-9s | %-10s |\n" "Slot" "Day" "State" "Drop (PHT)"
printf "|------------------------|-----|-----------|------------|\n"

for entry in "${SLOTS[@]}"; do
  IFS=':' read -r slot_id day day_num drop_h drop_m <<<"$entry"
  slot_dir="$WEEK_DIR/$slot_id"
  state="missing"

  if [[ -f "$slot_dir/drafts/draft.json" ]]; then
    state="draft"
    draft_count=$((draft_count + 1))
  fi
  if [[ -d "$slot_dir/approved" ]]; then
    approved_non_gitkeep=$(ls "$slot_dir/approved/" 2>/dev/null | grep -v '^\.gitkeep$' || true)
    if [[ -n "$approved_non_gitkeep" ]]; then
      state="approved"
      approved_count=$((approved_count + 1))
    fi
  fi
  if [[ -f "$slot_dir/approved/.posted" ]]; then
    state="posted"
    posted_count=$((posted_count + 1))
  fi

  if [[ "$state" == "missing" ]]; then
    missing_count=$((missing_count + 1))
  fi

  marker=""
  if [[ "$day_num" == "$TODAY_DAY_NUM" ]]; then marker=" *TODAY*"; fi

  printf "| %-22s | %-3s | %-9s | %-10s |%s\n" "$slot_id" "$day" "$state" "${drop_h}:${drop_m}" "$marker"
done

echo ""
echo "Drafted: $draft_count/3 · Approved: $approved_count/3 · Posted: $posted_count/3 · Missing: $missing_count/3"

# --- Nudges (skip if --quiet) ----------------------------------------------

if [[ -z "$QUIET" ]]; then
  echo ""

  # Find today's slot (only on Mon/Wed/Fri)
  TODAY_SLOT=""
  TODAY_DROP=""
  for entry in "${SLOTS[@]}"; do
    IFS=':' read -r s_id _ s_day_num s_h s_m <<<"$entry"
    if [[ "$s_day_num" == "$TODAY_DAY_NUM" ]]; then
      TODAY_SLOT="$s_id"
      TODAY_DROP="${s_h}:${s_m}"
      break
    fi
  done

  if [[ -n "$TODAY_SLOT" ]]; then
    today_dir="$WEEK_DIR/$TODAY_SLOT"
    today_has_draft=0
    today_has_approved=0
    today_is_posted=0
    [[ -f "$today_dir/drafts/draft.json" ]] && today_has_draft=1
    if [[ -d "$today_dir/approved" ]]; then
      approved_non_gitkeep=$(ls "$today_dir/approved/" 2>/dev/null | grep -v '^\.gitkeep$' || true)
      [[ -n "$approved_non_gitkeep" ]] && today_has_approved=1
    fi
    [[ -f "$today_dir/approved/.posted" ]] && today_is_posted=1

    if [[ "$today_is_posted" == "1" ]]; then
      echo "TODAY'S NUDGE: $TODAY_SLOT has been posted. Well done."
    elif [[ "$today_has_approved" == "1" ]]; then
      echo "TODAY'S NUDGE: $TODAY_SLOT is approved. Drop at $TODAY_DROP PHT — post when ready, then mark .posted."
    elif [[ "$today_has_draft" == "1" ]]; then
      echo "TODAY'S NUDGE: $TODAY_SLOT has a draft awaiting approval. Run 'approve $TODAY_SLOT' once reviewed."
    else
      echo "TODAY'S NUDGE: $TODAY_SLOT has no draft. Drop is at $TODAY_DROP PHT. Run 'produce $TODAY_SLOT'."
    fi
  else
    # Not a post day — find next upcoming slot
    next_slot=""
    next_day=""
    next_drop=""
    for entry in "${SLOTS[@]}"; do
      IFS=':' read -r s_id s_day s_day_num s_h s_m <<<"$entry"
      if [[ "$s_day_num" -gt "$TODAY_DAY_NUM" ]]; then
        next_slot="$s_id"
        next_day="$s_day"
        next_drop="${s_h}:${s_m}"
        break
      fi
    done
    if [[ -z "$next_slot" ]]; then
      # Past Friday — next post is Monday next week
      next_slot="01-mon-hunger"
      next_day="MON"
      next_drop="11:00"
    fi
    echo "TODAY: Not a post day. Next post is $next_day $next_slot (drop: $next_drop PHT)."
    # Check if next slot's draft exists in this week
    next_dir="$WEEK_DIR/$next_slot"
    if [[ ! -f "$next_dir/drafts/draft.json" ]]; then
      echo "UPCOMING NUDGE: No draft for $next_slot yet. Run 'produce $next_slot' to prepare ahead."
    fi
  fi
fi
