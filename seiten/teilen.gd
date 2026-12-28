extends Seite
## Zeigt den Bericht im WLAN an. Der kleine Webserver laeuft nur, solange diese Seite offen ist.

const PORT := 8080
const VORLAGE := """<!DOCTYPE html><html lang="de"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>Weltraumspiel Diagnose</title>
<style>body{font:18px sans-serif;margin:16px;background:#0b1020;color:#eef}
button{font-size:22px;padding:14px 22px;margin:8px 0;width:100%;border:0;border-radius:8px;background:#39c5ff;color:#012}
textarea{width:100%;height:65vh;box-sizing:border-box;font:13px monospace}</style></head><body>
<h2>Diagnose-Ergebnisse</h2><button onclick="k()" id="b">Alles kopieren</button>
<textarea id="t" readonly>@@TEXT@@</textarea>
<script>function k(){var t=document.getElementById("t");t.focus();t.select();t.setSelectionRange(0,t.value.length);
var ok=document.execCommand("copy");document.getElementById("b").textContent=ok?"Kopiert! Jetzt im Chat einfügen":"Bitte den Text von Hand kopieren"}</script>
</body></html>"""

var _server := TCPServer.new()
## Offene Verbindungen: [StreamPeerTCP, empfangener Text, Ablaufzeit in ms]
var _kunden: Array = []
var _adresse: Label
var _status: Label
var _abrufe := 0
var _zeit := 0.0


func start() -> void:
	kopf("Ergebnisse am Handy oder PC", "Diese Seite offen lassen, bis der Text kopiert ist.     Zurück: Menü")
	text("1.  Handy oder PC ins selbe WLAN bringen wie dieses Gerät.\n2.  Dort im Browser genau diese Adresse eingeben:", Vector2(RAND, 180), 44)
	_adresse = text("", Vector2(RAND, 340), 84, GUT)
	text("3.  „Alles kopieren“ drücken und den Text im Chat einfügen.", Vector2(RAND, 520), 44)
	_status = text("", Vector2(RAND, 660), 42, BLASS)
	var fehler := _server.listen(PORT)
	if fehler != OK:
		_status.text = "Der Zugang ließ sich nicht öffnen (%s)." % error_string(fehler)
		_status.add_theme_color_override("font_color", SCHLECHT)
	_adresse_zeigen()


func ende() -> void:
	_server.stop()
	for k: Array in _kunden:
		k[0].disconnect_from_host()
	_kunden.clear()


func _adresse_zeigen() -> void:
	var ip := Geraet.netzadresse()
	_adresse.text = "http://%s:%d" % [ip, PORT] if ip != "" else "Kein WLAN gefunden"
	_adresse.add_theme_color_override("font_color", GUT if ip != "" else SCHLECHT)
	if _server.is_listening():
		_status.text = "Bisher %d mal abgerufen." % _abrufe if _abrufe > 0 else "Warte auf den ersten Aufruf …"
		_status.add_theme_color_override("font_color", GUT if _abrufe > 0 else BLASS)
	haupt.stereo.ui_neu()


func _process(delta: float) -> void:
	_zeit += delta
	if _zeit > 3.0:
		_zeit = 0.0
		_adresse_zeigen()
	while _server.is_connection_available() and _kunden.size() < 8:
		_kunden.append([_server.take_connection(), "", Time.get_ticks_msec() + 5000])
	for k: Array in _kunden.duplicate():
		if _bedienen(k):
			_kunden.erase(k)


## Liefert true, wenn die Verbindung erledigt ist.
func _bedienen(k: Array) -> bool:
	var s: StreamPeerTCP = k[0]
	s.poll()
	if s.get_status() != StreamPeerTCP.STATUS_CONNECTED or Time.get_ticks_msec() > k[2]:
		s.disconnect_from_host()
		return true
	if k[1] == "fertig":
		return false # Kurz offen lassen, damit die Antwort ankommt. Der Browser schliesst selbst.
	var n := s.get_available_bytes()
	if n > 0:
		k[1] += s.get_utf8_string(mini(n, 8192))
	if not k[1].contains("\r\n\r\n"):
		return k[1].length() > 16384
	var ist_seite: bool = k[1].begins_with("GET / ")
	var inhalt := (VORLAGE.replace("@@TEXT@@", Bericht.text(haupt).xml_escape()) if ist_seite else "Nicht gefunden").to_utf8_buffer()
	var antwort := ("HTTP/1.1 %s\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: %d\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n" % [
		"200 OK" if ist_seite else "404 Not Found", inhalt.size()]).to_utf8_buffer()
	antwort.append_array(inhalt)
	s.put_data(antwort)
	if ist_seite:
		_abrufe += 1
		_adresse_zeigen()
	k[1] = "fertig"
	return false
