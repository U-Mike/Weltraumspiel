class_name Neigung
extends RefCounted
## Macht aus Beschleunigung und Drehrate eine Zeigerichtung in Radiant.
##
## Hoch/runter und Kippen misst die Schwerkraft. Nach links oder rechts zeigen aendert an der
## Schwerkraft nichts, das liefert nur die Drehrate um die Senkrechte. Sie wird aufsummiert,
## die langsame Eigendrift des Sensors dabei in Ruhe gelernt und abgezogen.

## x = nach rechts, y = nach oben, gemessen ab der gesetzten Mitte.
var zeigen := Vector2.ZERO
## Kippen im Uhrzeigersinn.
var kippen := 0.0

var _schwer := Vector3.ZERO
var _null := Vector2.ZERO
var _gier := 0.0
var _drift := Vector3.ZERO
var _vorige := Vector3.ZERO
var _ruhe := 0.0
var _mitte_fehlt := true


func mitte_setzen() -> void:
	_mitte_fehlt = true


## w: die Werte von Geraet.sensorwerte().
func schritt(w: PackedFloat32Array, delta: float) -> void:
	var g := Vector3(w[6], w[7], w[8])
	if g.length() < 1.0:
		g = Vector3(w[0], w[1], w[2])
	if g.length() < 1.0 or delta <= 0.0:
		return
	_schwer = g if _schwer == Vector3.ZERO else _schwer.lerp(g, 1.0 - exp(-12.0 * delta))
	var oben := _schwer.normalized()
	var dreh := Vector3(w[3], w[4], w[5])
	# Liegt das Geraet still, ist alles, was der Sensor noch meldet, seine Drift.
	_ruhe = _ruhe + delta if dreh.distance_to(_vorige) < 0.02 and (dreh - _drift).length() < 0.12 else 0.0
	_vorige = dreh
	if _ruhe > 0.3:
		_drift = _drift.lerp(dreh, 1.0 - exp(-3.0 * delta))
	else:
		# Positive Drehrate heisst gegen den Uhrzeigersinn, von oben gesehen also nach links.
		_gier -= (dreh - _drift).dot(oben) * delta
	var lage := Vector2(asin(clampf(oben.x, -1.0, 1.0)), asin(clampf(oben.y, -1.0, 1.0)))
	if _mitte_fehlt:
		_mitte_fehlt = false
		_null = lage
		_gier = 0.0
	zeigen = Vector2(_gier, lage.y - _null.y)
	kippen = -(lage.x - _null.x)
