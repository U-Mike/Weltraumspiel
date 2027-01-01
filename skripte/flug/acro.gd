class_name Acro
extends RefCounted
## Flugphysik der Racedrohne wie in echt im Acro-Modus: Die Rotoren schieben nur nach oben, aus Sicht der Drohne. Vorwaerts
## geht es, indem man sie kippt. Losgelassene Sticks halten die Lage, nichts richtet sich von allein auf.
## Meter, Sekunden, Erdschwere. Ob es gerade Schwerkraft gibt, steht in den Einstellungen.

const ERDE := 9.81
## Schub bei Vollgas, als Vielfaches des eigenen Gewichts. Bei halbem Gas (Stick in der Mitte) ist es genau das Gewicht.
const SCHUB := 5.0
## So weit schaut die Kamera gegenueber den Rotoren nach oben, wie bei echten Renndrohnen. Beim schnellen Kippen sieht man so noch nach vorn.
const KAMERA := 0.35
## Drehung je Sekunde bei vollem Ausschlag und mittlerer Empfindlichkeit: nicken, drehen, rollen
const DREHUNG := Vector3(6.3, 3.6, 7.4)
## Luftwiderstand: langsam, schnell. Ohne Schwerkraft bremst es staerker, sonst triebe sie ewig weiter.
const LUFT := 0.12
const LUFT_SCHWEBEND := 0.7
const LUFT_SCHNELL := 0.008

var v := Vector3.ZERO
## Gas: 0 = Stick ganz unten, 1 = ganz oben
var drossel := 0.5
var _dreht := Vector3.ZERO


func anhalten() -> void:
	v = Vector3.ZERO
	_dreht = Vector3.ZERO


## Lage der Drohne selbst. lage ist der Blick der Kamera.
static func rumpf(lage: Basis) -> Basis:
	return lage * Basis(Vector3.RIGHT, -KAMERA)


## e: nicken (Nase hoch +), drehen (rechts +), rollen (rechts +), je -1 bis 1
func drehen(lage: Basis, e: Vector3, stark: float, delta: float) -> Basis:
	_dreht = _dreht.lerp(e * DREHUNG * stark, 1.0 - exp(-18.0 * delta))
	var w := Vector3(_dreht.x, -_dreht.y, -_dreht.z) * delta
	if w.length() < 1e-6:
		return lage
	return (rumpf(lage) * Basis(w.normalized(), w.length()) * Basis(Vector3.RIGHT, KAMERA)).orthonormalized()


static func kraft(gas: float) -> float:
	return ERDE * SCHUB * pow(clampf(gas, 0.0, 1.0), log(SCHUB) / log(2.0))


func fliegen(lage: Basis, schwer: bool, delta: float) -> void:
	v += rumpf(lage).y * kraft(drossel) * delta
	if schwer:
		v += Vector3.DOWN * ERDE * delta
	v *= exp(-((LUFT if schwer else LUFT_SCHWEBEND) + LUFT_SCHNELL * v.length()) * delta)


## Prallt an einer Flaeche ab und rutscht darauf aus. Liefert, wie hart es war (Meter je Sekunde).
func aufsetzen(n: Vector3, delta: float) -> float:
	var hinein := -v.dot(n)
	if hinein > 0.0:
		v += n * hinein * (1.3 if hinein > 2.5 else 1.0)
	v -= (v - n * v.dot(n)) * (1.0 - exp(-5.0 * delta))
	if drossel < 0.45 and v.length() < 1.2:
		v = Vector3.ZERO # Liegt still, auch am Hang.
	return maxf(hinein, 0.0)


## Am Boden legt sich die Drohne an den Hang. Liegt sie auf dem Ruecken, dreht sie sich von allein wieder um.
static func anlegen(lage: Basis, n: Vector3, delta: float) -> Basis:
	var oben := rumpf(lage).y
	var achse := oben.cross(n)
	achse = achse.normalized() if achse.length() > 0.01 else lage.z
	return (Basis(achse, oben.angle_to(n) * (1.0 - exp(-5.0 * delta))) * lage).orthonormalized()
