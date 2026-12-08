#!/usr/bin/env bash
# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
#
# Checks the written Google Play material in docs/store/ and the Pages site:
#   - the listing's character counts against Google's limits
#   - plain ASCII, no double hyphens in prose, no placeholder text
#   - the policy has the wording it must have, and the listing has the policy address
#   - docs/store/site/ matches tools/store/make_site.gd, its policy text matches
#     privacy-policy.md, it loads nothing from anywhere, and links only to fixed addresses
#   - text and link colors keep 4.5:1 contrast in the light and the dark scheme
# Run from anywhere:  bash tools/store/check_store.sh
# The site comparison runs Godot once (headless). Set GODOT to its full path if it is not on PATH.
# Exit 0 when everything passes, 1 otherwise.
set -u
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1

LISTING=docs/store/listing.md
POLICY=docs/store/privacy-policy.md
SAFETY=docs/store/data-safety.md
SITE=docs/store/site
POLICY_URL=https://bartbasi.github.io/fairdeal/privacy-policy/
PLAY_URL="https://play.google.com/store/apps/details?id=io.github.bartbasi.fairdeal"
failed=0

fail() { echo "FAIL: $*"; failed=$((failed + 1)); }
ok() { echo "ok:   $*"; }

# ---- the listing's character counts ------------------------------------------------------

# First non blank line under the heading that starts with $1.
line_after() {
	awk -v h="$1" '
		index($0, h) == 1 { inh = 1; next }
		inh && NF { print; exit }
	' "$LISTING"
}

