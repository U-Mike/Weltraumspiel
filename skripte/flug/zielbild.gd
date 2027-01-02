class_name Zielbild
extends RefCounted
## Bilder und Angaben zu allen Zielen des freien Flugs, fuer die Liste und die beiden Karten.
## Die Bilder nimmt das Spiel selbst auf: werkzeuge/zielbilder.sh. Klein liegen alle zusammen in grafik/ziele.webp, gross einzeln in grafik/ziele/.

const SPALTEN := 12
const KLEIN := Vector2(192, 108)
const HIMMEL := ["merkur", "venus", "erde", "mond", "mars", "guertel", "jupiter", "saturn", "enceladus", "uranus", "neptun", "pluto", "encke", "tschuri", "halley", "sonne", "aussen"]
## Ausgedachte Sterne und ihre Planeten teilen sich je Art ein Bild.
const ARTEN := ["rot", "orange", "gelb", "weiss", "blau", "riese"]
const WELTEN := ["glut", "fels", "wueste", "meer", "mond", "schnee", "eis", "gas"]
## Schwerkraft gegenueber der Erde, Temperatur, so lange dauert dort ein Tag
const ANGABEN := {
	"merkur": ["38 %", "−180 bis 430 Grad", "176 Erdentage"],
	"venus": ["90 %", "460 Grad", "117 Erdentage"],
	"erde": ["100 %", "im Mittel 15 Grad", "24 Stunden"],
	"mond": ["17 %", "−170 bis 120 Grad", "29,5 Erdentage"],
	"mars": ["38 %", "im Mittel −65 Grad", "24,7 Stunden"],
	"guertel": ["3 % auf Ceres", "um −105 Grad", "9 Stunden"],
	"jupiter": ["das 2,5-Fache", "Wolken −110 Grad", "10 Stunden"],
	"saturn": ["107 %", "Wolken −140 Grad", "10,7 Stunden"],
	"enceladus": ["1 %", "um −200 Grad", "33 Stunden"],
	"uranus": ["90 %", "Wolken −195 Grad", "17 Stunden"],
	"neptun": ["114 %", "Wolken −200 Grad", "16 Stunden"],
	"pluto": ["6 %", "um −230 Grad", "6,4 Erdentage"],
	"encke": ["fast keine", "an der Sonne 200 Grad", "11 Stunden"],
	"tschuri": ["fast keine", "um −70 Grad", "12,4 Stunden"],
	"halley": ["fast keine", "draußen −220 Grad", "53 Stunden"],
}

static var _namen: Array[String] = []
static var _nummern := {}


## Alle Bilder in der Reihenfolge, in der sie im kleinen Sammelbild liegen
static func alle() -> Array[String]:
	if _namen.is_empty():
		_namen.assign(HIMMEL + Sterne.STERNE.keys() + Sterne.WUNDER.keys() + Sterne.BEGLEITER.keys() + Sterne.PLANETEN.keys())
		for b: String in Erkundung.BODEN:
			_namen.append("boden_" + b)
		for a: String in ARTEN:
			_namen.append("art_" + a)
		for w: String in WELTEN:
			_namen.append("welt_" + w)
		_namen.append_array(["milchstrasse", "schiff", "umlauf"])
		for i in _namen.size():
			_nummern[_namen[i]] = i
	return _namen


## Bild zu einem Ort. boden: der Blick dort unten, wenn es davon einen gibt.
static func name_fuer(id: String, boden := "") -> String:
	alle()
	if _nummern.has("boden_" + boden):
		return "boden_" + boden
	if Milchstrasse.ist(id):
		var stern := Milchstrasse.sternteil(id)
		if stern == id:
			return "art_" + str(Milchstrasse.zeile(id)[9])
		return "welt_" + str(Sterne.planeten(stern)[id][8])
	return id if _nummern.has(id) else "schiff"


static func pfad(name_: String) -> String:
	return "res://grafik/ziele/%s.webp" % name_


## Ausschnitt im Sammelbild. Ein Punkt Rand bleibt weg, dort mischen sich die Nachbarn hinein.
static func feld(name_: String) -> Rect2:
	alle()
	var nr: int = _nummern.get(name_, 0)
	return Rect2(Vector2(nr % SPALTEN, nr / SPALTEN) * KLEIN + Vector2.ONE, KLEIN - Vector2.ONE * 2.0)


