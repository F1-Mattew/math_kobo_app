#!/bin/sh
# The start script of Math Lab on a fake Kobo: its first start takes over the
# notes and progress of the old Math Workbook, without touching it; later starts
# take only what is new there.
set -e
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
OLD="$TMP/mathbook/data" NEW="$TMP/mathlab"
mkdir -p "$OLD/ink/school-courses/mean" "$OLD/ink/road-to-regression/signs" "$NEW"
printf 'mathbook-progress 1\nstreak 4 20000\nresume road-to-regression/signs\nlesson school-courses/mean 3 9 10\nlesson road-to-regression/signs 2 5 8\nitem school-courses/mean/2 3 20010 4 1\n' > "$OLD/progress.txt"
printf 'lang fr\n' > "$OLD/settings.txt"
printf 'ink' > "$OLD/ink/school-courses/mean/2.ink"
printf 'ink' > "$OLD/ink/road-to-regression/signs/3.ink"
cp apps/math/packaging/mathlab.sh "$NEW/"
printf '#!/bin/sh\necho started "$@"\n' > "$NEW/mathlab-bin" && chmod +x "$NEW/mathlab-bin"
BEFORE=$(find "$TMP/mathbook" -type f -exec cksum {} + | sort)
sh "$NEW/mathlab.sh"
grep -q "^started --root $NEW" "$NEW/data/launch.log" || { cat "$NEW/data/launch.log"; echo "package: the app was not started"; exit 1; }
cmp "$OLD/progress.txt" "$NEW/data/import.txt" || { echo "package: progress not imported"; exit 1; }
grep -q "lang fr" "$NEW/data/settings.txt" && [ -e "$NEW/data/ink/school-courses/mean/2.ink" ] && [ -e "$NEW/data/ink/road-to-regression/signs/3.ink" ] || { echo "package: settings or ink not imported"; exit 1; }
[ "$BEFORE" = "$(find "$TMP/mathbook" -type f -exec cksum {} + | sort)" ] || { echo "package: the archive was changed"; exit 1; }
# the old app not used since: nothing is taken twice
rm "$NEW/data/import.txt"
sh "$NEW/mathlab.sh"
[ ! -e "$NEW/data/import.txt" ] || { echo "package: imported twice"; exit 1; }
# used again: the new pages come, those written on in Math Lab stay
printf 'mine' > "$NEW/data/ink/school-courses/mean/2.ink"
mkdir -p "$OLD/ink/review/my lesson" && printf 'later' > "$OLD/ink/review/my lesson/1.ink"
touch -d '+1 minute' "$OLD/progress.txt"
sh "$NEW/mathlab.sh"
[ -e "$NEW/data/import.txt" ] && [ "$(cat "$NEW/data/ink/review/my lesson/1.ink")" = later ] || { echo "package: later notes not imported"; exit 1; }
[ "$(cat "$NEW/data/ink/school-courses/mean/2.ink")" = mine ] || { echo "package: a page was overwritten"; exit 1; }
# and without an old app there is nothing to import
mv "$TMP/mathbook" "$TMP/gone" && rm -r "$NEW/data"
sh "$NEW/mathlab.sh"
[ ! -e "$NEW/data/import.txt" ] || { echo "package: imported from nowhere"; exit 1; }
echo "package OK: Math Workbook taken over, also when used later; archive untouched"