# The text of the first fenced block under the heading that starts with $1.
block_after() {
	awk -v h="$1" '
		index($0, h) == 1 { inh = 1; next }
		inh && /^```/ { if (!infence) { infence = 1; next } else { exit } }
		inh && infence { print }
	' "$LISTING"
}

# Text of the full description: from its heading to the "level lines" heading, without the
# opening "About N characters" note and without the blank lines around it.
full_description() {
	awk '
		index($0, "## Full description") == 1 { inh = 1; next }
		inh && index($0, "### ") == 1 { exit }
		inh && !seen && /^About / { seen = 1; next }
		inh && (seen || started) { print }
	' "$LISTING" | sed -e '/./,$!d'
}

count_of() { printf '%s' "$1" | wc -m | tr -d ' '; }

if [ ! -f "$LISTING" ]; then
	fail "$LISTING is missing"
else
	name="$(line_after "## App name")"
	[ -n "$name" ] && [ "$(count_of "$name")" -le 30 ] && ok "App name: $(count_of "$name") of 30" || fail "App name is missing or over 30 characters"
	short="$(line_after "## Short description")"
	n="$(count_of "$short")"
	if [ -z "$short" ] || [ "$n" -gt 80 ]; then
		fail "Short description is missing or over 80 characters ($n)"
	elif ! grep -q -x "$n characters\." "$LISTING"; then
		fail "Short description has $n characters, but the listing does not say '$n characters.'"
	else
		ok "Short description: $n of 80"
	fi
	full="$(full_description)"
	n="$(count_of "$full")"
	if [ -z "$full" ] || [ "$n" -gt 4000 ]; then
		fail "Full description is missing or over 4000 characters ($n)"
	else
		ok "Full description: $n of 4000"
	fi
	notes="$(block_after "## Release notes")"
	n="$(count_of "$notes")"
	stated="$(sed -n 's/^Characters: \([0-9]*\) of 500\.$/\1/p' "$LISTING")"
	if [ -z "$notes" ] || [ "$n" -gt 500 ]; then
		fail "Release notes are missing or over 500 characters ($n)"
	elif [ "$stated" != "$n" ]; then
		fail "Release notes have $n characters, but the listing says '${stated:-nothing}'"
	else
		ok "Release notes: $n of 500"
	fi
	if grep -q -F "$POLICY_URL" "$LISTING"; then ok "$LISTING has the privacy policy address"; else fail "$LISTING lacks $POLICY_URL"; fi

	if printf '%s' "$short" | grep -q -i 'no ads'; then
		fail "Short description says 'No ads', which Play rejected on the other Play, Inc. apps"
	else
		ok "Short description does not say 'No ads'"
	fi
	if grep -q -F -x "$short" "$LISTING" && [ "$short" = "Klondike, Spider, FreeCell and TriPeaks. Every default deal can be won." ]; then
		ok "Short description has the agreed wording"
	else
		fail "Short description is not 'Klondike, Spider, FreeCell and TriPeaks. Every default deal can be won.'"
	fi
fi

# ---- the graphics to upload ----------------------------------------------------------------

GRAPHICS=docs/store/graphics
ICON=icons/icon_store_512.png

# Reads a PNG's header with od: prints "width height bit_depth color_type size_in_bytes".
# Color type 2 is RGB (24 bit, no alpha channel); 6 is RGBA (32 bit).
png_info() {
	local f="$1" sig w h
	sig="$(od -An -tx1 -N8 "$f" | tr -d ' \n')"
	if [ "$sig" != "89504e470d0a1a0a" ]; then echo "notpng"; return; fi
	set -- $(od -An -tu1 -j16 -N10 "$f")
	w=$(( $1 * 16777216 + $2 * 65536 + $3 * 256 + $4 ))
	h=$(( $5 * 16777216 + $6 * 65536 + $7 * 256 + $8 ))
	echo "$w $h $9 ${10} $(wc -c < "$f" | tr -d ' ')"
}

# $1 file, $2 width, $3 height, $4 the color type it must have (2 or 6), $5 the most bytes.
check_png() {
	local f="$1" info w h depth ctype bytes
	if [ ! -f "$f" ]; then fail "$f is missing"; return; fi
	info="$(png_info "$f")"
	if [ "$info" = "notpng" ]; then fail "$f is not a PNG"; return; fi
	set -- $info "$2" "$3" "$4" "$5"
	w=$1; h=$2; depth=$3; ctype=$4; bytes=$5
	if [ "$w" -ne "$6" ] || [ "$h" -ne "$7" ]; then fail "$f is ${w}x${h}, not $6x$7"; return; fi
	if [ "$depth" -ne 8 ] || [ "$ctype" -ne "$8" ]; then
		if [ "$8" -eq 2 ]; then fail "$f must be 24 bit RGB with no alpha channel (bit depth $depth, color type $ctype)"; else fail "$f must be 32 bit RGBA (bit depth $depth, color type $ctype)"; fi
		return
	fi
	if [ "$bytes" -gt "$9" ]; then fail "$f is $bytes bytes, over the limit of $9"; return; fi
	ok "$f is ${w}x${h}, $([ "$8" -eq 2 ] && echo '24 bit, no alpha' || echo '32 bit'), $bytes bytes"
}

check_graphics() {
	local f n=0 base
	# Play: the icon is a 32 bit PNG, 512 x 512, up to 1 MB. The feature graphic is a 24 bit PNG
	# (no alpha) of exactly 1024 x 500, up to 15 MB. A phone screenshot is a 24 bit PNG (no
	# alpha), up to 8 MB, with sides of 320 to 3840 pixels and a long side at most twice the short one.
	check_png "$ICON" 512 512 6 1048576
	check_png "$GRAPHICS/feature_graphic.png" 1024 500 2 15728640
	for f in "$GRAPHICS"/*; do
		[ -e "$f" ] || continue
		base="$(basename "$f")"
		case "$base" in
			feature_graphic.png) ;;
			phone_[1-8]_*.png)
				n=$((n + 1))
				check_png "$f" 1080 2160 2 8388608
				;;
			*) fail "$f is not a graphic the listing uses (feature_graphic.png or phone_N_name.png)" ;;
		esac
	done
	if [ "$n" -ge 2 ] && [ "$n" -le 8 ]; then ok "$n phone screenshots (Play takes 2 to 8)"; else fail "$n phone screenshots; Play takes 2 to 8"; fi
	# 1080 x 2160 is exactly 2:1, the tallest shape Play takes.
	if [ -f "$GRAPHICS/phone_1_klondike.png" ] || [ "$n" -gt 0 ]; then
		for f in "$GRAPHICS"/phone_*.png; do
			[ -e "$f" ] || continue
			set -- $(png_info "$f")
			if [ "$1" != "notpng" ] && { [ "$2" -gt $((2 * $1)) ] || [ "$1" -gt $((2 * $2)) ]; }; then fail "$f has a long side more than twice the short side"; fi
		done
	fi
}
check_graphics

# ---- plain text rules and placeholders ---------------------------------------------------

check_text() {
	local file="$1"
	if [ ! -f "$file" ]; then fail "$file is missing"; return; fi
	if LC_ALL=C grep -n -P '[^\x00-\x7F]' "$file" >/dev/null; then
		fail "$file has characters outside plain ASCII:"
		LC_ALL=C grep -n -P '[^\x00-\x7F]' "$file" | head -5
	else
		ok "$file is plain ASCII"
	fi
	if awk '/^```/ { f = !f; next } !f && !/^[|: -]+$/ && /--/ { print FILENAME ":" NR ": " $0; bad = 1 } END { exit bad }' "$file"; then
		ok "$file has no double hyphens in prose"
	else
		fail "$file has a double hyphen in prose (shown above)"
	fi
	if grep -n -E 'PLACEHOLDER|TODO|TBD|FIXME|XXX|\{App\}|Lorem' "$file"; then
		fail "$file has placeholder or draft text (shown above)"
	else
		ok "$file has no placeholder text"
	fi
}
check_text "$LISTING"
check_text "$POLICY"
check_text "$SAFETY"

