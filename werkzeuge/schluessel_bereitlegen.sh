#!/usr/bin/env bash
# Legt den Signaturschluessel aus dem Secret SIGNATURSCHLUESSEL als Datei ab.
# Inhalt des Secrets: Base64 von (Passwort, Zeilenumbruch, P12-Datei), ein einziger Block.
# Gibt bei Fehlern nur Laengen und Pruefergebnisse aus, nie den Inhalt.
# Aufruf: SIGNATURSCHLUESSEL=... schluessel_bereitlegen.sh ZIELDATEI   (Passwort landet in ZIELDATEI.passwort)
set -euo pipefail
ziel="$1"
laenge_soll=3524
# Pruefsumme der verschluesselten P12-Datei. Sie verraet nichts ueber den Schluessel.
summe_soll=35fcf6aea92fc0f5325ae7a683836423327acc1d5d85b1f55e60c91f66658fa3
fehler() { echo "::error::Signaturschluessel: $1"; exit 1; }

# Umbrueche, Leer- und Anfuehrungszeichen vom Einfuegen entfernen.
inhalt="$(printf %s "$SIGNATURSCHLUESSEL" | LC_ALL=C tr -cd 'A-Za-z0-9+/=:')"
echo "Laenge des Secrets: ${#inhalt} Zeichen (erwartet: $laenge_soll)"
case "$inhalt" in *:*) fehler "Das ist noch der alte Inhalt. Bitte den Inhalt von Signaturschluessel-neu.txt einfuegen." ;; esac
roh="$(mktemp)"
trap 'rm -f "$roh"' EXIT
printf %s "$inhalt" | base64 -d > "$roh" 2>/dev/null || fehler "Der Inhalt ist unvollstaendig."
passwort="$(LC_ALL=C head -n 1 "$roh" | LC_ALL=C tr -cd 'A-Za-z0-9')"
[ -n "$passwort" ] || fehler "Der Anfang fehlt."
if [ -n "${GITHUB_ACTIONS:-}" ]; then echo "::add-mask::$passwort"; fi
LC_ALL=C tail -n +2 "$roh" > "$ziel"
[ "$(sha256sum < "$ziel" | cut -d' ' -f1)" = "$summe_soll" ] || fehler "Der Inhalt ist unvollstaendig oder veraendert."
keytool -list -keystore "$ziel" -storepass "$passwort" -alias weltraumspiel > /dev/null 2>&1 || fehler "Der Anfang des Inhalts ist veraendert."
printf %s "$passwort" > "$ziel.passwort"
echo "Signaturschluessel in Ordnung."
