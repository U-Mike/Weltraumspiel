class_name Brille
## Umsehen mit der VITURE-Brille: Der Blick im Flug folgt dem Kopf.
##
## Das Android-Modul liest die Lage der Brille ueber USB (GeraetPlugin.java, Abschnitt Brille). So wie der Kopf beim letzten
## geradeaus() gehalten wurde, ist vorn: links und rechts, oben und unten und auch die Neigung.

const STATUS: Array[String] = ["aus", "keine Brille", "Erlaubnis fehlt", "verbindet", "verbunden", "gestört"]
const VERBUNDEN := 4
## Ohne neue Werte gilt die Brille nach so vielen Sekunden als weg, und der Blick geht weich zurueck nach vorn.
const FRISCH := 0.5

static var _vorn := Quaternion.IDENTITY
static var _lage := Quaternion.IDENTITY
static var _stellen := true
static var _zaehler := -1.0
## Meldet sich die Brille neu an, faengt ihre Richtung von vorn an. Dann wird auch vorn neu gestellt.
static var _anmeldung := -1.0
static var _neu_um := -1000.0
static var _zuletzt := 0.0
static var _anteil := 0.0


## Startet oder beendet das Lesen, passend zur Einstellung.
static func abgleichen() -> void:
	Geraet.brille_lesen(Einstellungen.umsehen)
	_stellen = true


## Wohin der Kopf jetzt schaut, das ist ab sofort vorn.
static func geradeaus() -> void:
	_stellen = true


## Drehung der Kamera gegenueber dem Schiff.
static func blick() -> Basis:
	if not Einstellungen.umsehen and _anteil <= 0.0:
		return Basis.IDENTITY
	var jetzt := Time.get_ticks_msec() / 1000.0
	var w := Geraet.brillenwerte()
	if Einstellungen.umsehen and w[0] == VERBUNDEN and w[1] != _zaehler:
		_zaehler = w[1]
		var q := Quaternion(w[3], w[4], w[5], w[2])
		if absf(q.length() - 1.0) < 0.1:
			_lage = q.normalized()
			if _stellen or w[6] != _anmeldung:
				_stellen = false
				_anmeldung = w[6]
				_vorn = _lage
			_neu_um = jetzt
	_anteil = move_toward(_anteil, 1.0 if Einstellungen.umsehen and jetzt - _neu_um < FRISCH else 0.0, clampf(jetzt - _zuletzt, 0.0, 0.1) * 2.0)
	_zuletzt = jetzt
	return Basis(Quaternion.IDENTITY.slerp(_vorn.inverse() * _lage, _anteil)) if _anteil > 0.0 else Basis.IDENTITY


static func verbunden() -> bool:
	return Geraet.brillenwerte()[0] == VERBUNDEN


static func status() -> String:
	return STATUS[clampi(int(Geraet.brillenwerte()[0]), 0, STATUS.size() - 1)]


static func bericht() -> String:
	var w := Geraet.brillenwerte()
	return "%s, %d Werte, Lage %.3f %.3f %.3f %.3f %s" % [status(), int(w[1]), w[2], w[3], w[4], w[5], "%d-mal angemeldet" % int(w[6])]