# Em dashes and curly quotes are non ASCII, so the line above catches them. The policy needs
# its fixed words.
need() {
	local file="$1" phrase="$2"
	if grep -q -i -F "$phrase" "$file" 2>/dev/null; then ok "$file has '$phrase'"; else fail "$file lacks '$phrase'"; fi
}
for phrase in "no ads" "no in-app purchases" "no accounts" "no tracking" "fully offline" "free software under the GNU GPL version 3" "github.com/bartbasi/fairdeal"; do
	need "$LISTING" "$phrase"
done
for phrase in "Effective date: " "$POLICY_URL" "made by Play, Inc." "Copyright 2026 Play, Inc." "bartbasi@gmail.com" "buymeacoffee.com/playinc" "github.com/bartbasi/fairdeal" "Send feedback" "no Android permissions" "ages 13 and over" "never sends them anywhere"; do
	need "$POLICY" "$phrase"
done

# ---- the Pages site ----------------------------------------------------------------------

# Text of the main part of a page, one line, tags and entities gone, letters and digits only.
page_words() {
	sed -n '/^<main>$/,/^<\/main>$/p' "$1" | sed 's/<[^>]*>//g; s/&quot;/"/g; s/&lt;/</g; s/&gt;/>/g; s/&amp;/\&/g' |
		tr -cd 'A-Za-z0-9' | tr 'A-Z' 'a-z'
}
md_words() {
	sed 's/^#\{1,6\} //; s/^- //; s/\*\*//g' "$1" | tr -cd 'A-Za-z0-9' | tr 'A-Z' 'a-z'
}

# Contrast ratio of two #rrggbb colors.
ratio() {
	awk -v a="$1" -v b="$2" '
		function chan(h, i,   v) { v = strtonum("0x" substr(h, i, 2)) / 255; return (v <= 0.03928) ? v / 12.92 : ((v + 0.055) / 1.055) ^ 2.4 }
		function lum(h) { return 0.2126 * chan(h, 2) + 0.7152 * chan(h, 4) + 0.0722 * chan(h, 6) }
		BEGIN { la = lum(a); lb = lum(b); if (la < lb) { t = la; la = lb; lb = t }; printf "%.2f", (la + 0.05) / (lb + 0.05) }
	'
}

# The Nth (1 light, 2 dark) color on the rule that starts with $2, after "$3: ", from page $1.
rule_color() {
	grep -E "^$2 \{" "$1" | sed -n "${4}p" | grep -o -E "(^|[ {;])$3: #[0-9a-f]{6}" | head -1 | grep -o -E '#[0-9a-f]{6}'
}

