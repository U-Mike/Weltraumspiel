#!/usr/bin/env bash
# Startet einen Android-TV-Emulator (Android 11), installiert die App, bedient
# sie nur mit Tasten und macht Bildschirmfotos.
# Aufruf: werkzeuge/emulator_test.sh APK VERALTETE_APK ZIELORDNER
set -euo pipefail
apk="$1"
veraltet="$2"
ziel="$3"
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
# "swangle" statt "swiftshader_indirect": Dessen alte Software-Grafik scheitert schon an Godots eigenen Shadern.
emulator -avd tv -no-window -no-audio -no-boot-anim -no-snapshot -gpu swangle -memory 3072 -cores 4 > "$ziel/emulator.log" 2>&1 &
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
seite() { warte_auf "SEITE-SICHTBAR $1" "${2:-1}" 60; } # $1 = Seite, $2 = zum wievielten Mal
# Erst die Saturn-Mission (2D). Der Emulator schafft nur wenige Bilder je Sekunde, darum dauert der Vorspann lange.
taste 23; seite einweisung; foto 2_einweisung 2; laeuft Einweisung
taste 23; seite flug; foto 3_vorspann 4; foto 4_vorspann 20
taste 23; foto 5_flug 25; laeuft Vorspann # OK ueberspringt den Rest des Vorspanns.
adb shell input keyevent --longpress 23; taste 21 21 19 23; foto 6_flug 8; laeuft Lenken
taste 4; warte_auf PAUSE-AN 1 20; taste 20 23; foto 7_pause 2; taste 4; foto 8_cockpit 3; laeuft Cockpit
taste 4; warte_auf PAUSE-AN 2 20; taste 19 23; seite einweisung 2; taste 4; seite hauptmenue 2
# Kurz in den Erdorbit
taste 20 23; seite flug 2; foto 9_erdorbit 6; laeuft Erdorbit
taste 4; warte_auf PAUSE-AN 3 20; taste 19 23; seite hauptmenue 3
taste 20 20 20 23; seite diagnose
taste 20 23; seite info; foto 10_info 1; laeuft Geraete-Infos; taste 4
taste 20 23; seite tasten; taste 19 20 21 22 23 82; foto 11_tasten 1; laeuft Tasten-Test
# Diese Seite verlaesst man nur durch langes Halten, das "input" nicht kann. Darum Neustart.
adb shell am force-stop "$paket"
adb shell monkey -p "$paket" -c android.intent.category.LEANBACK_LAUNCHER 1 > /dev/null
warte_auf APP-BEREIT 2 60
taste 20 20 20 20 23; warte_auf "SEITE-SICHTBAR diagnose" 3 60
taste 20 20 20 23; seite sensoren; foto 12_sensoren 2; laeuft Sensoren; taste 4
taste 20 23; seite brille; laeuft Brille; taste 4
taste 20 23; seite testbild; taste 23; foto 13_testbild_3d 3; laeuft 3D-Testbild; taste 4
taste 20 23; warte_auf "LEISTUNG-STUFE 3" 1 90; foto 14_leistung_3d 1
warte_auf "LEISTUNG-STUFE 7" 1 90; foto 15_leistung_orbit 2; warte_auf LEISTUNGSTEST-FERTIG 1 60; foto 16_leistung 2; laeuft Leistungstest; taste 4
taste 20 23; seite ergebnis; taste 22; foto 17_ergebnis2 1; laeuft Ergebnis; taste 4
taste 20 23; seite teilen
adb forward tcp:18080 tcp:8080
curl -sS -m 20 http://127.0.0.1:18080/ > "$ziel/bericht.html"
grep -q "LEISTUNG" "$ziel/bericht.html" || { echo "FEHLER: Bericht im WLAN fehlt"; exit 1; }
echo "--- Bericht:"; sed -n '/<textarea/,/<\/textarea/p' "$ziel/bericht.html" | cut -c1-200
taste 4
taste 4; sleep 2
taste 4 4; sleep 3
if adb shell pidof "$paket" > /dev/null; then echo "Hinweis: Prozess nach Beenden noch vorhanden"; else echo "App sauber beendet"; fi

