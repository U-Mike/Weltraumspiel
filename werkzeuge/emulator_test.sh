#!/usr/bin/env bash
# Startet einen Android-TV-Emulator (Android 11), installiert die App, bedient
# sie nur mit Tasten und macht Bildschirmfotos.
# Aufruf: werkzeuge/emulator_test.sh APK ZIELORDNER
set -euo pipefail
apk="$1"
ziel="$2"
paket=de.weltraumspiel.pilot
bild="system-images;android-30;android-tv;x86"
werkzeug="$ANDROID_HOME/cmdline-tools/latest/bin"
export ANDROID_AVD_HOME="$HOME/.android/avd"
mkdir -p "$ziel" "$ANDROID_AVD_HOME"

{ yes || true; } 2>/dev/null | "$werkzeug/sdkmanager" --install "$bild" emulator platform-tools > /dev/null
echo no | "$werkzeug/avdmanager" create avd --force --name tv --package "$bild" --device tv_1080p > /dev/null
PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
# Der adb-Schluessel muss vor dem Emulator da sein, sonst gilt die Verbindung als nicht erlaubt.
adb start-server
test -s "$HOME/.android/adbkey" || adb keygen "$HOME/.android/adbkey"
adb pubkey "$HOME/.android/adbkey" > "$HOME/.android/adbkey.pub"
emulator -avd tv -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader_indirect -memory 3072 -cores 4 > "$ziel/emulator.log" 2>&1 &
emulator_nr=$!
aufraeumen() {
	timeout 20 adb logcat -d > "$ziel/logcat.txt" 2>/dev/null || true
	timeout 10 adb emu kill > /dev/null 2>&1 || true
	sleep 2
	kill "$emulator_nr" 2>/dev/null || true
}
trap aufraeumen EXIT

echo "Warte auf Android ..."
SECONDS=0
until [ "$(timeout 5 adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; do
	if [ "$SECONDS" -gt 240 ] || ! kill -0 "$emulator_nr" 2>/dev/null; then
		echo "FEHLER: Emulator startet nicht (nach $SECONDS s). Seine Meldungen:"
		tail -n 60 "$ziel/emulator.log"
		timeout 5 adb devices || true
		exit 1
	fi
	sleep 3
done
echo "Android laeuft nach $SECONDS s"
adb shell getprop ro.build.version.release
adb install -r "$apk"
echo "--- Vom TV-Startbildschirm aus startbar:"
adb shell cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category.LEANBACK_LAUNCHER | tee "$ziel/leanback.txt"
grep -q "$paket" "$ziel/leanback.txt"
adb logcat -c
adb shell monkey -p "$paket" -c android.intent.category.LEANBACK_LAUNCHER 1 > /dev/null

# Wartet, bis die App die Meldung $1 zum $2-ten Mal ins Protokoll geschrieben hat, hoechstens $3 Sekunden.
warte_auf() {
	for _ in $(seq "$3"); do
		[ "$(adb logcat -d -s godot:V | grep -c "$1")" -ge "$2" ] && return 0
		sleep 1
	done
	echo "FEHLER: Meldung '$1' kam nicht"
	adb exec-out screencap -p > "$ziel/99_haengt.png" || true
	adb logcat -d | grep -iE "AndroidRuntime|DEBUG|godot" | tail -60
	exit 1
}
foto() { sleep "${2:-2}"; adb exec-out screencap -p > "$ziel/$1.png"; echo "Foto $1: $(stat -c %s "$ziel/$1.png") Byte"; }
laeuft() { adb shell pidof "$paket" > /dev/null || { echo "FEHLER: App laeuft nicht mehr nach: $1"; adb logcat -d | grep -E "AndroidRuntime|DEBUG|godot|Godot" | tail -60; exit 1; }; }
taste() { for t in "$@"; do adb shell input keyevent "$t"; sleep 0.4; done; }

warte_auf APP-BEREIT 1 90
foto 1_menue 2; laeuft Start
taste 20 23; foto 2_info; laeuft Geraete-Infos
taste 22; foto 3_info2; taste 4
taste 20 23 19 20 24 82; foto 4_tasten; laeuft Tasten-Test
adb shell input keyevent --longpress 4; sleep 1
# Der Test verlaesst die Seite nur bei echtem Halten. Darum hier neu starten.
adb shell am force-stop "$paket"
adb shell monkey -p "$paket" -c android.intent.category.LEANBACK_LAUNCHER 1 > /dev/null
warte_auf APP-BEREIT 2 60; sleep 1
taste 20 20 20 23; foto 5_sensoren 3; laeuft Sensoren; taste 4
taste 20 23; foto 6_brille; laeuft Brille; taste 4
taste 20 23 23; foto 7_testbild_3d 4; laeuft 3D-Testbild; taste 4
taste 20 23; foto 8_testflug_3d 5; laeuft 3D-Testflug; taste 4
taste 20 23; warte_auf LEISTUNGSTEST-FERTIG 1 150; foto 9_leistung 1; laeuft Leistungstest; taste 4
taste 20 23; foto 10_ergebnis; taste 22; foto 11_ergebnis2; laeuft Ergebnis; taste 4
taste 4 4; sleep 3
if adb shell pidof "$paket" > /dev/null; then echo "Hinweis: Prozess nach Beenden noch vorhanden"; else echo "App sauber beendet"; fi

adb logcat -d > "$ziel/logcat.txt"
echo "--- Meldungen der App:"
grep -E " godot|Godot" "$ziel/logcat.txt" | grep -E " [EW] " | sort -u -k6 | head -40 || true
if grep -E "FATAL EXCEPTION|SCRIPT ERROR|Fatal signal" "$ziel/logcat.txt"; then echo "FEHLER im Protokoll"; exit 1; fi
echo "EMULATORTEST BESTANDEN"
