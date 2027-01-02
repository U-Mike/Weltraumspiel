#!/usr/bin/env bash
# Startet einen Android-TV-Emulator (Android 11), installiert die App, bedient
# sie nur mit Tasten und macht Bildschirmfotos.
# Aufruf: werkzeuge/emulator_test.sh APK VERALTETE_APK ZIELORDNER NEUE_VERSION
set -euo pipefail
apk="$1"
veraltet="$2"
ziel="$3"
neue_version="$4"
paket=de.weltraumspiel.pilot
bild="system-images;android-30;android-tv;x86"
werkzeug="$ANDROID_HOME/cmdline-tools/latest/bin"
export ANDROID_AVD_HOME="$HOME/.android/avd"
mkdir -p "$ziel" "$ANDROID_AVD_HOME"

# Der Download kommt gelegentlich beschaedigt an, darum bis zu drei Versuche.
for versuch in 1 2 3; do
	if { yes || true; } 2>/dev/null | "$werkzeug/sdkmanager" --install "$bild" emulator platform-tools > /dev/null; then break; fi
	[ "$versuch" -lt 3 ] || { echo "FEHLER: Emulator laesst sich nicht laden"; exit 1; }
	sleep 10
done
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
# Der Test zaehlt Meldungen. Im kleinen Speicher von Android waeren die ersten nach einigen Minuten schon ueberschrieben.
adb logcat -G 16M
adb logcat -g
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
# Blaettert in der offenen Auswahl des freien Flugs zum Eintrag Nummer $1 (0 = erster) und nimmt ihn. Was vorgewaehlt ist, haengt vom Ort des Schiffs ab.
nimm() {
	local d; d=$(($1 - $(adb logcat -d -s godot:V | grep -o "AUSWAHL-AN [0-9]*" | tail -n 1 | cut -d" " -f2)))
	for ((; d > 0; d--)); do taste 22; done
	for ((; d < 0; d++)); do taste 21; done
	taste 23
}
taste() { for t in "$@"; do adb shell input keyevent "$t"; sleep 0.4; done; }