check_contrast() {
	local f="$1" scheme idx bg fg link muted r
	for idx in 1 2; do
		if [ "$idx" = 1 ]; then scheme=light; else scheme=dark; fi
		bg="$(rule_color "$f" 'html, body' background "$idx")"
		fg="$(rule_color "$f" 'html, body' color "$idx")"
		link="$(rule_color "$f" 'a' color "$idx")"
		muted="$(rule_color "$f" 'nav, footer' color "$idx")"
		if [ -z "$bg" ] || [ -z "$fg" ] || [ -z "$link" ] || [ -z "$muted" ]; then
			fail "$f: could not read the $scheme colors"
			continue
		fi
		for pair in "text:$fg" "link:$link" "small text:$muted"; do
			r="$(ratio "${pair#*:}" "$bg")"
			if awk -v r="$r" 'BEGIN { exit !(r >= 4.5) }'; then
				ok "$f $scheme ${pair%%:*} contrast $r"
			else
				fail "$f $scheme ${pair%%:*} contrast $r is under 4.5"
			fi
		done
	done
}

# Every href is on an <a> tag and is in the allowed list given in $2 onward; every address
# written in the text is an allowed one or the policy address.
check_links() {
	local f="$1" href allowed a hit
	shift
	if [ "$(grep -o -i 'href=' "$f" | wc -l)" -ne "$(grep -o -i '<a href=' "$f" | wc -l)" ]; then
		fail "$f has an href that is not on an <a> link"
	fi
	for href in $(grep -o -E 'href="[^"]*"' "$f" | sed 's/^href="//; s/"$//'); do
		allowed=0
		for a in "$@"; do [ "$href" = "$a" ] && allowed=1; done
		if [ "$allowed" -eq 0 ]; then fail "$f links to '$href', which is not an allowed address"; fi
	done
	for hit in $(grep -o -E 'https?://[^"<> ]*' "$f" | sort -u); do
		allowed=0
		for a in "$@" "$POLICY_URL"; do [ "$hit" = "$a" ] && allowed=1; done
		if [ "$allowed" -eq 0 ]; then fail "$f has the address '$hit', which is not allowed"; fi
	done
	ok "$f links checked"
}

check_site() {
	local godot="${GODOT:-godot}" tmp out f
	for f in "$SITE/index.html" "$SITE/privacy-policy/index.html" "$SITE/.nojekyll"; do
		if [ ! -f "$f" ]; then fail "$f is missing. Run tools/store/make_site.gd."; return; fi
	done
	if [ -s "$SITE/.nojekyll" ]; then fail "$SITE/.nojekyll should be empty"; fi
	local extra
	extra="$(cd "$SITE" && find . -type f | sort | tr '\n' ' ')"
	if [ "$extra" != "./.nojekyll ./index.html ./privacy-policy/index.html " ]; then
		fail "$SITE holds more or less than its three files: $extra"
	else
		ok "$SITE holds exactly .nojekyll, index.html and privacy-policy/index.html"
	fi

	# Up to date: regenerate into a temp folder and compare.
	if ! command -v "$godot" >/dev/null 2>&1; then
		fail "Godot was not found as '$godot', so the site cannot be compared. Set GODOT to its full path."
	else
		tmp="$(mktemp -d)"
		out="$tmp"
		if command -v cygpath >/dev/null 2>&1; then out="$(cygpath -m "$tmp")"; fi
		if timeout 120 "$godot" --headless --path . --script res://tools/store/make_site.gd -- --out="$out/site" >/dev/null 2>&1; then
			if diff -r "$tmp/site" "$SITE" >/dev/null 2>&1; then
				ok "$SITE matches the generator output"
			else
				fail "$SITE is out of date. Run: godot --headless --path . --script res://tools/store/make_site.gd"
			fi
		else
			fail "make_site.gd did not run cleanly"
		fi
		rm -rf "$tmp"
	fi

	# The policy page says what privacy-policy.md says.
	if [ "$(page_words "$SITE/privacy-policy/index.html")" = "$(md_words "$POLICY")" ] && [ -n "$(md_words "$POLICY")" ]; then
		ok "the policy page text matches $POLICY"
	else
		fail "the policy page text differs from $POLICY"
	fi

	for f in "$SITE/index.html" "$SITE/privacy-policy/index.html"; do
		if grep -n -i -E 'src=|@import|url\(|<script|<link|<img|<iframe|<form|<object|<embed|<base|<svg|<video|<audio|http-equiv|<meta[^>]*refresh|javascript:|[[:space:]]on[a-z]+=' "$f"; then
			fail "$f loads or may load something, or runs script (shown above)"
		else
			ok "$f loads nothing and runs no script"
		fi
		if LC_ALL=C grep -n -P '[^\x00-\x7F]' "$f" >/dev/null; then fail "$f has characters outside plain ASCII"; fi
		if grep -n -E -e '--' "$f" >/dev/null; then fail "$f has a double hyphen"; fi
		if grep -n -E 'PLACEHOLDER|TODO|TBD|FIXME|\{App\}|Lorem' "$f"; then fail "$f has placeholder text"; fi
		if ! grep -q '^<html lang="en">$' "$f"; then fail "$f has no lang attribute"; fi
		if ! grep -q -E '^<title>.+</title>$' "$f"; then fail "$f has no title"; fi
		if ! grep -q 'name="viewport"' "$f"; then fail "$f has no viewport meta"; fi
		if [ "$(grep -c '^<h1>' "$f")" -ne 1 ]; then fail "$f needs exactly one h1"; fi
		check_contrast "$f"
	done
	check_links "$SITE/index.html" "privacy-policy/" "$PLAY_URL" https://github.com/bartbasi/fairdeal https://freeplayinc.org/
	check_links "$SITE/privacy-policy/index.html" "../" https://github.com/bartbasi/fairdeal https://buymeacoffee.com/playinc "mailto:bartbasi@gmail.com"
	need "$SITE/index.html" "Copyright 2026 Play, Inc."
	need "$SITE/index.html" "Made by Bart Basi"
	if [ "$(grep -c -F "<a href=\"$PLAY_URL\">" "$SITE/index.html")" -ge 1 ]; then
		ok "$SITE/index.html links to the game on Google Play"
	else
		fail "$SITE/index.html lacks the link to the game on Google Play, $PLAY_URL"
	fi
}
check_site

if [ "$failed" -gt 0 ]; then
	echo "STORE CHECK FAILED: $failed problem(s)"
	exit 1
fi
echo "Store check passed."
