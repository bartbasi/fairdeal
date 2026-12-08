#!/usr/bin/env bash
# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
#
# Checks the two signed release files. Run from any folder, in Git Bash:
#   scripts/check_release.sh [apk] [aab]    (default: build/fairdeal.apk build/fairdeal.aab)
# scripts/release.sh runs it after the build.
#
# The APK first goes through scripts/check_apk.sh (permissions, arm64-v8a only,
# bundled files, deal library, manifest values, launcher icon pictures, credits).
# Then, for the APK and the AAB alike, it checks that:
#   1. the package, version code and version name match the release presets in
#      export_presets.cfg, the three presets agree, and project.godot's
#      config/version equals the version name;
#   2. the file is not debuggable;
#   3. the manifest requests no permission, has no queries, no service and no
#      component beyond the ones Godot's template is known to have, and keeps
#      allowBackup false, portrait, resizeable, appCategory game and the target SDK
#      of the debug build (36);
#   4. the file is signed by the upload key (the SHA-256 below), and not by the
#      debug key;
#   5. no file from tools/, tests/, docs/, prototypes/, scripts/ or icons/ is inside,
#      and no key or password file is inside.
# For the AAB it also checks arm64-v8a only, LICENSE, NOTICE and the font license,
# the deal library, and that every bundled part is credited in NOTICE and README.md.
# An AAB's manifest is protobuf, so its manifest and resource table are copied
# into a small zip that aapt2 can read.
#
# Exit code 0: every check passed. 1: a check failed or a tool is missing.
# 2: a bundled part is not credited.
#
# Needs the Android SDK build-tools (C:\Android\Sdk, or set ANDROID_SDK), the JDK
# (keytool, jarsigner, jar) and unzip, all on PATH in Git Bash.

set -uo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
apk="${1:-$root/build/fairdeal.apk}"
aab="${2:-$root/build/fairdeal.aab}"
sdk="${ANDROID_SDK:-C:/Android/Sdk}"
presets="$root/export_presets.cfg"
# The upload certificate's SHA-256, as Play Console shows it. The same value is in
# scripts/release.sh.
want_sha256="68:CB:00:C3:2A:62:56:A7:9D:22:B9:92:AA:E7:33:6E:94:08:14:87:4B:C6:CD:EA:F0:F1:29:49:B1:6B:69:9B"
want_target_sdk="36"
# The only components the manifest may hold. Godot's template has these, and the
# debug APK has the same. Anything else came from a new library: stop and look.
allowed_components="activity com.godot.game.GodotApp
activity org.godotengine.godot.utils.ProcessPhoenix
activity-alias com.godot.game.GodotAppLauncher
provider androidx.core.content.FileProvider
provider androidx.startup.InitializationProvider
receiver androidx.profileinstaller.ProfileInstallReceiver"
failed=0
uncredited=0

for f in "$apk" "$aab"; do
	if [ ! -f "$f" ]; then
		echo "There is no file at $f. Build it first (scripts/release.sh)."
		exit 1
	fi
done
apk="$(cd "$(dirname "$apk")" && pwd)/$(basename "$apk")"
aab="$(cd "$(dirname "$aab")" && pwd)/$(basename "$aab")"
tools_dir="$(ls -d "$sdk"/build-tools/* 2> /dev/null | sort -V | tail -n 1)"
pick() { # tool name: .exe, .bat or plain
	local n
	for n in "$tools_dir/$1.exe" "$tools_dir/$1.bat" "$tools_dir/$1"; do
		[ -f "$n" ] && { echo "$n"; return; }
	done
}
aapt2="$(pick aapt2)"
apksigner="$(pick apksigner)"
dexdump="$(pick dexdump)"
if [ -z "$tools_dir" ] || [ -z "$aapt2" ] || [ -z "$apksigner" ] || [ -z "$dexdump" ]; then
	echo "aapt2, apksigner and dexdump were not found in $sdk/build-tools. Install Android SDK Build-Tools, or set ANDROID_SDK."
	exit 1
fi
for tool in unzip keytool jarsigner jar; do
	command -v "$tool" > /dev/null 2>&1 || { echo "'$tool' was not found. Run this in Git Bash with the JDK on PATH."; exit 1; }
done

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

fail() {
	echo "FAIL: $1"
	failed=1
}

# The presets -----------------------------------------------------------------

