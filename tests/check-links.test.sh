#!/bin/sh
# Offline tests for scripts/check-links.sh: curl is replaced by a stub that
# answers 404 for URLs containing "dead" and 200 for all others.
# Usage: sh tests/check-links.test.sh   (CHECK_LINKS_SH overrides the script)
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
CHECK=${CHECK_LINKS_SH:-$root/scripts/check-links.sh}
w=$(mktemp -d "${TMPDIR:-/tmp}/check-links-test.XXXXXX")
trap 'rm -rf "$w"' EXIT
mkdir "$w/bin" "$w/docs"
cat >"$w/bin/curl" <<'EOF'
#!/bin/sh
for a do u=$a; done
printf '%s\n' "$u" >>"$CURL_LOG"
case $u in
*dead*) printf 404 ;;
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
	out=$(cd "$w/docs" && sh "$CHECK" "$@" 2>&1)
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

printf '%s\n' 'https://example.com/q?a=1*' >"$w/docs/glob.md"
: >"$w/docs/q1x"
run glob.md
if [ "$rc" = 0 ] && grep -qx 'https://example.com/q?a=1\*' "$CURL_LOG"; then ok "URL with ? and * passed to curl unchanged"; else nok "glob URL" "rc=$rc $(cat "$CURL_LOG")"; fi

run missing.md
if [ "$rc" = 2 ] && printf '%s\n' "$out" | grep -q 'no such file: missing.md'; then ok "missing file: rc 2"; else nok "missing file" "rc=$rc $out"; fi

cp "$root/README.md" "$root/SECURITY.md" "$w/docs/"
want=$(cat "$root/README.md" "$root/SECURITY.md" | grep -c 'https://')
run
if [ "$rc" = 0 ] && [ "$(wc -l <"$CURL_LOG")" -ge 2 ] && [ "$want" -ge 2 ] &&
	! printf '%s\n' "$out" | grep -q '^000 '; then ok "default files README.md and SECURITY.md are read"; else nok "default files" "rc=$rc $out"; fi

run --help
if [ "$rc" = 0 ] && printf '%s\n' "$out" | grep -q '^Usage: scripts/check-links.sh'; then ok "--help"; else nok "--help" "rc=$rc $out"; fi

echo "1..$t"
[ "$fails" = 0 ]
