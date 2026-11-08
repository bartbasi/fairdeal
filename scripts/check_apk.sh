#!/usr/bin/env bash
# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
#
# Checks a built debug APK. Run from any folder, in Git Bash:
#   scripts/check_apk.sh [path-to-apk]     (default: build/fairdeal-debug.apk)
#
# It prints everything the APK bundles, the Java packages and native libraries
# inside it, and the permissions in its manifest. It then checks that:
#   1. the APK requests no permissions at all;
#   2. only arm64-v8a native code is inside;
#   3. LICENSE, NOTICE and the font license (src/theme/fonts/OFL.txt) are
#      inside, every file under data/ is inside (a note while data/ is empty),
#      and tools, tests, docs, prototypes and scripts are not;
#   4. the manifest has portrait, resizeable, the configChanges a foldable
#      needs, appCategory game and allowBackup false;
#   5. the package, version code and version name match export_presets.cfg;
#   6. every bundled third party part is credited in NOTICE, and in README.md
#      once README.md exists.
# Release builds are not checked here yet (no release preset exists).
# Exit code 0 means every check passed. 1 means a permission, a missing or
# wrong file or manifest value, or a missing tool. 2 means a bundled part is
# not credited.
# The Outfit font ships as Godot's imported font resource (assets/.godot/
# imported/*.fontdata), not as a raw .ttf. That is expected.
#
# Needs aapt2 and dexdump from the Android SDK build-tools (C:\Android\Sdk, or
# set ANDROID_SDK), and unzip.

set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
apk="${1:-$root/build/fairdeal-debug.apk}"
sdk="${ANDROID_SDK:-C:/Android/Sdk}"
presets="$root/export_presets.cfg"
failed=0
uncredited=0
missing=""

if [ ! -f "$apk" ]; then
	echo "There is no APK at $apk. Build it first (scripts/build.sh builds the debug APK)."
	exit 1
fi
apk="$(cd "$(dirname "$apk")" && pwd)/$(basename "$apk")"
tools_dir="$(ls -d "$sdk"/build-tools/* 2> /dev/null | sort -V | tail -n 1)"
aapt2="$tools_dir/aapt2.exe"
dexdump="$tools_dir/dexdump.exe"
[ -f "$aapt2" ] || aapt2="$tools_dir/aapt2"
[ -f "$dexdump" ] || dexdump="$tools_dir/dexdump"
if [ -z "$tools_dir" ] || [ ! -f "$aapt2" ] || [ ! -f "$dexdump" ]; then
	echo "aapt2 and dexdump were not found in $sdk/build-tools. Install Android SDK Build-Tools, or set ANDROID_SDK."
	exit 1
fi
if ! command -v unzip > /dev/null 2>&1; then
	echo "unzip was not found. Run this in Git Bash."
	exit 1
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

echo "APK: $apk"
echo
echo "== Everything the APK bundles (unzip -l) =="
unzip -l "$apk"

entries="$(unzip -Z1 "$apk")"

echo
echo "== Native libraries =="
libs="$(printf '%s\n' "$entries" | grep '^lib/' || true)"
printf '%s\n' "$libs"
if printf '%s\n' "$libs" | grep -v '^lib/arm64-v8a/' | grep -q .; then
	echo "FAIL: native code for another architecture is inside. Only arm64-v8a is allowed."
	failed=1
fi

echo
echo "== Files that must not be inside =="
leaked="$(printf '%s\n' "$entries" | grep -E '^assets/(tools|tests|docs|prototypes|scripts)/' || true)"
if [ -n "$leaked" ]; then
	printf '%s\n' "$leaked"
	echo "FAIL: left-out folders are inside the APK."
	failed=1
else
	echo "None of tools/, tests/, docs/, prototypes/, scripts/ is inside."
fi
for f in assets/LICENSE assets/NOTICE assets/src/theme/fonts/OFL.txt; do
	if printf '%s\n' "$entries" | grep -qxF "$f"; then
		echo "$f is inside."
	else
		echo "FAIL: $f is missing from the APK."
		failed=1
	fi
done

echo
echo "== Files under data/ =="
data_files="$(cd "$root" 2> /dev/null && find data -type f ! -name '*.uid' 2> /dev/null | sort || true)"
if [ -z "$data_files" ]; then
	echo "Note: data/ has no files yet, so there is nothing to check. This check runs once it has."
else
	data_count=0
	data_missing=0
	while IFS= read -r f; do
		[ -n "$f" ] || continue
		data_count=$((data_count + 1))
		if ! printf '%s\n' "$entries" | grep -qxF "assets/$f"; then
			echo "FAIL: assets/$f is missing from the APK."
			data_missing=1
			failed=1
		fi
	done <<< "$data_files"
	echo "$data_count file(s) under data/ checked."
	[ "$data_missing" -eq 0 ] && echo "Every file under data/ is inside."
fi

echo
echo "== Permissions in the manifest =="
perm_out="$("$aapt2" dump permissions "$apk" 2> /dev/null | tr -d '\r')"
perm_rc=$?
perm_lines="$(printf '%s\n' "$perm_out" | grep -v '^package:' | grep -v '^$' || true)"
manifest="$("$aapt2" dump xmltree --file AndroidManifest.xml "$apk" 2> /dev/null | tr -d '\r')"
manifest_perms="$(printf '%s\n' "$manifest" | grep -E 'E: (uses-permission|permission)' || true)"
if [ "$perm_rc" -ne 0 ] || [ -z "$manifest" ]; then
	echo "FAIL: aapt2 could not read the manifest."
	failed=1
