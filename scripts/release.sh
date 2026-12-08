#!/usr/bin/env bash
# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
#
# Builds the signed release files, then checks them:
#   build/fairdeal.aab   the Android App Bundle to upload to Google Play
#   build/fairdeal.apk   a signed APK to share directly
# Works from a fresh clone or worktree in one command, in Git Bash:
#   scripts/release.sh
#
# It refuses to build when the working tree has uncommitted changes, so a release
# is always one commit. --allow-dirty skips that check for a trial build. Such a
# build is never published.
#
# The upload key lives outside the repo, in %APPDATA%\Godot\keystores\:
#   fairdeal-release.keystore            (alias fairdeal)
#   fairdeal-release-password.txt        (one line: password: <text>)
# The password is read from that file here and handed to Godot only through its
# GODOT_ANDROID_KEYSTORE_RELEASE_* environment variables, for this run. It is
# never printed and never written into the project. Everything Godot and Gradle
# print goes through a filter that hides the password and the account's folders.
# The upload key's SHA-256 is checked before anything is built.
#
# The AAB needs Godot's Gradle build template. It is unpacked into android/build/
# (ignored by git) from the 4.7.2 export templates. Gradle may download its own
# build libraries to the PC the first time. The app gets no network code from it.
#
# Godot 4.7.2 must be on PATH as "godot", or set GODOT to the full path of its exe.

set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
godot="${GODOT:-godot}"
want_version="4.7.2.stable"
class_cache="$root/.godot/global_script_class_cache.cfg"
apk="$root/build/fairdeal.apk"
aab="$root/build/fairdeal.aab"
alias_name="fairdeal"
# The upload certificate's SHA-256, as Play Console shows it. The same value is in
# scripts/check_release.sh.
want_sha256="68:CB:00:C3:2A:62:56:A7:9D:22:B9:92:AA:E7:33:6E:94:08:14:87:4B:C6:CD:EA:F0:F1:29:49:B1:6B:69:9B"
attempts=3
started="$(date +%s)"
allow_dirty=0

fail() {
	echo "RELEASE FAILED: $1"
	exit 1
}

for arg in "$@"; do
	case "$arg" in
		--allow-dirty) allow_dirty=1 ;;
		*) fail "unknown option '$arg'. The only option is --allow-dirty." ;;
	esac
done

for tool in timeout unzip keytool; do
	command -v "$tool" > /dev/null 2>&1 || fail "'$tool' was not found. Run this script in Git Bash with the JDK on PATH."
done
command -v "$godot" > /dev/null 2>&1 || fail "Godot was not found as '$godot'. Install Godot $want_version or set GODOT to the full path of its exe."

version="$("$godot" --version | tr -d '\r' | tail -n 1)"
case "$version" in
	"$want_version"*) echo "Godot $version" ;;
	*) fail "This project needs Godot $want_version, but '$godot' is version '$version'." ;;
esac

# Build only from a commit. Exit code 2 means there is no .git (a copy made with
# git archive), which cannot be checked and is clean by construction.
code=0
bash "$root/scripts/check_clean.sh" || code=$?
case "$code" in
	0) ;;
	2) echo "Continuing: a copy without .git is taken to be a clean copy of a commit." ;;
	*)
		if [ "$allow_dirty" -eq 1 ]; then
			echo "WARNING: building from a dirty tree (--allow-dirty). Do not publish this build."
		else
			fail "the working tree is not clean. Commit first, build from a clean clone, or add --allow-dirty for a trial build."
		fi
		;;
esac

# The key ---------------------------------------------------------------------