# preset_value NAME KEY prints a value from the options of the preset with that name.
preset_value() {
	tr -d '\r' < "$presets" | awk -v want="$1" -v key="$2" '
		/^\[preset\.[0-9]+\]$/ { sect = $0; sub(/^\[preset\./, "", sect); sub(/\]$/, "", sect); next }
		/^name=/ { v = $0; sub(/^name="/, "", v); sub(/"$/, "", v); if (v == want) idx = sect; next }
		/^\[preset\.[0-9]+\.options\]$/ { o = $0; sub(/^\[preset\./, "", o); sub(/\.options\]$/, "", o); on = (o == idx); next }
		/^\[/ { on = 0; next }
		on && index($0, key "=") == 1 { v = substr($0, length(key) + 2); gsub(/^"|"$/, "", v); print v; exit }'
}

echo "== Release presets =="
for key in package/unique_name version/code version/name; do
	d="$(preset_value "Android" "$key")"
	a="$(preset_value "Android release APK" "$key")"
	b="$(preset_value "Android release AAB" "$key")"
	if [ -n "$d" ] && [ "$d" = "$a" ] && [ "$d" = "$b" ]; then
		echo "OK: $key is $d in the debug, APK and AAB presets."
	else
		fail "$key differs between the presets (debug '$d', APK '$a', AAB '$b'). They must agree."
	fi
done
want_package="$(preset_value "Android release AAB" package/unique_name)"
want_code="$(preset_value "Android release AAB" version/code)"
want_name="$(preset_value "Android release AAB" version/name)"
project_version="$(tr -d '\r' < "$root/project.godot" | sed -n 's/^config\/version="\(.*\)"$/\1/p' | head -n 1)"
if [ "$project_version" = "$want_name" ]; then
	echo "OK: project.godot config/version is $project_version, the version name."
else
	fail "project.godot config/version is '$project_version', the presets say '$want_name'. About shows config/version."
fi
if [ "$(tr -d '\r' < "$presets" | grep -c '^permissions/.*=true')" -ne 0 ] || \
	[ "$(tr -d '\r' < "$presets" | grep '^permissions/custom_permissions=' | grep -vc 'PackedStringArray()')" -ne 0 ]; then
	fail "export_presets.cfg asks for a permission."
else
	echo "OK: no preset asks for any permission."
fi

# check_manifest LABEL SOURCE: SOURCE is an APK or a zip with AndroidManifest.xml.
check_manifest() {
	local label="$1" src="$2" manifest value got changes perm_out perm_lines comps bad line elem name exp
	manifest="$("$aapt2" dump xmltree --file AndroidManifest.xml "$src" 2> /dev/null | tr -d '\r' | sed 's|http://schemas.android.com/apk/res/android:||')"
	if [ -z "$manifest" ]; then
		fail "aapt2 could not read the manifest of the $label."
		return
	fi
	mval() { printf '%s\n' "$manifest" | grep -m1 -E "A: $1[(=]" | sed 's/^[^=]*=//; s/ (Raw:.*//; s/^"//; s/"$//'; }
	expect() { # attribute, expected, meaning
		got="$(mval "$1")"
		if [ "$got" = "$2" ]; then
			echo "OK: $1 is $got ($3)."
		else
			fail "$1 is '$got' in the $label, expected $2 ($3)."
		fi
	}
	got="$(mval package)"
	[ "$got" = "$want_package" ] && echo "OK: package is $got." || fail "package is '$got' in the $label, expected '$want_package'."
	got="$(mval versionCode)"
	[ "$got" = "$want_code" ] && echo "OK: version code is $got." || fail "version code is '$got' in the $label, expected '$want_code'."
	got="$(mval versionName)"
	[ "$got" = "$want_name" ] && echo "OK: version name is $got." || fail "version name is '$got' in the $label, expected '$want_name'."
	expect targetSdkVersion "$want_target_sdk" "same target as the debug build"
	echo "Info: minSdkVersion is $(mval minSdkVersion)."
	expect allowBackup false "no backup of saves"
	expect screenOrientation 1 "portrait"
	expect resizeableActivity true "resizable"
	expect appCategory 0 "game"
	changes="$(mval configChanges)"
	if [ -n "$changes" ] && [ $(( changes & 0x1d80 )) -eq $(( 0x1d80 )) ]; then
		echo "OK: configChanges is $changes, it includes 0x1d80."
	else
		fail "configChanges is '$changes' in the $label, it must include 0x1d80."
	fi
	if printf '%s\n' "$manifest" | grep -q -E 'A: debuggable\('; then
		fail "the $label sets debuggable. A release must not."
	else
		echo "OK: the $label is not debuggable."
	fi
	# Permissions: aapt2's list, and any permission element in the manifest.
	perm_out="$("$aapt2" dump permissions "$src" 2> /dev/null | tr -d '\r' | grep -v '^package' | grep -v '^$' || true)"
	perm_lines="$(printf '%s\n' "$manifest" | grep -E 'E: (uses-permission|uses-permission-sdk-23|permission)' || true)"
	if [ -n "$perm_out" ] || [ -n "$perm_lines" ]; then
		printf '%s\n%s\n' "$perm_out" "$perm_lines"
		fail "the $label requests permissions. It must request none, not even INTERNET."
	else
		echo "OK: the $label requests no permissions."
	fi
	bad="$(printf '%s\n' "$manifest" | grep -E 'E: (queries|service|uses-library|uses-native-library|package|intent) ' || true)"
	if [ -n "$bad" ]; then
		printf '%s\n' "$bad"
		fail "the manifest of the $label has an element the debug build does not (queries, service, uses-library). Look at it."
	fi
	# Components: elem, name, exported, authorities.
	comps="$(printf '%s\n' "$manifest" | awk '
		function flush() { if (elem != "") print elem "|" name "|" exported "|" auth; elem = ""; name = ""; exported = "unset"; auth = "" }
		/E: / {
			flush()
			if ($0 ~ /E: (activity|activity-alias|provider|receiver|service) /) { elem = $2; exported = "unset" }
			next
		}
		elem != "" && /A: name\(/ && name == "" { name = $0; sub(/^[^"]*"/, "", name); sub(/".*$/, "", name) }
		elem != "" && /A: exported\(/ { exported = $0; sub(/.*\)=/, "", exported); sub(/ .*$/, "", exported) }
		elem != "" && /A: authorities\(/ { auth = $0; sub(/^[^"]*"/, "", auth); sub(/".*$/, "", auth) }
		END { flush() }')"
	echo "Components of the $label (kind, name, exported, authority):"
	printf '%s\n' "$comps" | sed 's/^/  /'
	while IFS='|' read -r elem name exp auth; do
		[ -n "$elem" ] || continue
		if ! printf '%s\n' "$allowed_components" | grep -qxF "$elem $name"; then
			fail "the $label has the component $elem $name, which the debug build does not. Look at it."
		fi
		# Only the launcher alias and the profile installer's receiver (which needs the
		# DUMP permission to call, a permission only the system shell holds) are open.
		if [ "$exp" = "true" ] && [ "$name" != "com.godot.game.GodotAppLauncher" ] && [ "$name" != "androidx.profileinstaller.ProfileInstallReceiver" ]; then
			fail "the $label exports $elem $name. Only the launcher alias may be open."
		fi
	done <<< "$comps"
	if [ "$(printf '%s\n' "$comps" | wc -l)" -ne "$(printf '%s\n' "$allowed_components" | wc -l)" ]; then
		fail "the $label does not have the same number of components as the debug build ($(printf '%s\n' "$allowed_components" | wc -l))."
	fi
	dup="$(printf '%s\n' "$comps" | awk -F'|' '$4 != "" { print $4 }' | sort | uniq -d)"
	if [ -n "$dup" ]; then
		echo "Note: two providers in the $label share the authority $dup. Android registers one of them. Harmless, known in docs/release.md."
	fi
}

# Normalizes a SHA-256 to upper case with colons.
colon_upper() { tr 'a-f' 'A-F' | tr -d ':' | sed 's/../&:/g; s/:$//'; }

echo
echo "================ The signed APK: $apk ================"
echo
apk_code=0
bash "$root/scripts/check_apk.sh" "$apk" || apk_code=$?
case "$apk_code" in
	0) ;;
	2) uncredited=1 ;;
	*) fail "scripts/check_apk.sh failed on the release APK (exit code $apk_code)." ;;
esac

echo
echo "== Release checks on the APK =="
check_manifest "release APK" "$apk"
certs="$("$apksigner" verify --print-certs "$apk" 2>&1 | tr -d '\r')" || fail "the APK signature does not verify: $certs"
apk_dn="$(printf '%s\n' "$certs" | sed -n 's/^Signer #1 certificate DN: //p' | head -n 1)"
apk_sha="$(printf '%s\n' "$certs" | sed -n 's/^Signer #1 certificate SHA-256 digest: //p' | head -n 1 | colon_upper)"
echo "Signer: $apk_dn"
echo "SHA-256: $apk_sha"
if [ "$apk_sha" = "$want_sha256" ]; then
	echo "OK: the APK is signed with the upload key."
else
	fail "the APK is not signed with the upload key (expected $want_sha256)."
fi
case "$apk_dn" in
	*"Android Debug"*) fail "the APK is signed with the debug key." ;;
esac
apk_signers="$(printf '%s\n' "$certs" | grep -c '^Signer #[0-9]* certificate DN' || true)"
[ "$apk_signers" = "1" ] || fail "the APK has $apk_signers signers, expected 1."
bad="$(unzip -Z1 "$apk" | grep -E '[.]keystore$|[.]jks$|[.]p12$|password' || true)"
if [ -n "$bad" ]; then
	printf '%s\n' "$bad"
	fail "the APK holds key or password files."
else
	echo "OK: no key or password file is inside the APK."
fi

echo
echo "================ The AAB: $aab ================"
echo
echo "== Everything the AAB bundles (unzip -l, without res/ and the deal files) =="
unzip -l "$aab" | grep -v -E ' (base/res/|assetPackInstallTime/assets/data/)'
aab_entries="$(unzip -Z1 "$aab")"
echo "($(printf '%s\n' "$aab_entries" | grep -c .) entries in all, $(printf '%s\n' "$aab_entries" | grep -c '^assetPackInstallTime/assets/data/') of them deal files.)"

echo
echo "== Native libraries =="
aab_libs="$(printf '%s\n' "$aab_entries" | grep -E '^base/lib/' || true)"
printf '%s\n' "$aab_libs"
if [ -z "$aab_libs" ]; then
	fail "the AAB holds no native libraries."
elif printf '%s\n' "$aab_libs" | grep -v '^base/lib/arm64-v8a/' | grep -q .; then
	fail "native code for another architecture is inside the AAB. Only arm64-v8a is allowed."
else
	echo "OK: only arm64-v8a native code."
fi

echo
echo "== Files that must not be inside the AAB =="
leaked="$(printf '%s\n' "$aab_entries" | grep -E '(^|/)assets/(tools|tests|docs|prototypes|scripts|icons|build|android)/' || true)"
if [ -n "$leaked" ]; then
	printf '%s\n' "$leaked"
	fail "left-out folders are inside the AAB."
else
	echo "OK: none of tools/, tests/, docs/, prototypes/, scripts/, icons/ is inside."
fi
bad="$(printf '%s\n' "$aab_entries" | grep -E '[.]keystore$|[.]jks$|[.]p12$|password' || true)"
if [ -n "$bad" ]; then
	printf '%s\n' "$bad"
	fail "the AAB holds key or password files."
else
	echo "OK: no key or password file is inside the AAB."
fi
# The game's files sit in the install time asset pack, as assets/ inside it.
for f in LICENSE NOTICE src/theme/fonts/OFL.txt; do
	if printf '%s\n' "$aab_entries" | grep -qxF "assetPackInstallTime/assets/$f"; then
		echo "OK: $f is inside."
	else
		fail "$f is missing from the AAB."
	fi
done
for f in LICENSE NOTICE src/theme/fonts/OFL.txt; do
	if unzip -p "$aab" "assetPackInstallTime/assets/$f" 2> /dev/null | cmp -s - "$root/$f"; then
		echo "OK: $f in the AAB is the same as the file in the repo."
	else
		fail "$f in the AAB differs from the file in the repo."
	fi
done

echo
echo "== Files under data/ =="
modes="klondike_1|klondike_3|spider_1|spider_2|spider_4|freecell|tripeaks"
allowed="^data/deals/($modes)/(deals\.json|lines_[0-9]{3}\.json)\$"
aab_data="$(printf '%s\n' "$aab_entries" | sed -n 's|^assetPackInstallTime/assets/\(data/.*\)$|\1|p' | sort)"
repo_data="$(cd "$root" && find data -type f ! -name '*.uid' 2> /dev/null | sort)"
stray="$(printf '%s\n' "$aab_data" | grep -v '^$' | grep -Ev "$allowed" || true)"
only_repo="$(comm -23 <(printf '%s\n' "$repo_data" | grep -v '^$') <(printf '%s\n' "$aab_data" | grep -v '^$'))"
only_aab="$(comm -13 <(printf '%s\n' "$repo_data" | grep -v '^$') <(printf '%s\n' "$aab_data" | grep -v '^$'))"
[ -z "$stray" ] || { printf '%s\n' "$stray" | sed 's/^/  /'; fail "the AAB holds files under data/ that are not a mode folder's deals.json or lines_NNN.json."; }
[ -z "$only_repo" ] || { printf '%s\n' "$only_repo" | sed 's/^/  /'; fail "these files are in the repo but not in the AAB."; }
[ -z "$only_aab" ] || { printf '%s\n' "$only_aab" | sed 's/^/  /'; fail "these files are in the AAB but not in the repo."; }
for m in ${modes//|/ }; do
	printf '%s\n' "$aab_data" | grep -qxF "data/deals/$m/deals.json" || fail "data/deals/$m/deals.json is missing from the AAB."
done
if [ -z "$stray" ] && [ -z "$only_repo" ] && [ -z "$only_aab" ]; then
	echo "OK: $(printf '%s\n' "$aab_data" | grep -c .) file(s) under data/, the same set in the repo and the AAB."
fi

echo
echo "== The AAB's manifest =="
mkdir -p "$work/aabm"
unzip -p "$aab" base/manifest/AndroidManifest.xml > "$work/aabm/AndroidManifest.xml"
unzip -p "$aab" base/resources.pb > "$work/aabm/resources.pb"
manifest_zip="$work/aab_manifest.zip"
work_native="$(cygpath -w "$work" 2> /dev/null || echo "$work")"
( cd "$work/aabm" && jar --create --no-manifest --file "$work_native/aab_manifest.zip" AndroidManifest.xml resources.pb ) || fail "could not make the manifest zip."
check_manifest "AAB" "$manifest_zip"
if printf '%s\n' "$aab_entries" | grep -qE '^base/res/mipmap-.*/icon_monochrome\.webp$' \
	&& printf '%s\n' "$aab_entries" | grep -qE '^base/res/mipmap-.*/icon_foreground\.webp$' \
	&& printf '%s\n' "$aab_entries" | grep -qE '^base/res/mipmap-.*/icon_background\.webp$'; then
	echo "OK: the AAB holds the three launcher icon layers (background, foreground, monochrome). Their pictures are compared on the APK, which the same export makes."
else
	fail "the AAB lacks a launcher icon layer."
fi

echo
echo "== The AAB's signature =="
jar_out="$(jarsigner -verify "$aab" 2>&1 | tr -d '\r')"
case "$jar_out" in
	*"jar verified."*) echo "OK: the AAB signature verifies." ;;
	*) fail "the AAB signature does not verify: $jar_out" ;;
esac
aab_sha="$(keytool -printcert -jarfile "$aab" 2> /dev/null | tr -d '\r' | sed -n 's/^[[:space:]]*SHA256: //p' | head -n 1)"
aab_owner="$(keytool -printcert -jarfile "$aab" 2> /dev/null | tr -d '\r' | sed -n 's/^Owner: //p' | head -n 1)"
echo "Signer: $aab_owner"
echo "SHA-256: $aab_sha"
if [ "$aab_sha" = "$want_sha256" ]; then
	echo "OK: the AAB is signed with the upload key."
else
	fail "the AAB is not signed with the upload key (expected $want_sha256)."
fi
case "$aab_owner" in
	*"Android Debug"*) fail "the AAB is signed with the debug key." ;;
esac

echo
echo "== Java packages in the AAB's classes*.dex (class count, package) =="
mkdir -p "$work/dex"
unzip -oq "$aab" 'base/dex/classes*.dex' -d "$work/dex" 2> /dev/null
if ! ls "$work"/dex/base/dex/classes*.dex > /dev/null 2>&1; then
	fail "no classes*.dex could be extracted from the AAB, so its Java packages cannot be checked."
else
	descriptors="$("$dexdump" -f "$work"/dex/base/dex/classes*.dex | tr -d '\r' | grep 'Class descriptor' | sed "s/.*'L\(.*\);'.*/\1/")"
	roots="$(printf '%s\n' "$descriptors" | awk -F/ '
		{
			if ($1 == "org" || $1 == "com" || $1 == "net" || $1 == "io" || $1 == "android") { print $1 "/" $2 } else { print $1 }
		}' | sort | uniq -c | sort -rn)"
	printf '%s\n' "$roots"
	source "$root/scripts/lib_credits.sh"
	echo
	echo "== Bundled third party parts in the AAB, compared with NOTICE and README.md =="
	parts="$(printf '%s\n' "$roots" | awk '{ print $2 }'; printf '%s\n' "$aab_libs" | sed 's|.*/||' | grep .)"
	credit_table "$root" "$parts" "$descriptors"
fi

echo
if [ "$failed" -ne 0 ]; then
	echo "RESULT: FAILED. Read the FAIL lines above."
	exit 1
fi
if [ "$uncredited" -ne 0 ]; then
	echo "RESULT: a bundled part is not credited (see the tables). Ask the DM to update NOTICE, README and About."
	exit 2
fi
echo "RESULT: OK. APK and AAB: package, version, no permissions, not debuggable, upload key, arm64-v8a only, no left-out folder, every bundled part credited."