elif [ -n "$perm_lines" ] || [ -n "$manifest_perms" ]; then
	printf '%s\n' "$perm_lines"
	printf '%s\n' "$manifest_perms"
	echo "FAIL: the APK requests permissions. Fair Deal Solitaire must request none."
	failed=1
else
	echo "None. The APK requests no permissions."
fi

echo
echo "== Manifest values =="
if [ -n "$manifest" ]; then
	printf '%s\n' "$manifest" | grep -E 'android:(appCategory|isGame|allowBackup|debuggable|targetSdkVersion|screenOrientation|resizeableActivity|configChanges)\(' | sed 's/^ *//; s|http://schemas.android.com/apk/res/android:||'
	# Prints the value of the first manifest attribute with this name.
	manifest_value() {
		printf '%s\n' "$manifest" | grep -m1 -E "android:$1\(" | sed 's/.*)=//; s/ (Raw:.*//'
	}
	expect_value() { # attribute, expected value, meaning
		local got
		got="$(manifest_value "$1")"
		if [ "$got" = "$2" ]; then
			echo "OK: $1 is $got ($3)."
		else
			echo "FAIL: $1 is '$got', expected $2 ($3)."
			failed=1
		fi
	}
	expect_value screenOrientation 1 "portrait"
	expect_value resizeableActivity true "resizable"
	expect_value appCategory 0 "game"
	expect_value allowBackup false "no backup of saves"
	changes="$(manifest_value configChanges)"
	if [ -n "$changes" ] && [ $(( changes & 0x1d80 )) -eq $(( 0x1d80 )) ]; then
		echo "OK: configChanges is $changes, it includes 0x1d80 (orientation, screenLayout, screenSize, smallestScreenSize, density)."
	else
		echo "FAIL: configChanges is '$changes', it must include 0x1d80."
		failed=1
	fi
	if printf '%s\n' "$manifest" | grep -q 'android:debuggable('; then
		echo "Note: this debug APK is debuggable, as expected. A release APK must not be."
	fi
fi

echo
echo "== Package and version =="
want_package="$(sed -n 's/^package\/unique_name="\(.*\)"$/\1/p' "$presets" | head -n 1 | tr -d '\r')"
want_code="$(sed -n 's/^version\/code=//p' "$presets" | head -n 1 | tr -d '\r')"
want_name="$(sed -n 's/^version\/name="\(.*\)"$/\1/p' "$presets" | head -n 1 | tr -d '\r')"
badge="$("$aapt2" dump badging "$apk" 2> /dev/null | tr -d '\r' | grep -m1 '^package:' || true)"
got_package="$(printf '%s\n' "$badge" | sed -n "s/^package: name='\([^']*\)'.*/\1/p")"
got_code="$(printf '%s\n' "$badge" | sed -n "s/.*versionCode='\([^']*\)'.*/\1/p")"
got_name="$(printf '%s\n' "$badge" | sed -n "s/.*versionName='\([^']*\)'.*/\1/p")"
if [ -n "$want_package" ] && [ "$got_package" = "$want_package" ] && [ -n "$want_code" ] && [ "$got_code" = "$want_code" ] && [ -n "$want_name" ] && [ "$got_name" = "$want_name" ]; then
	echo "OK: package $got_package, version code $got_code, version name $got_name (all match export_presets.cfg)."
else
	echo "FAIL: package '$got_package' code '$got_code' name '$got_name'. Expected '$want_package', code '$want_code', name '$want_name' (from export_presets.cfg)."
	failed=1
fi

echo
echo "== Java packages defined in classes*.dex (class count, package) =="
mkdir -p "$work/dex"
if ! unzip -oq "$apk" 'classes*.dex' -d "$work/dex" || ! ls "$work"/dex/classes*.dex > /dev/null 2>&1; then
	echo "FAIL: no classes*.dex could be extracted from the APK, so its Java packages cannot be checked."
	exit 1
fi
descriptors="$("$dexdump" -f "$work"/dex/classes*.dex | tr -d '\r' | grep 'Class descriptor' | sed "s/.*'L\(.*\);'.*/\1/")"
if [ -z "$descriptors" ]; then
	echo "FAIL: dexdump read no classes from the APK, so its Java packages cannot be checked."
	exit 1
fi
# Group by the first two path segments, or one for names like "kotlin/...".
roots="$(printf '%s\n' "$descriptors" | awk -F/ '
	{
		if ($1 == "org" || $1 == "com" || $1 == "net" || $1 == "io" || $1 == "android") { print $1 "/" $2 } else { print $1 }
	}' | sort | uniq -c | sort -rn)"
printf '%s\n' "$roots"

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

echo
echo "== Bundled third party parts, compared with NOTICE and README.md =="
readme="$root/README.md"
if [ ! -f "$readme" ]; then
	echo "Note: README.md does not exist yet, so only NOTICE is checked. README.md is checked once it exists."
fi
parts="$(printf '%s\n' "$roots" | awk '{ print $2 }'; printf '%s\n' "$libs" | sed 's|.*/||' | grep .)"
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
echo
echo "The About screen must list the same parts as NOTICE. Check it by eye on the phone once About exists."

echo
if [ "$failed" -ne 0 ]; then
	echo "RESULT: FAILED. Read the FAIL lines above."
	exit 1
fi
if [ "$uncredited" -ne 0 ]; then
	echo "RESULT: a bundled part is not credited (see the table). Ask the DM to update NOTICE, README and About."
	exit 2
fi
echo "RESULT: OK. No permissions, arm64-v8a only, manifest as expected, every bundled part is credited."