appdata="${APPDATA:-}"
[ -n "$appdata" ] || fail "APPDATA is not set. Run this script in Git Bash on Windows."
keys="$appdata/Godot/keystores"
keystore="$keys/fairdeal-release.keystore"
password_file="$keys/fairdeal-release-password.txt"
[ -f "$keystore" ] || fail "no release keystore. It must be in %APPDATA%\\Godot\\keystores\\ (see docs/release.md)."
[ -f "$password_file" ] || fail "no password file. It must be in %APPDATA%\\Godot\\keystores\\ (see docs/release.md)."
GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(sed -n 's/^password: //p' "$password_file" | tr -d '\r' | head -n 1)"
[ -n "$GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD" ] || fail "the password file has no 'password: ' line."
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$keystore"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="$alias_name"

# The key must be the upload key Play knows. keytool reads the password from the
# environment variable named after -storepass:env, so it is never an argument.
key_sha="$(keytool -list -v -keystore "$keystore" -alias "$alias_name" -storepass:env GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD 2> /dev/null | sed -n 's/^[[:space:]]*SHA256: //p' | tr -d '\r' | head -n 1 || true)"
[ "$key_sha" = "$want_sha256" ] || fail "the keystore's certificate SHA-256 is not the upload key's (got '${key_sha:-nothing}')."
echo "Upload key: alias $alias_name, SHA-256 matches."

# The output filter -----------------------------------------------------------
# Godot and Gradle print paths with the account's name in them. Every line passes
# through this filter, which swaps the password, the keystore path, %APPDATA% and
# the user folder for placeholders, in the forms they print (back slashes, forward
# slashes, doubled back slashes, and the short 8.3 name). awk reads them from the
# environment, not from its arguments. The first value of each pair is replaced
# by the second.
profile="${USERPROFILE:-}"
short_profile="$(cygpath -d "$profile" 2> /dev/null || true)"
variants() { # path, placeholder: prints the three forms of the path, tab, placeholder
	local p="$1" ph="$2" w m d
	[ -n "$p" ] || return 0
	w="$(cygpath -w "$p" 2> /dev/null || echo "$p")"
	m="$(cygpath -m "$p" 2> /dev/null || echo "$p")"
	d="$(printf '%s' "$w" | awk '{ gsub(/\\/, "\\\\"); print }')"
	printf '%s\t%s\n' "$w" "$ph" "$m" "$ph" "$d" "$ph"
}
mask_rules="$(
	variants "$keystore" "[keystore]"
	variants "$password_file" "[password file]"
	variants "$appdata" "%APPDATA%"
	variants "$profile" "%USERPROFILE%"
	variants "$short_profile" "%USERPROFILE%"
)"
export MASK_RULES="$mask_rules"
mask() {
	awk 'BEGIN {
		pw = ENVIRON["GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD"]
		n = split(ENVIRON["MASK_RULES"], rules, "\n")
	}
	{
		line = $0
		if (pw != "") line = swap(line, pw, "[password]")
		for (r = 1; r <= n; r++) {
			if (rules[r] == "") continue
			split(rules[r], pair, "\t")
			if (pair[1] != "") line = swap(line, pair[1], pair[2])
		}
		print line
	}
	function swap(s, from, to,    out, i) {
		out = ""
		while ((i = index(s, from)) > 0) {
			out = out substr(s, 1, i - 1) to
			s = substr(s, i + length(from))
		}
		return out s
	}'
}

# The Gradle build template ---------------------------------------------------

source_zip="$appdata/Godot/export_templates/$want_version/android_source.zip"
if [ ! -f "$root/android/build/build.gradle" ] || [ "$(cat "$root/android/.build_version" 2> /dev/null || true)" != "$want_version" ]; then
	[ -f "$source_zip" ] || fail "the Android build template is missing: %APPDATA%\\Godot\\export_templates\\$want_version\\android_source.zip"
	echo "Unpacking the Android build template into android/build/..."
	rm -rf "$root/android/build"
	mkdir -p "$root/android/build"
	unzip -q "$source_zip" -d "$root/android/build"
	printf '%s' "$want_version" > "$root/android/.build_version"
