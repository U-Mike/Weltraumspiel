#!/usr/bin/env bash
# Entpackt Godots Android-Bauvorlage und setzt das eigene Modul "Geraet",
# die Google-TV-Kachel und die TV-Angaben ein.
# Aufruf im Projektordner: werkzeuge/android_vorbereiten.sh PFAD/android_source.zip VERSION
set -euo pipefail
quelle="$1"
version="$2" # z. B. 4.8.stable

rm -rf android
mkdir -p android/build
unzip -q "$quelle" -d android/build
echo "$version" > android/.build_version
touch android/.gdignore android/build/.gdignore
chmod +x android/build/gradlew

cp -r android_modul/java/. android/build/src/main/java/
mkdir -p android/build/src/main/res
cp -r android_modul/res/. android/build/src/main/res/

python3 - android/build/src/main/AndroidManifest.xml <<'PY'
import sys
pfad = sys.argv[1]
s = open(pfad, encoding="utf-8").read()

merkmale = """
    <uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES" />
    <uses-feature android:name="android.software.leanback" android:required="false" />
    <uses-feature android:name="android.hardware.touchscreen" android:required="false" />
    <uses-feature android:name="android.hardware.usb.host" android:required="false" />
    <uses-feature android:name="android.hardware.sensor.accelerometer" android:required="false" />
    <uses-feature android:name="android.hardware.sensor.gyroscope" android:required="false" />

    <application
        android:banner="@drawable/tv_banner"
        android:enableOnBackInvokedCallback="false\""""
modul = """
        <meta-data
            android:name="org.godotengine.plugin.v2.Geraet"
            android:value="de.weltraumspiel.geraet.GeraetPlugin" />
        <provider
            android:name="de.weltraumspiel.geraet.UpdateProvider"
            android:authorities="${applicationId}.update"
            android:exported="false"
            android:grantUriPermissions="true">
            <meta-data
                android:name="android.support.FILE_PROVIDER_PATHS"
                android:resource="@xml/update_pfade" />
        </provider>
        <activity
            android:name="de.weltraumspiel.geraet.BrilleActivity"
            android:excludeFromRecents="true"
            android:exported="true"
            android:noHistory="true"
            android:taskAffinity=""
            android:theme="@android:style/Theme.NoDisplay">
            <intent-filter>
                <action android:name="android.hardware.usb.action.USB_DEVICE_ATTACHED" />
            </intent-filter>
            <meta-data
                android:name="android.hardware.usb.action.USB_DEVICE_ATTACHED"
                android:resource="@xml/brille" />
        </activity>

    </application>"""
for alt, neu in (("\n    <application", merkmale), ("\n    </application>", modul)):
    if s.count(alt) != 1:
        sys.exit("Android-Vorlage hat sich geaendert: %r nicht eindeutig gefunden" % alt)
    s = s.replace(alt, neu)
open(pfad, "w", encoding="utf-8").write(s)
PY
echo "Android-Vorlage bereit."
