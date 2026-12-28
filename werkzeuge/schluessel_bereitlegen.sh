#!/usr/bin/env bash
# Legt den Signaturschluessel aus dem Secret SIGNATURSCHLUESSEL als Datei ab.
# Inhalt des Secrets: PASSWORT:BASE64-DER-P12-DATEI
# Gibt bei Fehlern nur Laengen aus, nie den Inhalt.
# Aufruf: SIGNATURSCHLUESSEL=... schluessel_bereitlegen.sh ZIELDATEI   (schreibt das Passwort nach ZIELDATEI.passwort)
set -euo pipefail
ziel="$1"
fehler() { echo "::error::Signaturschluessel: $1"; exit 1; }

# Nur Zeichen behalten, die im Schluessel vorkommen koennen. Das entfernt Umbrueche, Leer- und Anfuehrungszeichen.
inhalt="$(printf %s "$SIGNATURSCHLUESSEL" | LC_ALL=C tr -cd 'A-Za-z0-9+/=:')"
echo "Laenge des Secrets: ${#inhalt} Zeichen (erwartet: 3508)"
case "$inhalt" in
	*:*) ;;
	*) fehler "Der Doppelpunkt fehlt, also vermutlich der Anfang. Bitte den gesamten Inhalt der Datei einfuegen." ;;
esac
passwort="${inhalt%%:*}"
echo "Laenge vor dem Doppelpunkt: ${#passwort} (erwartet: 43)"
if [ -n "${GITHUB_ACTIONS:-}" ]; then echo "::add-mask::$passwort"; fi
printf %s "${inhalt#*:}" | base64 -d > "$ziel" 2>/dev/null || fehler "Der Inhalt ist unvollstaendig oder veraendert."
if ! meldung="$(keytool -list -keystore "$ziel" -storepass "$passwort" -alias weltraumspiel 2>&1)"; then
	printf '%s\n' "$meldung" | grep -i "keytool error" | sed "s/$passwort/***/g" || true
	fehler "Die Schluesseldatei laesst sich nicht oeffnen."
fi
printf %s "$passwort" > "$ziel.passwort"
echo "Signaturschluessel in Ordnung."
