#!/bin/bash
# REAL OR FAKE - checks and tests the game code (Studio/Game) with the test bench that runs in Studio (GameLab.luau).
#   lab.sh check                 looks for mistakes: compiles every file and runs lint.pl
#   lab.sh check Server/Deal     the same, shows only what concerns this file
#   lab.sh run Deal_Test [60]    runs Studio/Game/Tests/Deal_Test.luau, stops it after 60 seconds
#   lab.sh run Desk_Test 60 Stock,Models    the same with the stand-ins Tests/Stand/Stock.luau and Models.luau instead of the real files
#   COPY=trial lab.sh run Deal_Test 60      takes all files of the game from the copy Studio/Export/trial. So a repair can be tested while others still use the real files
#   lab.sh install               only puts the code into the place that is open in Studio
#   lab.sh clean                 takes the empty scripts of the tests out of the place. Always before saving or playing
# Needs: the file server (serve.ps1) and the bench in Studio. The job files stay in Studio/Export/lab, git does not see them.
cd "$(dirname "$0")/.." || exit 1
LAB=Export/lab
mkdir -p "$LAB"
what=$1
shift
id="$(date +%s%N)_$$"
job="$what"
[ "$what" = run ] && job="run $1 ${2:-60} ${3:-}"
from=.
[ -n "$COPY" ] && { from="Export/$COPY"; job="$job @$from/"; }
{ echo "$job"; (cd "$from" && find Game -name '*.luau' | sort); } > "$LAB/$id.job.txt"
if [ -z "$COPY" ]; then
  find Game -name '*.luau' -not -path "Game/Tests/*" | sort > "$LAB/files.now"
  cmp -s "$LAB/files.now" Game/files.txt || cp "$LAB/files.now" Game/files.txt # the list for GameCode.luau
fi
echo "$id" >> "$LAB/queue.txt"
for i in $(seq 1 900); do
  if [ -s "$LAB/$id.out.txt" ]; then
    if [ "$what" = check ] && [ -n "$1" ]; then
      grep -F "$1" "$LAB/$id.out.txt" || echo "compile: $1 is fine"
    else
      cat "$LAB/$id.out.txt"
    fi
    echo
    [ -s Export/NEWS.txt ] && cat Export/NEWS.txt # what has changed while several people build at the same time
    [ "$what" = check ] && (cd "$from" && perl Tools/lint.pl "$@")
    exit 0
  fi
  sleep 0.4
done
echo "no answer from the test bench after 6 minutes (Studio may be busy or playing). What it does: $(cat "$LAB/now.txt" 2>/dev/null). Only the checker without Studio:"
[ "$what" = check ] && perl Tools/lint.pl "$@"
exit 1
