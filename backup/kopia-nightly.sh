#!/bin/zsh
# Nightly Kopia snapshots to Backblaze B2. Run by launchd at 2:00
# (com.jbakse.kopia-nightly.plist); safe to run by hand. See backup/README.md.
#
# Uses the repository KopiaUI connected to (its config file and its bundled kopia
# binary), so the B2 key and repository password come from KopiaUI's setup/Keychain.
# Stops itself at 8:00; an interrupted upload resumes the next night.
set -uo pipefail

KOPIA="/Applications/KopiaUI.app/Contents/Resources/server/kopia"
CONFIG="$HOME/Library/Application Support/kopia/repository.config"
STOP_AT="${STOP_AT:-08:00}"

# Sources, in order. Ones on a missing volume are skipped.
# (~ and ~/Library/Messages get added here in BACKUP_PLAN Phase 2.)
SOURCES=(
  "/Volumes/New_Data/iCloud Photos Export"
)

notify() {
  osascript -e "display notification \"$1\" with title \"Kopia backup\"" 2>/dev/null
  echo "NOTIFY: $1"
}

echo "=== $(date '+%F %T') kopia nightly ==="

# stop at the next STOP_AT: a 2:00 run stops at 8:00 today; a daytime "Run now" runs to completion
deadline=$(date -j -f '%Y-%m-%d %H:%M' "$(date +%F) $STOP_AT" +%s)
(( deadline <= $(date +%s) )) && deadline=$(( deadline + 86400 ))
failed=()

for src in $SOURCES; do
  if [[ $src == /Volumes/* && ! -d ${src%/*} ]]; then
    echo "$(date '+%T') skip (volume not mounted): $src"
    continue
  fi
  left=$(( deadline - $(date +%s) ))
  if (( left <= 0 )); then
    echo "$(date '+%T') past $STOP_AT; stopping before: $src"
    break
  fi
  echo "$(date '+%T') snapshot: $src (time left $((left/60)) min)"
  # run in the background so it can be stopped at the deadline
  caffeinate -i "$KOPIA" --config-file "$CONFIG" snapshot create "$src" --no-progress &
  pid=$!
  while kill -0 $pid 2>/dev/null; do
    if (( $(date +%s) >= deadline )); then
      echo "$(date '+%T') reached $STOP_AT; stopping (resumes tomorrow)"
      kill -INT $pid; wait $pid
      stopped=1
      break 2
    fi
    sleep 30
  done
  wait $pid || failed+=("$src")
done

if (( ${#failed} )); then
  notify "Snapshot failed: ${failed[*]}. See ~/Library/Logs/kopia-nightly.log"
fi

# report to the status dashboard (bin/status): latest snapshot per source
summary=()
for src in $SOURCES; do
  last=$("$KOPIA" --config-file "$CONFIG" snapshot list "$src" 2>/dev/null | grep -E '^\s+[0-9]{4}-' | tail -1)
  size=$(awk '{for(i=1;i<NF;i++) if($(i+1) ~ /^[KMGT]?B$/) {print $i" "$(i+1); exit}}' <<< "$last")
  summary+=("${src:t} ${size:-none}")
done
if (( ${#failed} )); then level=fail; note="failed: ${(j:, :)${failed[@]:t}}. "
elif [[ ${stopped:-} == 1 ]]; then level=warn; note="stopped at $STOP_AT, resumes next run. "
else level=ok; note=""; fi
"$HOME/dotfiles/bin/status" record kopia $level "${note}${(j:; :)summary}" --log "$HOME/Library/Logs/kopia-nightly.log"

echo "=== $(date '+%F %T') done ==="
