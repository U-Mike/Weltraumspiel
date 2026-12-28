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
# Pruefsumme der verschluesselten Datei. Sie verraet nichts ueber den Schluessel.
soll=35fcf6aea92fc0f5325ae7a683836423327acc1d5d85b1f55e60c91f66658fa3
if [ "$(sha256sum < "$ziel" | cut -d' ' -f1)" = "$soll" ]; then
	echo "Teil nach dem Doppelpunkt: unveraendert"
else
	echo "Teil nach dem Doppelpunkt: VERAENDERT"
fi
oeffnen() { keytool -list -keystore "$ziel" -storepass "$1" -alias weltraumspiel > /dev/null 2>&1; }
if ! oeffnen "$passwort"; then
	# Handy-Tastaturen aendern gern die Schreibweise des ersten Buchstabens.
	rest="${passwort:1}"
	erster="${passwort:0:1}"
	if [ "$erster" = "${erster,}" ]; then anders="${erster^}$rest"; else anders="${erster,}$rest"; fi
	if [ -n "${GITHUB_ACTIONS:-}" ]; then echo "::add-mask::$anders"; fi
	oeffnen "$anders" || fehler "Das Passwort vor dem Doppelpunkt passt nicht zur Schluesseldatei."
	echo "Gross-/Kleinschreibung des ersten Buchstabens korrigiert."
	passwort="$anders"
fi
printf %s "$passwort" > "$ziel.passwort"
echo "Signaturschluessel in Ordnung."
