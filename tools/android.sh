#!/usr/bin/env bash
# Android phone build from the command line (R-31, D-13). See ANDROID.md for one-time setup.
#
#   tools/android.sh check      verify Java, Android SDK, Godot, export templates, phone
#   tools/android.sh debug      build builds/hollow-king-debug.apk (installs it if a phone is on USB)
#
# A Google Play release (AAB) is backlog item B-14 and not set up here.
# Override the Godot command with GODOT=..., e.g.  GODOT="flatpak run org.godotengine.Godot" tools/android.sh debug
set -euo pipefail

SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"   # absolute path, before we cd
cd "$(dirname "$SELF")/.."
GODOT="${GODOT:-godot}"
DEBUG_KEYSTORE="${HOME}/.android/debug.keystore"
PKG="com.jlyle.hollowking"

ok()   { printf '  \e[32mOK\e[0m   %s\n' "$*"; }
bad()  { printf '  \e[31mFIX\e[0m  %s\n' "$*"; FAILED=1; }
info() { printf '\e[33m==>\e[0m %s\n' "$*"; }

check() {
	FAILED=0
	info "Checking Android build setup"
	if $GODOT --version >/dev/null 2>&1; then
		ok "Godot $($GODOT --version 2>/dev/null | head -1)"
	else
		bad "Godot not found. Install it or set GODOT=..."
	fi
	local jbin="" jver=""
	if [ -n "${JAVA_HOME:-}" ] && [ -x "$JAVA_HOME/bin/java" ]; then jbin="$JAVA_HOME/bin/java"; elif command -v java >/dev/null; then jbin="$(command -v java)"; fi
	[ -n "$jbin" ] && jver="$("$jbin" -version 2>&1 | head -1 | sed -E 's/.*"([0-9]+)[^"]*".*/\1/')"
	if [ "$jver" = "17" ]; then
		ok "Java 17 ($jbin)"
	elif [ -n "$jver" ] && [ "$jver" -gt 17 ] 2>/dev/null; then
		ok "Java $jver ($jbin) - newer than 17 is supported; 17 is Godot's recommendation"
	else
		bad "Java 17 or newer not found in JAVA_HOME or PATH (ANDROID.md step 1)"
	fi
	if [ -n "${ANDROID_HOME:-}" ] && [ -x "$ANDROID_HOME/platform-tools/adb" ]; then
		ok "Android SDK at ANDROID_HOME=$ANDROID_HOME"
		if ls -d "$ANDROID_HOME"/build-tools/*/ >/dev/null 2>&1; then ok "  build-tools: $(ls "$ANDROID_HOME/build-tools" | tr '\n' ' ')"; else bad "  no build-tools installed (ANDROID.md step 2)"; fi
		if ls -d "$ANDROID_HOME"/platforms/android-*/ >/dev/null 2>&1; then ok "  platforms: $(ls "$ANDROID_HOME/platforms" | tr '\n' ' ')"; else bad "  no Android platform installed (ANDROID.md step 2)"; fi
	else
		bad "ANDROID_HOME not set or adb missing (ANDROID.md step 2)"
	fi
	local ver
	ver="$($GODOT --version 2>/dev/null | head -1 | sed -E 's/^([0-9.]+[0-9]\.(stable|rc[0-9]*|beta[0-9]*|dev[0-9]*)).*/\1/' || true)"   # e.g. 4.5.stable, 4.5.1.stable
	if [ -n "$ver" ] && { [ -d "$HOME/.local/share/godot/export_templates/$ver" ] || \
		[ -d "$HOME/.var/app/org.godotengine.Godot/data/godot/export_templates/$ver" ]; }; then
		ok "Export templates for $ver"
	else
		bad "Export templates for '${ver:-?}' not installed (ANDROID.md step 3)"
	fi
	if [ -f "$DEBUG_KEYSTORE" ]; then ok "Debug keystore $DEBUG_KEYSTORE"; else info "  debug keystore will be created on first 'debug' build"; fi
	if command -v adb >/dev/null || [ -x "${ANDROID_HOME:-/nonexistent}/platform-tools/adb" ]; then
		local adb_bin; adb_bin="$(command -v adb || echo "$ANDROID_HOME/platform-tools/adb")"
		if "$adb_bin" devices | sed 1d | grep -q 'device$'; then ok "Phone connected over USB"; else info "  no phone connected (needed only to install the debug APK)"; fi
	fi
	[ "$FAILED" = 0 ] && info "All set." || { info "Fix the items marked FIX, then run this again."; return 1; }
}

ensure_debug_keystore() {
	if [ ! -f "$DEBUG_KEYSTORE" ]; then
		info "Creating debug keystore at $DEBUG_KEYSTORE"
		mkdir -p "$(dirname "$DEBUG_KEYSTORE")"
		keytool -keyalg RSA -genkeypair -alias androiddebugkey -keypass android -keystore "$DEBUG_KEYSTORE" \
			-storepass android -dname "CN=Android Debug,O=Android,C=US" -validity 9999 -deststoretype pkcs12
	fi
}

import_assets() {
	info "Importing assets"
	$GODOT --headless --path . --import >/dev/null 2>&1 || true
}

debug() {
	ensure_debug_keystore
	import_assets
	mkdir -p builds
	info "Exporting debug APK"
	GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$DEBUG_KEYSTORE" \
	GODOT_ANDROID_KEYSTORE_DEBUG_USER="androiddebugkey" \
	GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD="android" \
		$GODOT --headless --path . --export-debug "Android Debug (APK)" builds/hollow-king-debug.apk
	ls -lh builds/hollow-king-debug.apk
	local adb_bin; adb_bin="$(command -v adb || echo "${ANDROID_HOME:-}/platform-tools/adb")"
	if [ -x "$adb_bin" ] && "$adb_bin" devices | sed 1d | grep -q 'device$'; then
		info "Installing on phone"
		"$adb_bin" install -r builds/hollow-king-debug.apk
		"$adb_bin" shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || true
		info "Launched on phone. Live logs:  adb logcat -s godot"
	else
		info "No phone on USB. Upload builds/hollow-king-debug.apk to Google Drive and open it on the phone (ANDROID.md step 5)."
	fi
}

case "${1:-}" in
	check) check ;;
	debug) debug ;;
	*) sed -n '2,7p' "$SELF" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