protokoll_pruefen() {
	adb logcat -d > "$ziel/$1"
	echo "--- Meldungen der App:"
	grep -E " godot|Godot" "$ziel/$1" | grep -E " [EW] " | sort -u -k6 | head -40 || true
	if grep -E "FATAL EXCEPTION|SCRIPT ERROR|Fatal signal|linking failed|compilation failed|unable to bind shader" "$ziel/$1"; then echo "FEHLER im Protokoll"; exit 1; fi
}
protokoll_pruefen logcat1.txt

# Update: Eine absichtlich veraltete Fassung sucht und laedt das echte Release von GitHub. Das enthaelt nur Bibliotheken
# fuer ARM, der Emulator braucht x86. Darum tauscht der Test die geladene Datei vor dem Installieren gegen die neue Emulator-APK.
echo "--- Update"
code() { adb shell dumpsys package "$paket" | grep -oE "versionCode=[0-9]+" | head -1 | cut -d= -f2; }
starten() { adb shell monkey -p "$paket" -c android.intent.category.LEANBACK_LAUNCHER 1 > /dev/null; }
# Drueckt den Bestaetigen-Knopf in Androids Dialog.
bestaetigen() {
	for _ in $(seq 15); do
		adb shell uiautomator dump /sdcard/f.xml > /dev/null 2>&1 || true
		ort=$(adb shell cat /sdcard/f.xml 2>/dev/null | python3 -c '
import re, sys
for k in re.findall(r"<node [^>]*>", sys.stdin.read()):
    if "android:id/button1" in k and "enabled=\"true\"" in k:
        a = [int(z) for z in re.search(r"bounds=\"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", k).groups()]
        print((a[0] + a[2]) // 2, (a[1] + a[3]) // 2)
        break')
		if [ -n "$ort" ]; then echo "Knopf bei $ort"; adb shell input tap $ort; return 0; fi
		sleep 2
	done
	echo "FEHLER: Androids Dialog kam nicht"; foto 98_dialog_fehlt 0
	adb shell cat /sdcard/f.xml | head -c 3000; adb logcat -d | grep -iE "PackageInstaller|InstallStart|ActivityTaskManager" | tail -30
	exit 1
}
adb uninstall "$paket" > /dev/null
adb install "$veraltet"
adb logcat -c
starten; warte_auf APP-BEREIT 1 90
taste 20 20 20 23; seite optionen; taste 19; foto 18_optionen 2; taste 23
warte_auf UPDATE-GEFUNDEN 1 60; foto 19_gefunden 1
taste 23; foto 20_laedt 6; warte_auf UPDATE-BEREIT 1 240; foto 21_bereit 1
adb shell appops set "$paket" REQUEST_INSTALL_PACKAGES deny
taste 23; foto 22_erlaubnis 6
adb shell appops set "$paket" REQUEST_INSTALL_PACKAGES allow
adb shell am force-stop "$paket"; adb shell input keyevent 3
adb root > /dev/null; sleep 3; adb wait-for-device
adb push "$apk" /data/local/tmp/neu.apk > /dev/null
adb shell "cat /data/local/tmp/neu.apk > /data/data/$paket/files/update/update.apk && rm /data/local/tmp/neu.apk"
starten; warte_auf APP-BEREIT 2 90
taste 20 20 20 23; seite optionen 2; taste 19 23; warte_auf UPDATE-BEREIT 2 60
echo "Vorher: Version $(code)"
taste 23; foto 23_dialog 6; bestaetigen; foto 24_installiert 12
for _ in $(seq 30); do [ "$(code)" != 1 ] && break; sleep 2; done
echo "Nachher: Version $(code)"
[ "$(code)" != 1 ] || { echo "FEHLER: Update wurde nicht installiert"; exit 1; }
starten; warte_auf APP-BEREIT 3 90; foto 25_neu 2; laeuft "Start nach dem Update"
if adb shell ls "/data/data/$paket/files/update/update.apk" > /dev/null 2>&1; then echo "FEHLER: Alte Update-Datei liegt noch da"; exit 1; fi
protokoll_pruefen logcat.txt
echo "EMULATORTEST BESTANDEN"
