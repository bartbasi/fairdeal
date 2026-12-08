#!/usr/bin/env bash
# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
#
# Shared by check_apk.sh and check_release.sh. Source it, do not run it.
# It holds the one list of bundled third party parts and how NOTICE and
# README.md must name them (playbook section 3).

# Maps a package root or library file to a label and the word NOTICE must use.
credit_for() {
	case "$1" in
		org/godotengine|com/godot|libgodot_android.so) echo "Godot Engine|Godot Engine" ;;
		androidx|android/support) echo "AndroidX (Android Open Source Project)|AndroidX" ;;
		kotlin) echo "Kotlin standard library (JetBrains)|Kotlin" ;;
		kotlinx) echo "kotlinx.coroutines (JetBrains)|kotlinx.coroutines" ;;
		org/jetbrains|org/intellij) echo "JetBrains Java Annotations|JetBrains" ;;
		org/jspecify) echo "JSpecify annotations|JSpecify" ;;
		com/google) echo "Google Guava ListenableFuture|Guava" ;;
		libc++_shared.so) echo "LLVM libc++|libc++" ;;
		*) echo "UNKNOWN|" ;;
	esac
}

# credit_table ROOT PARTS DESCRIPTORS
#   ROOT         the repo root (NOTICE and README.md are read from it)
#   PARTS        one package root or library file name per line
#   DESCRIPTORS  one class path per line, to name the classes of an uncredited part
# Prints the table. Sets uncredited=1 when a part is missing from NOTICE or
# README.md (README.md only once it exists).
credit_table() {
	local root="$1" parts="$2" descriptors="$3" readme part entry label word in_notice in_readme missing=""
	readme="$root/README.md"
	if [ ! -f "$readme" ]; then
		echo "Note: README.md does not exist yet, so only NOTICE is checked. README.md is checked once it exists."
	fi
	printf '%-28s %-44s %-8s %s\n' "package or file" "part" "NOTICE" "README.md"
	while IFS= read -r part; do
		[ -n "$part" ] || continue
		entry="$(credit_for "$part")"
		label="${entry%%|*}"
		word="${entry##*|}"
		in_notice="no"
		in_readme="no"
		if [ -n "$word" ]; then
			grep -qi -- "$word" "$root/NOTICE" 2> /dev/null && in_notice="yes"
			grep -qi -- "$word" "$readme" 2> /dev/null && in_readme="yes"
			[ -f "$readme" ] || in_readme="n/a"
		fi
		printf '%-28s %-44s %-8s %s\n' "$part" "$label" "$in_notice" "$in_readme"
		if [ "$in_notice" != "yes" ] || { [ "$in_readme" != "yes" ] && [ "$in_readme" != "n/a" ]; }; then
			uncredited=1
			missing="$missing$part"$'\n'
		fi
	done <<< "$parts"
	if [ -n "$missing" ]; then
		echo
		echo "Not credited. The classes inside these packages:"
		while IFS= read -r part; do
			[ -n "$part" ] || continue
			printf '%s\n' "$descriptors" | grep "^$part/" | sed 's/^/  /'
		done <<< "$missing"
	fi
}