## Was am Bild echt ist und was nicht
static func ehrlich(id: String) -> String:
	if Milchstrasse.ist(id):
		return "Vom Spiel erfunden"
	if Sonnensystem.KOMETEN.has(id) or id == "komet":
		return "So sieht er nahe der Sonne aus. Die Form ist ungefähr" if id != "komet" else "Den Kometen gibt es, die Landschaft ist erfunden"
	if Sterne.PLANETEN.has(id):
		return "Den Planeten gibt es, sein Aussehen ist erfunden"
	if Sterne.wunder(id) == "nebel":
		return "Echtes Teleskopfoto"
	if Sterne.STERNE.has(id) or Sterne.BEGLEITER.has(id):
		return "Den Stern gibt es, das Bild ist gemalt"
	return ""


## Bis zu fuenf Angaben: [Ueberschrift, Wert]
static func angaben(id: String) -> Array[Array]:
	var l: Array[Array] = []
	if ANGABEN.has(id):
		var a: Array = ANGABEN[id]
		l.append(["Durchmesser", _km(2.0 * float(Erkundung.ORTE[id]["koerper"][0][2]))])
		l.append(["Schwerkraft", a[0]])
		l.append(["Temperatur", a[1]])
		l.append(["Ein Tag dauert", a[2]])
		if Sonnensystem.KOMETEN.has(id):
			l.append(["Umlauf", "%s Jahre" % _zahl(float(Sonnensystem.KOMETEN[id][5]) / 365.25)])
		elif Himmel.STUNDEN.has(_koerper(id)):
			l.append(["Drehung im Spiel", "%s, beschleunigt" % _dauer(Himmel.STUNDEN[_koerper(id)])])
	elif id == "aussen":
		l.append(["Größe", "über 100.000 Lichtjahre"])
		l.append(["Sterne", "über 100 Milliarden"])
	elif Sterne.wunder(id) == "nebel":
		l.append(["Größe im Bild", "%s Lichtjahre" % _zahl(2.0 * float(Sterne.WUNDER[id][6]))])
	elif Sterne.wunder(id) == "loch":
		l.append(["Durchmesser", "25 Millionen km"])
		l.append(["Masse", "4 Millionen Sonnen"])
	elif Sterne.ist_stern(id):
		var z: Array = Sterne.BEGLEITER[id] if Sterne.BEGLEITER.has(id) else Sterne.zeile(id)
		var temp := 5772.0 if id == "sonne" else float(z[4] if Sterne.BEGLEITER.has(id) else z[5])
		var radius := float(z[5] if Sterne.BEGLEITER.has(id) else z[6])
		l.append(["Größe", "wie unsere Erde" if radius < 0.02 else ("%s km" % Erkundung.punkte_zahl(1392700) if id == "sonne" else "%s × Sonne" % _zahl(radius))])
		l.append(["Temperatur", "%s Grad" % Erkundung.punkte_zahl(roundi((temp - 273.0) / 100.0) * 100)])
		var n := 8 if id == "sonne" else Sterne.planeten(id).size()
		l.append(["Planeten", "keine bekannt" if n == 0 and not Milchstrasse.ist(id) else ("keine" if n == 0 else str(n))])
	else:
		var p: Array = Sterne.planeten(Sterne.stern_von(id)).get(id, [])
		if not p.is_empty():
			l.append(["Durchmesser", _km(2.0 * float(p[4]))])
			l.append(["Ein Jahr dauert", ("%s Tage" % _zahl(p[3])) if float(p[3]) < 730.0 else "%s Jahre" % _zahl(float(p[3]) / 365.25)])
			l.append(["Abstand zum Stern", "%s Mio. km" % _zahl(float(p[2]) * 149.6)])
			var h := Sterne.stunden(p)
			l.append(["Drehung im Spiel", "keine, wohl immer dieselbe Seite zum Stern" if h == 0.0 else "%s (erfunden)" % _dauer(h)])
	return l


static func _koerper(id: String) -> String:
	return "ceres" if id == "guertel" else id


## So lange dauert eine Drehung im Spiel.
static func _dauer(stunden: float) -> String:
	var minuten := absf(stunden) * 60.0 / Himmel.ZEITRAFFER
	return "%d Minuten" % roundi(minuten) if minuten < 120.0 else "%d Stunden" % roundi(minuten / 60.0)


## Auf zwei Stellen gerundet, mit Komma
static func _zahl(w: float) -> String:
	if w >= 100.0:
		return Erkundung.punkte_zahl(roundi(w))
	if w >= 10.0:
		return str(roundi(w))
	return (("%.1f" if w >= 1.0 else "%.2f") % w).replace(".", ",").trim_suffix(",0")


static func _km(km: float) -> String:
	if km < 20.0:
		return "%d km" % roundi(km)
	return "%s km" % Erkundung.punkte_zahl(roundi(km / 10.0) * 10 if km < 10000.0 else roundi(km / 100.0) * 100)
