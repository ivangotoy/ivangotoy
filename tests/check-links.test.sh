#!/bin/sh
# Offline tests for scripts/check-links.sh: curl is replaced by a stub that
# answers 404 for example.com/dead/ URLs, no code (curl failure) for
# example.com/down/ URLs and 200 for all others.
# Usage: sh tests/check-links.test.sh   (CHECK_LINKS_SH overrides the script)
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
CHECK=${CHECK_LINKS_SH:-$root/scripts/check-links.sh}
SH=$(command -v sh)
w=$(mktemp -d "${TMPDIR:-/tmp}/check-links-test.XXXXXX")
trap 'chmod -R u+rwX "$w"; rm -rf "$w"' EXIT
mkdir "$w/bin" "$w/docs" "$w/nocurl"
cat >"$w/bin/curl" <<'EOF'
#!/bin/sh
prev=
for a do
	[ "$prev" != --max-time ] || printf '%s\n' "$a" >"${CURL_LOG%/*}/curl.args"
	prev=$a
	u=$a
done
printf '%s\n' "$u" >>"$CURL_LOG"
case $u in
*example.com/dead/*) printf 404 ;;
*example.com/down/*) exit 7 ;;
*) printf 200 ;;
esac
EOF
chmod +x "$w/bin/curl"
export CURL_LOG="$w/curl.log"
PATH="$w/bin:$PATH"
export PATH
fails=0
t=0
ok() {
	t=$((t + 1))
	echo "ok $t - $1"
}
nok() {
	t=$((t + 1))
	fails=$((fails + 1))
	echo "not ok $t - $1"
	[ -z "${2:-}" ] || printf '%s\n' "$2" | sed 's/^/#   /'
}
run() {
	: >"$CURL_LOG"
	out=$(cd "$w/docs" && "$SH" "$CHECK" "$@" 2>&1)
	rc=$?
}

printf '%s\n' '[a](https://example.com/a) and https://example.com/b.' '[a again](https://example.com/a)' >"$w/docs/good.md"
run good.md
if [ "$rc" = 0 ] && printf '%s\n' "$out" | grep -qx '200 good.md https://example.com/b' &&
	[ "$(wc -l <"$CURL_LOG")" -eq 2 ]; then ok "all links answer: rc 0, trailing dot stripped, duplicates checked once"; else nok "good links" "rc=$rc $out"; fi

printf '%s\n' 'see [old](https://example.com/dead/commit) and https://example.com/live' >"$w/docs/bad.md"
run good.md bad.md
if [ "$rc" = 1 ] && printf '%s\n' "$out" | grep -qx '404 bad.md https://example.com/dead/commit' &&
	printf '%s\n' "$out" | grep -qx 'check-links: 4 links, 1 failed'; then ok "a dead link: rc 1, named with its file"; else nok "dead link" "rc=$rc $out"; fi

# Without set -f the URL is a glob that matches this file, so curl would get
# the file's path instead of the URL.
printf '%s\n' 'https://example.com/q?a=1*' >"$w/docs/glob.md"
mkdir -p "$w/docs/https:/example.com"
: >"$w/docs/https:/example.com/qXa=1x"
run glob.md
if [ "$rc" = 0 ] && grep -qx 'https://example.com/q?a=1\*' "$CURL_LOG"; then ok "URL with ? and * passed to curl unchanged"; else nok "glob URL" "rc=$rc $(cat "$CURL_LOG")"; fi

run missing.md
if [ "$rc" = 2 ] && printf '%s\n' "$out" | grep -q 'no such file: missing.md'; then ok "missing file: rc 2"; else nok "missing file" "rc=$rc $out"; fi

cp "$root/README.md" "$root/SECURITY.md" "$w/docs/"
run
if [ "$rc" = 0 ] && printf '%s\n' "$out" | grep -q '^200 README\.md https://' &&
	printf '%s\n' "$out" | grep -q '^200 SECURITY\.md https://' &&
	! printf '%s\n' "$out" | grep -q '^000 '; then ok "default files README.md and SECURITY.md are read"; else nok "default files" "rc=$rc $out"; fi

run --help
if [ "$rc" = 0 ] && printf '%s\n' "$out" | grep -q '^Usage: scripts/check-links.sh' &&
	printf '%s\n' "$out" | grep -q 'read errors'; then ok "--help"; else nok "--help" "rc=$rc $out"; fi

printf '%s\n' 'https://example.com/dead/one' >"$w/docs/-n.md"
run -n.md
if [ "$rc" = 1 ] && printf '%s\n' "$out" | grep -qx '404 -n.md https://example.com/dead/one'; then ok "file name starting with -: its links are checked"; else nok "dash file name" "rc=$rc $out"; fi

if [ "$(id -u)" = 0 ]; then
	ok "# SKIP unreadable file (root reads every file)"
else
	printf '%s\n' 'https://example.com/dead/two' >"$w/docs/locked.md"
	chmod 000 "$w/docs/locked.md"
	run locked.md
	if [ "$rc" = 2 ] && printf '%s\n' "$out" | grep -q 'cannot read: locked.md'; then ok "unreadable file: rc 2"; else nok "unreadable file" "rc=$rc $out"; fi
fi

printf '%s\n' 'https://example.com/down/x' >"$w/docs/down.md"
run down.md
if [ "$rc" = 1 ] && printf '%s\n' "$out" | grep -qx '000 down.md https://example.com/down/x'; then ok "no answer: code 000, rc 1"; else nok "no answer" "rc=$rc $out"; fi

: >"$CURL_LOG"
out=$(cd "$w/docs" && PATH="$w/nocurl" "$SH" "$CHECK" good.md 2>&1)
rc=$?
if [ "$rc" = 2 ] && printf '%s\n' "$out" | grep -q 'curl not found'; then ok "curl missing: rc 2"; else nok "curl missing" "rc=$rc $out"; fi

printf '%s\n' 'https://example.com/a' >"$w/docs/one.md"
for v in abc 1.2.3 -5; do
	: >"$CURL_LOG"
	out=$(cd "$w/docs" && CHECK_LINKS_TIMEOUT=$v "$SH" "$CHECK" one.md 2>&1)
	rc=$?
	if [ "$rc" = 2 ] && [ ! -s "$CURL_LOG" ] && printf '%s\n' "$out" | grep -q 'CHECK_LINKS_TIMEOUT'; then ok "timeout $v: rc 2, no link checked"; else nok "timeout $v" "rc=$rc $out"; fi
done
: >"$CURL_LOG"
out=$(cd "$w/docs" && CHECK_LINKS_TIMEOUT=2.5 "$SH" "$CHECK" one.md 2>&1)
rc=$?
if [ "$rc" = 0 ] && grep -qx -- '2.5' "$w/curl.args"; then ok "timeout 2.5 passed to curl"; else nok "timeout 2.5" "rc=$rc $out"; fi

echo "1..$t"
[ "$fails" = 0 ]