fi
# Keep Godot's importer out of the template.
: > "$root/android/.gdignore"
: > "$root/android/build/.gdignore"
# Godot waits for Gradle to close its output, and a Gradle background daemon keeps
# it open, so Gradle runs without one. This edits the unpacked template, which git
# ignores. GRADLE_OPTS says the same for the Gradle launcher itself.
grep -q '^org.gradle.daemon=false' "$root/android/build/gradle.properties" || printf '\norg.gradle.daemon=false\n' >> "$root/android/build/gradle.properties"
export GRADLE_OPTS="${GRADLE_OPTS:-} -Dorg.gradle.daemon=false"
git -C "$root" check-ignore -q android/build/build.gradle 2> /dev/null || [ ! -e "$root/.git" ] || fail "android/ is not ignored by git. .gitignore must list /android/."

# Import ----------------------------------------------------------------------

# build/ holds the release files and the export temp folder. An empty .gdignore
# keeps Godot from scanning or importing anything in it.
mkdir -p "$root/build"
: > "$root/build/.gdignore"

echo "Importing the project..."
imported=0
for n in $(seq 1 "$attempts"); do
	rm -f "$class_cache"
	code=0
	timeout 300 "$godot" --headless --path "$root" --import 2>&1 | mask || code=$?
	if [ "$code" -eq 0 ] && [ -s "$class_cache" ]; then
		imported=1
		break
	fi
	echo "Import attempt $n of $attempts did not finish (exit code $code)."
done
[ "$imported" -eq 1 ] || fail "the import did not finish after $attempts attempts. Read the Godot output above."

# Export ----------------------------------------------------------------------

# A private temp folder, as in build.sh, so another Godot project's export in the
# same second cannot overwrite these files.
export_tmp="$(mktemp -d "$root/build/tmp.XXXXXX")"
trap 'rm -rf "$export_tmp"' EXIT
export_tmp_native="$(cygpath -w "$export_tmp" 2> /dev/null || echo "$export_tmp")"

# One export. Godot can exit 0 when an export fails, so the file is checked too:
# it must be new, over 1 MB and a valid zip. Retries up to $attempts times.
export_one() { # label, preset, output file
	local label="$1" preset="$2" out="$3" n code
	echo "Exporting the $label..."
	for n in $(seq 1 "$attempts"); do
		rm -f "$out" "$out.idsig"
		code=0
		TEMP="$export_tmp_native" TMP="$export_tmp_native" TMPDIR="$export_tmp" \
			timeout 1800 "$godot" --headless --path "$root" --export-release "$preset" "$out" 2>&1 | mask || code=$?
		if [ "$code" -eq 0 ] && [ -f "$out" ] \
			&& [ "$(stat -c %Y "$out")" -ge "$started" ] \
			&& [ "$(wc -c < "$out")" -gt 1048576 ] \
			&& unzip -tq "$out" > /dev/null 2>&1; then
			rm -f "$out.idsig"
			return 0
		fi
		echo "Export attempt $n of $attempts failed (exit code $code)."
		rm -f "$out"
	done
	fail "the $label was not made after $attempts attempts. Read the output above."
}

export_one "signed APK" "Android release APK" "$apk"
export_one "signed AAB (Gradle, this takes a few minutes)" "Android release AAB" "$aab"

echo
printf '%s bytes  %s\n' "$(wc -c < "$apk")" "build/fairdeal.apk" "$(wc -c < "$aab")" "build/fairdeal.aab"

# Check -----------------------------------------------------------------------

echo
code=0
bash "$root/scripts/check_release.sh" "$apk" "$aab" 2>&1 | mask || code=$?
[ "$code" -eq 0 ] || fail "the release check did not pass (exit code $code). Read the output above."

echo
echo "Release built: $aab (upload to Google Play) and $apk (share directly)."
if [ "$allow_dirty" -eq 1 ]; then
	echo "WARNING: built from a dirty tree. Do not publish these files."
fi