warte_auf APP-BEREIT 1 90
foto 1_menue 2; laeuft Start
seite() { warte_auf "SEITE-SICHTBAR $1" "${2:-1}" 60; } # $1 = Seite, $2 = zum wievielten Mal
# Erst die Mond-Mission (2D), sie ist beim ersten Start auf der Karte vorgewaehlt. Der Emulator schafft nur wenige
# Bilder je Sekunde, darum dauert der Vorspann lange.
taste 20 20 23; seite karte; foto 2_karte 3; laeuft Karte
taste 23; seite einweisung; foto 2_einweisung 2; laeuft Einweisung
taste 23; seite flug; foto 3_vorspann 4; foto 4_vorspann 20
taste 23; foto 5_flug 25; laeuft Vorspann # OK ueberspringt den Rest des Vorspanns.
adb shell input keyevent --longpress 23; taste 21 21 19 23; foto 6_flug 8; laeuft Lenken
taste 4; warte_auf PAUSE-AN 1 20; taste 20 23; foto 7_pause 2; taste 4; foto 8_freier_blick 3; laeuft "Freier Blick"
taste 4; warte_auf PAUSE-AN 2 20; taste 20 23 19 19 23 # Ansicht zurueck, dann verlassen
seite einweisung 2; taste 4; seite karte 2
# Auf der Karte eins nach links: Erde. Kurz in den Erdorbit.
taste 21; sleep 3; taste 23; seite einweisung 3; taste 23; seite flug 2; foto 9_erdorbit 6; laeuft Erdorbit
taste 4; warte_auf PAUSE-AN 3 20; taste 19 23; seite einweisung 4; taste 4; seite karte 3; taste 4; seite hauptmenue 2
taste 19 23; seite hangar; taste 21; foto 9_hangar 3; laeuft Hangar; taste 4; seite hauptmenue 3 # eins nach links: die Racedrohne
taste 20 20 20 23; seite optionen; taste 19 23; seite diagnose
taste 20 20 23; seite info; foto 10_info 1; laeuft Geraete-Infos; taste 4
taste 20 23; seite tasten; taste 19 20 21 22 23 82; foto 11_tasten 1; laeuft Tasten-Test
# Diese Seite verlaesst man nur durch langes Halten, das "input" nicht kann. Darum Neustart.
adb shell am force-stop "$paket"
adb shell monkey -p "$paket" -c android.intent.category.LEANBACK_LAUNCHER 1 > /dev/null
warte_auf APP-BEREIT 2 60; seite hauptmenue 4 # Erst druecken, wenn das Menue zu sehen ist, sonst fehlt unten eine Meldung beim Zaehlen.
# Freier Flug: Warp von der Erde zum Mond, hinab, landen, abheben. Der Emulator ist langsam, darum die langen Pausen.
taste 23; seite flug 3; foto 40_frei 8; laeuft "Freier Flug"
taste 82; warte_auf AUSWAHL-AN 1 20; foto 41_auswahl 2; nimm 5; warte_auf "WARP mond" 1 20; foto 42_warp 4; foto 47_warp 3; foto 48_warp 3
warte_auf "ANGEKOMMEN mond" 1 240; foto 43_mond 10; laeuft Warp
# Drittletzter Eintrag: die Umlaufbahnen, hier der Mond um die Erde.
taste 82; warte_auf AUSWAHL-AN 2 20; nimm -3; warte_auf "UMLAUF-AN monde" 1 20; foto 49_umlaufbahn 6; taste 4; laeuft Umlaufbahnen
taste 82; warte_auf AUSWAHL-AN 3 20; nimm 0; warte_auf "UNTEN mond" 1 120; foto 44_unten 8; laeuft Sinkflug
taste 23; warte_auf AUSWAHL-AN 4 20; taste 23; warte_auf "GELANDET mond" 1 240; foto 45_gelandet 8; laeuft Landung
taste 23; warte_auf AUSWAHL-AN 5 20; taste 23; warte_auf "ABGEHOBEN mond" 1 30; foto 46_start 15; laeuft Start
# Fuenftletzter Eintrag: der Sonnenaufgang. Ueber dem Mond wandert die Sonne dabei 1,2 Grad je Sekunde.
taste 82; warte_auf AUSWAHL-AN 6 20; nimm -5; warte_auf "SONNE AUF mond" 1 20; foto 46_sonnenaufgang 9; laeuft Sonnenaufgang
# Vorletzter Eintrag der Auswahl: die Sternkarte. Von dort zum Orionnebel und weiter zum Schwarzen Loch (Wege wie in pruefung.gd, _kartenweg).
taste 82; warte_auf AUSWAHL-AN 7 20; nimm -2; warte_auf AUSWAHL-AN 8 20; foto 50_sternkarte 2
taste 22 22 22 23; warte_auf "WARP orion" 1 30; warte_auf "ANGEKOMMEN orion" 1 300; foto 51_orion 12; laeuft Orionnebel
taste 82; warte_auf AUSWAHL-AN 9 20; nimm -2; warte_auf AUSWAHL-AN 10 20; taste 22 21 21 23; warte_auf "WARP sgra" 1 30
warte_auf "ANGEKOMMEN sgra" 1 300; foto 52_schwarzes_loch 12; laeuft "Schwarzes Loch"
# Karte der ganzen Milchstrasse (letzter Eintrag): ein Stueck fahren, dorthin springen, danach der Blick von aussen.
# Hier oeffnet die Menuetaste (82) die Auswahl, denn OK floege sofort los, wenn zufaellig gerade ein Planet vor der Nase steht.
taste 82; warte_auf AUSWAHL-AN 11 20; nimm -1; warte_auf GALAXIE-AN 1 20; taste 19 21 19 21 19; foto 53_galaxiekarte 2
taste 23; warte_auf "WARP g_" 1 30; warte_auf "ANGEKOMMEN g_" 1 300; foto 54_erfundener_stern 12; laeuft "Erfundener Stern"
taste 82; warte_auf AUSWAHL-AN 12 20; nimm -2; warte_auf AUSWAHL-AN 13 20; taste 22 23; warte_auf "WARP aussen" 1 30; warte_auf "ANGEKOMMEN aussen" 1 300; foto 55_von_aussen 12; laeuft "Blick von aussen"
taste 4; warte_auf PAUSE-AN 4 20; taste 19 23; seite hauptmenue 5
taste 20 20 20 20 23; seite optionen 2; taste 19 23; seite diagnose 3
taste 20 20 20 20 23; seite sensoren; foto 12_sensoren 2; laeuft Sensoren; taste 4
taste 20 23; seite brille; laeuft Brille; taste 4
taste 20 23; seite testbild; taste 23; foto 13_testbild_3d 3; laeuft 3D-Testbild; taste 4
taste 20 23; warte_auf "LEISTUNG-STUFE 3" 1 90; foto 14_leistung_3d 1
warte_auf "LEISTUNG-BILD 5" 1 120; foto 15_leistung_mars 1; warte_auf "LEISTUNG-BILD 6" 1 90; foto 15_leistung_jupiter 1; warte_auf "LEISTUNG-BILD 7" 1 90; foto 15_leistung_tunnel 1
warte_auf "LEISTUNG-BILD 8" 1 90; foto 15_leistung_sturm 1; warte_auf "LEISTUNG-BILD 9" 1 90; foto 15_leistung_orbit 1; warte_auf LEISTUNGSTEST-FERTIG 1 90; foto 16_leistung 2; laeuft Leistungstest; taste 4
taste 20 23; seite ergebnis; taste 22; foto 17_ergebnis2 1; laeuft Ergebnis; taste 4
taste 20 23; seite teilen
adb forward tcp:18080 tcp:8080
curl -sS -m 20 http://127.0.0.1:18080/ > "$ziel/bericht.html"
grep -q "LEISTUNG" "$ziel/bericht.html" || { echo "FEHLER: Bericht im WLAN fehlt"; exit 1; }
echo "--- Bericht:"; sed -n '/<textarea/,/<\/textarea/p' "$ziel/bericht.html" | cut -c1-200
taste 4; sleep 1; taste 4; seite optionen 3
taste 4; seite hauptmenue 6
taste 4 4; sleep 3
if adb shell pidof "$paket" > /dev/null; then echo "Hinweis: Prozess nach Beenden noch vorhanden"; else echo "App sauber beendet"; fi

