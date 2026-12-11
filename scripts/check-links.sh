#!/bin/sh
# check-links.sh: check every http(s) link in Markdown files.
# Usage: scripts/check-links.sh [FILE...]   (default: README.md SECURITY.md)
# Prints "<http code> <file> <url>" per link and a summary line. Exit 0 when
# every link answers 2xx after redirects, 1 when one does not, 2 on usage or
# read errors. Needs curl; CHECK_LINKS_TIMEOUT sets the per-link timeout (s, 20).
set -u
set -f
case "${1:-}" in
-h | --help)
	sed -n '2,6p' "$0" | sed 's/^# \{0,1\}//'
	exit 0
	;;
esac
[ $# -gt 0 ] || set -- README.md SECURITY.md
for f do
	[ -f "$f" ] || {
		echo "check-links: no such file: $f" >&2
		exit 2
	}
done
command -v curl >/dev/null 2>&1 || {
	echo "check-links: curl not found" >&2
	exit 2
}
timeout=${CHECK_LINKS_TIMEOUT:-20}
case $timeout in
*[!0-9.]* | *.*.* | .)
	echo "check-links: CHECK_LINKS_TIMEOUT is not a number of seconds: $timeout" >&2
	exit 2
	;;
esac
n=0
bad=0
for f do
	# grep exits 1 when a file has no link; 2 means it could not be read.
	found=$(grep -oE 'https?://[^][()<>"[:space:]`]+' -- "$f")
	case $? in
	0 | 1) ;;
	*)
		echo "check-links: cannot read: $f" >&2
		exit 2
		;;
	esac
	urls=$(printf '%s\n' "$found" | sed 's/[.,;:!]*$//' | sort -u)
	for u in $urls; do
		code=$(curl -sL -o /dev/null -w '%{http_code}' --max-time "$timeout" "$u") || true
		[ -n "$code" ] || code=000
		echo "$code $f $u"
		n=$((n + 1))
		case $code in
		2??) ;;
		*) bad=$((bad + 1)) ;;
		esac
	done
done
echo "check-links: $n links, $bad failed"
[ "$bad" -eq 0 ]
