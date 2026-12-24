#!/bin/bash
# REAL OR FAKE - makes one picture sheet out of the photos from ItemPhotos.luau (needs ffmpeg).
#   bash item_sheets.sh OUT.jpg COLUMNS LIST.txt
# LIST.txt has one line per item:  path of the photo|Name|Level|zoom      (Level: Common, Rare, Epic, Legendary, Mythic. zoom: nothing = 1, 1.25 = closer, good for flat things like cars)
# Every photo is cut to 4:3, gets its name and a tag in the level color, then all are put into rows.
set -e
out="$1"; cols="$2"; list="$3"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
font='C\:/Windows/Fonts/ARLRDBD.TTF'
n=0
while IFS='|' read -r pic name level zoom; do
	[ -z "$pic" ] && continue
	case "$level" in
		Common) col=969CAC;; Rare) col=3A84FF;; Epic) col=925AF2;; Legendary) col=F4A62A;; Mythic) col=FF70B6;; *) col=2E3056;;
	esac
	n=$((n + 1))
	printf '%s' "$name" > "$tmp/name.txt"; printf '%s' "$level" > "$tmp/level.txt"
	t="$(cygpath -m "$tmp" 2>/dev/null || echo "$tmp")"; t="${t/:/\\:}"
	ffmpeg -nostdin -loglevel error -y -i "$pic" -vf "crop=ih/${zoom:-1}*4/3:ih/${zoom:-1}:(iw-ow)/2:(ih-oh)*0.75,scale=640:480:flags=lanczos,drawtext=fontfile='$font':textfile='$t/name.txt':expansion=none:x=16:y=14:fontsize=34:fontcolor=white:borderw=4:bordercolor=0x2E3056,drawtext=fontfile='$font':textfile='$t/level.txt':expansion=none:x=26:y=62:fontsize=19:fontcolor=white:box=1:boxcolor=0x$col:boxborderw=7" -frames:v 1 "$tmp/$(printf %02d $n).png" < /dev/null
done < "$list"
rows=$(((n + cols - 1) / cols))
ffmpeg -nostdin -loglevel error -y -framerate 1 -i "$tmp/%02d.png" -vf "tile=${cols}x${rows}:padding=8:margin=8:color=0x2E3056" -frames:v 1 -q:v 3 "$out"
echo "$out: $n items in $rows rows"