# Ein nachgebildeter Xbox-Controller (Android-Werkzeug "hid"), Belegung wie beim echten ueber Bluetooth.
echo "--- Controller"
adb shell monkey -p "$paket" -c android.intent.category.LEANBACK_LAUNCHER 1 > /dev/null; warte_auf APP-BEREIT 3 90
python3 werkzeuge/controller_nachbilden.py > "$ziel/controller.json"
adb push "$ziel/controller.json" /data/local/tmp/c.json > /dev/null
taste 20 20 20 20 23; seite optionen 4
# Umsehen mit der Brille: Hier gibt es keine, aber Suchen und Beenden muessen gehen.
taste 20 20 20 20 20 20 22; foto 31_umsehen 4; laeuft Umsehen; taste 22
# Beim Anschliessen der Brille ruft Android kurz eine leere Seite auf. Danach muss das Spiel gleich wieder vorn sein, das zeigen die Tasten.
# Ohne "-W": Das wartet auf ein gezeichnetes Bild, und das gibt es hier nie.
timeout 20 adb shell am start -n "$paket/de.weltraumspiel.geraet.BrilleActivity"
sleep 5; laeuft "Brille angeschlossen"
adb logcat -d | grep "BrilleActivity" | tail -5 | cut -c1-200 || true
timeout 20 adb shell dumpsys activity activities > "$ziel/activities.txt"
grep "ResumedActivity" "$ziel/activities.txt" | grep "$paket" | grep -v BrilleActivity || { echo "FEHLER: Das Spiel ist nach dem Anschliessen der Brille nicht wieder vorn"; grep "ResumedActivity" "$ziel/activities.txt"; exit 1; }
taste 20 20 20 20 20 20 23; warte_auf BLATT-CONTROLLER 1 20
timeout 90 adb shell "hid /data/local/tmp/c.json" > "$ziel/hid.txt" 2>&1 &
hid_nr=$!
sleep 8; adb shell dumpsys input > "$ziel/eingabe.txt"
adb logcat -d -s godot:V | grep -c CONTROLLER || true
foto 30_controller 7
wait "$hid_nr" || true
echo "hid: $(head -c 600 "$ziel/hid.txt")"
grep -m1 -A14 "Xbox Wireless" "$ziel/eingabe.txt" || true
adb shell "id; getenforce; ls -lZ /dev/uhid; cat /system/bin/hid" 2>&1 | head -20 || true
adb logcat -d | grep -iE "uhid|HidCommand|hid-|avc.*hid|com.android.commands.hid" | tail -15 | cut -c1-250 || true
# Zweiter Weg: Android selbst schickt Stick-Bewegungen (nur linker Stick) und Knoepfe.
adb shell input joystick swipe 0 0 1 0 1500; adb shell input joystick swipe 1 0 0 -1 1500
adb shell input gamepad keyevent 103; adb shell input gamepad keyevent 96; sleep 1
adb logcat -d -s godot:V | grep -oE "CONTROLLER.*" || echo "keine Controller-Meldung"
kam_an() { for m in "$@"; do adb logcat -d -s godot:V | grep CONTROLLER | grep -F " $m" > /dev/null || { echo "FEHLER: Controller, $m kam nicht an"; exit 1; }; done; }
kam_an linksx+ linksy+
if grep -q "Xbox Wireless" "$ziel/eingabe.txt"; then
	kam_an linksy- rechtsx+ rechtsy+ LT RT RB LB A hoch
	echo "Controller vollstaendig angekommen"
