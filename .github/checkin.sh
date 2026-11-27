#!/usr/bin/env bash
# STUDiiO OS dead-man check (J1193, Peter 27 Nov: "go with github option, lightweight and cheap").
# The iMac Pro's job loop writes the time of its last completed pass to the repository variable IMAC_LOOP_PASS
# (Unix seconds, about every 10 minutes). This runs on GitHub's own servers, so it still works when the iMac Pro,
# the MacBook M5, the LaCie drive or the whole site is down. Over the limit: one issue (GitHub emails the account
# owner it is assigned to). Back under it: a comment and the issue is closed (a second email). Nothing is sent while nothing changes.
set -euo pipefail
LAST="${LAST:-}"; LIMIT="${LIMIT:-45}"; NOW="${NOW:-$(date +%s)}"; REPO="${REPO:?}"
LABEL=outage; OWNER="${REPO%%/*}"
when() { TZ=Europe/London date -d "@$1" '+%H:%M %Z on %a %d %b' 2>/dev/null || date -r "$1" '+%H:%M on %a %d %b'; }
open=$(gh issue list -R "$REPO" --label "$LABEL" --state open --json number --jq '.[0].number // empty')
if [[ "$LAST" =~ ^[0-9]+$ ]]; then
  age=$(( (NOW - LAST) / 60 )); seen="$(when "$LAST")"
else
  age=""; seen="never (no check-in recorded)"
fi
echo "last check-in: $seen; age: ${age:-unknown} min; limit: $LIMIT min; open alert: ${open:-none}"
if [[ -z "$age" || "$age" -gt "$LIMIT" ]]; then
  if [[ -z "$open" ]]; then
    gh issue create -R "$REPO" --label "$LABEL" --assignee "$OWNER" \
      --title "STUDiiO iMac Pro has stopped checking in (last: $seen)" \
      --body "The iMac Pro's job loop has not completed a pass for ${age:-an unknown number of} minutes (limit $LIMIT). Jobs, Telegram replies and alerts sent from the iMac Pro may be stopped.

This check runs on GitHub, independently of the iMac Pro, the MacBook M5, the LaCie drive and the office network. A second email follows when the iMac Pro checks in again."
    echo "alert opened"
  fi
elif [[ -n "$open" ]]; then
  gh issue close "$open" -R "$REPO" --comment "Recovered: the iMac Pro's job loop checked in again at $seen."
  echo "alert $open closed"
fi