else
	echo "Hinweis: Der Emulator kann keinen Controller nachbilden. Geprueft ist nur der linke Stick."
fi
adb shell am force-stop "$paket"

protokoll_pruefen() {
	adb logcat -d > "$ziel/$1"
	echo "--- Meldungen der App:"
	grep -E " godot|Godot" "$ziel/$1" | grep -E " [EW] " | sort -u -k6 | head -40 || true
	if grep -E "FATAL EXCEPTION|SCRIPT ERROR|Fatal signal|linking failed|compilation failed|unable to bind shader" "$ziel/$1"; then echo "FEHLER im Protokoll"; exit 1; fi
}
protokoll_pruefen logcat1.txt

# Update, erst die echte Suche bei GitHub. Diese Fassung ist neuer als das letzte Release.
# Der Rechner teilt sich seine Adresse mit vielen anderen, darum gilt auch "zu viele Anfragen" als Antwort.
echo "--- Update"
code() { adb shell dumpsys package "$paket" | grep -oE "versionCode=[0-9]+" | head -1 | cut -d= -f2; }
starten() { adb shell monkey -p "$paket" -c android.intent.category.LEANBACK_LAUNCHER 1 > /dev/null; }
starten; warte_auf APP-BEREIT 4 90
taste 20 20 20 20 23; seite optionen 5; taste 19 19 23
# Fehlt dem Testrechner kurz das Netz, sucht OK noch einmal, wie auf dem Geraet. Spaetestens danach muss es klappen.
for i in 1 2 3; do
	warte_auf "UPDATE-AKTUELL\|UPDATE-FEHLER" "$i" 90
	adb logcat -d -s godot:V | grep -q "UPDATE-AKTUELL\|UPDATE-FEHLER Zu viele" && break
	echo "Hinweis: Update-Suche $i ohne Netz"; sleep 20; taste 23
done
warte_auf "UPDATE-AKTUELL\|UPDATE-FEHLER Zu viele" 1 1; foto 18_aktuell 1

# Dann eine absichtlich veraltete Fassung, die statt GitHub diesen Rechner fragt (10.0.2.2). Sie laedt zuerst das echte
# Release von GitHub. Das enthaelt nur Bibliotheken fuer ARM, der Emulator braucht x86. Zum Installieren bietet der
# Rechner ihr darum danach die neue Emulator-APK an.
netz=$(mktemp -d)
cp "$apk" "$netz/neu.apk"
curl -fsSL -H "Authorization: Bearer $GH_TOKEN" "https://api.github.com/repos/$GITHUB_REPOSITORY/releases/latest" > "$netz/neueste.json"
python3 -m http.server 8099 --directory "$netz" > "$ziel/server.log" 2>&1 &
# Drueckt den Bestaetigen-Knopf in Androids Dialog.
knopf() {
	for _ in $(seq 12); do
		adb shell uiautomator dump /sdcard/f.xml > /dev/null 2>&1 || true
		ort=$(adb shell cat /sdcard/f.xml 2>/dev/null | python3 -c '
import re, sys
for k in re.findall(r"<node [^>]*>", sys.stdin.read()):
    if "android:id/button1" in k and "enabled=\"true\"" in k:
        a = [int(z) for z in re.search(r"bounds=\"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", k).groups()]
        print("OK-Taste" if "focused=\"true\"" in k else "%d %d" % ((a[0] + a[2]) // 2, (a[1] + a[3]) // 2))
        break')
		# Moeglichst mit der OK-Taste wie auf der Fernbedienung. Tippen nur, wenn der Knopf nicht angewaehlt ist.
		if [ "$ort" = OK-Taste ]; then echo "Knopf angewaehlt"; taste 23; return 0; fi
		if [ -n "$ort" ]; then echo "Knopf bei $ort"; adb shell input tap $ort; return 0; fi
		sleep 2
	done
	echo "Kein Knopf gefunden:"
	adb shell cat /sdcard/f.xml | head -c 4000; adb logcat -d | grep -iE "PackageInstaller|InstallStart|ActivityTaskManager" | tail -30
	return 1
}
adb uninstall "$paket" > /dev/null
adb install "$veraltet"
adb logcat -c
starten; warte_auf APP-BEREIT 1 90
taste 20 20 20 20 23; seite optionen; taste 19 19; foto 19_optionen 2; taste 23
warte_auf UPDATE-GEFUNDEN 1 60; foto 20_gefunden 1
taste 23; foto 21_laedt 6; warte_auf UPDATE-BEREIT 1 600; foto 22_bereit 1
python3 - "$apk" "$neue_version" > "$netz/neueste.json" <<'PY'
import hashlib, json, sys
b = open(sys.argv[1], "rb").read()
print(json.dumps({"tag_name": "v" + sys.argv[2], "assets": [{"name": "Weltraumspiel.apk", "size": len(b),
    "digest": "sha256:" + hashlib.sha256(b).hexdigest(), "browser_download_url": "http://10.0.2.2:8099/neu.apk"}]}))
PY
taste 4; seite optionen 2; taste 23; warte_auf UPDATE-GEFUNDEN 2 60; taste 23; warte_auf UPDATE-BEREIT 2 600
# Ohne Erlaubnis fragt Android nach und fuehrt in seine Einstellungen.
sterben() { adb logcat -d -b main,system,crash,events | grep -E "Fatal signal|FATAL|am_kill|am_proc_died|am_crash|Killing|lowmemorykiller|lmkd" | grep -E "$paket|signal|FATAL" | cut -c1-220 | tail -"${1:-8}" || true; }
taste 23; foto 23_erlaubnis 6; echo "App nach dem Dialog: $(adb shell pidof "$paket" || echo beendet)"; sterben
if knopf; then
	sleep 4
	recht() { adb shell appops get "$paket" REQUEST_INSTALL_PACKAGES; }
	for _ in 1 2 3; do taste 23; sleep 3; if recht | grep -q allow; then break; fi; done
	foto 24_einstellung 1; echo "Recht: $(recht)"
	taste 4; foto 25_nach_erlaubnis 6
fi
# Hier abbrechen, wie jemand, bei dem sich das Spiel dabei geschlossen hat. Die geladene Datei muss noch da sein.
adb shell input keyevent 3; adb shell am force-stop "$paket"; sleep 2
starten; warte_auf APP-BEREIT 2 90
taste 20 20 20 20 23; seite optionen 3; taste 19 19 23; warte_auf UPDATE-BEREIT 3 60
echo "Vorher: Version $(code)"
taste 23; foto 26_dialog 6; knopf || { foto 98_dialog_fehlt 0; echo "FEHLER: Androids Dialog kam nicht"; exit 1; }
foto 28_installiert 12
for _ in $(seq 30); do [ "$(code)" != 1 ] && break; sleep 2; done
echo "Nachher: Version $(code)"
[ "$(code)" != 1 ] || { echo "FEHLER: Update wurde nicht installiert"; exit 1; }
starten; warte_auf APP-BEREIT 3 90; laeuft "Start nach dem Update"
taste 20 20 20 20 23; seite optionen 4; foto 29_neu 1
protokoll_pruefen logcat.txt
echo "EMULATORTEST BESTANDEN"
