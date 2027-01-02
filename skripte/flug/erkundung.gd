class_name Erkundung
extends Missionsflug
## Freier Flug durch das ganze Sonnensystem und zu anderen Sternen (sterne.gd), ohne Aufgaben: mit Warp von Ort zu Ort, um Planeten und Monde herum,
## hinab auf den Boden oder in die Wolken. Gelandet wird nur, wo es festen Boden gibt.
##
## Alle anderen Planeten sind von ueberall zu sehen, dort wo sie heute wirklich stehen (sonnensystem.gd, wegweiser.gd).
## Ein Ort (ORTE) ist ein Stueck Weltraum mit einem oder mehreren Koerpern. Zu jedem Koerper gehoeren die Ebenen darunter (BODEN).

## Das Schiff ist nach einem Warpflug angekommen.
signal angekommen(id: String)

## HUEPFER: kurzer Warp zwischen zwei Koerpern desselben Himmels, zum Beispiel vom Saturn zum Enceladus.
enum { FLUG, WENDE, SPRUNG, REISE, ANKUNFT, LANDUNG, GELANDET, START, HUEPFER }

## Alle Warpziele von der Sonne nach aussen.
const ZIELE: Array[String] = ["merkur", "venus", "erde", "mond", "mars", "guertel", "jupiter", "saturn", "enceladus", "uranus", "neptun", "pluto", "encke", "tschuri", "halley"]
## koerper: [Name, welcher ("haupt" oder Nummer des Monds im Himmel), echter Radius in km, Ebenen von oben nach unten]
const ORTE := {
	"merkur": {"name": "Merkur", "himmel": "merkur", "musik": "glut", "art": "Fester Boden, Landen möglich",
		"koerper": [["Merkur", "haupt", 2440.0, ["merkur"]]], "fakt": "Am Tag 430 Grad heiß, in der Nacht minus 180. Kein Planet ist näher an der Sonne."},
	"venus": {"name": "Venus", "himmel": "venus", "musik": "glut", "art": "Dichte Wolken, darunter fester Boden",
		"koerper": [["Venus", "haupt", 6052.0, ["venus_wolken", "venus"]]], "fakt": "Die Venus dreht sich so langsam, dass ihr Tag länger dauert als ihr Jahr."},
	"erde": {"name": "Erde", "himmel": "erde", "musik": "orbit", "art": "Fester Boden, Landen möglich",
		"koerper": [["Erde", "haupt", 6371.0, ["erde"]], ["Mond", 0, 1737.0, ["mond"]]], "fakt": "Unser Zuhause. Der einzige Ort, von dem wir wissen, dass es dort Leben gibt."},
	"mond": {"name": "Mond", "himmel": "erde", "musik": "mond", "art": "Fester Boden, Landen möglich",
		"koerper": [["Mond", 0, 1737.0, ["mond"]], ["Erde", "haupt", 6371.0, ["erde"]]], "fakt": "Der einzige fremde Boden, auf dem schon Menschen standen."},
	"mars": {"name": "Mars", "himmel": "mars", "musik": "mars", "art": "Fester Boden, Landen möglich",
		"koerper": [["Mars", "haupt", 3390.0, ["mars"]], ["Phobos", 0, 11.0, ["phobos"]], ["Deimos", 1, 6.2, ["deimos"]]], "fakt": "Hier steht Olympus Mons, ein Vulkan, mehr als doppelt so hoch wie der Mount Everest."},
	"guertel": {"name": "Asteroidengürtel", "himmel": "guertel", "musik": "saturn", "art": "Zwergplanet Ceres, Landen möglich",
		"koerper": [["Ceres", 0, 470.0, ["ceres"]]], "fakt": "Ceres ist der größte Körper im Gürtel. In Wirklichkeit liegen die Asteroiden viel weiter auseinander."},
	"jupiter": {"name": "Jupiter", "himmel": "jupiter", "musik": "jupiter", "art": "Gasriese ohne Boden, Landen nur auf den Monden",
		"koerper": [["Jupiter", "haupt", 69911.0, ["jupiter"]], ["Io", 0, 1822.0, ["io"]], ["Europa", 1, 1561.0, ["europa"]], ["Ganymed", 2, 2634.0, ["ganymed"]], ["Kallisto", 3, 2410.0, ["kallisto"]]],
		"fakt": "Jupiter ist schwerer als alle anderen Planeten zusammen."},
	"saturn": {"name": "Saturn", "himmel": "saturn", "musik": "saturn", "art": "Gasriese ohne Boden, Landen nur auf den Monden",
		"koerper": [["Saturn", "haupt", 58232.0, ["saturn"]], ["Enceladus", 0, 252.0, ["enceladus"]], ["Rhea", 2, 764.0, ["rhea"]], ["Titan", 1, 2575.0, ["titan"]]],
		"fakt": "Die Ringe sind riesig, aber fast überall nur ungefähr zehn Meter dick."},
	"enceladus": {"name": "Enceladus", "himmel": "saturn", "musik": "eis", "art": "Eismond des Saturn, Landen möglich",
		"koerper": [["Enceladus", 0, 252.0, ["enceladus"]], ["Saturn", "haupt", 58232.0, ["saturn"]], ["Rhea", 2, 764.0, ["rhea"]], ["Titan", 1, 2575.0, ["titan"]]],
		"fakt": "Unter dem Eis dieses kleinen Monds liegt ein Ozean aus Salzwasser."},
	"uranus": {"name": "Uranus", "himmel": "uranus", "musik": "eis", "art": "Eisriese ohne Boden, Landen nur auf den Monden",
		"koerper": [["Uranus", "haupt", 25362.0, ["uranus"]], ["Miranda", 0, 236.0, ["miranda"]], ["Ariel", 1, 579.0, ["ariel"]], ["Umbriel", 2, 585.0, ["umbriel"]],
			["Titania", 3, 789.0, ["titania"]], ["Oberon", 4, 761.0, ["oberon"]]], "fakt": "Der Uranus ist umgekippt und rollt auf der Seite um die Sonne."},
	"neptun": {"name": "Neptun", "himmel": "neptun", "musik": "neptun", "art": "Eisriese ohne Boden, Landen nur auf Triton",
		"koerper": [["Neptun", "haupt", 24622.0, ["neptun"]], ["Triton", 0, 1353.0, ["triton"]]], "fakt": "Hier wehen die schnellsten Winde aller Planeten: rund 2000 Kilometer pro Stunde."},
	"pluto": {"name": "Pluto", "himmel": "pluto", "musik": "pluto", "art": "Fester Boden, Landen möglich",
		"koerper": [["Pluto", "haupt", 1188.0, ["pluto"]], ["Charon", 0, 606.0, ["charon"]]], "fakt": "Das helle Herz auf dem Pluto ist eine Ebene aus gefrorenem Stickstoff."},
	"encke": {"name": "Encke", "himmel": "encke", "musik": "eis", "art": "Komet, Landen möglich",
		"koerper": [["Encke", "haupt", 2.4, ["komet"]]], "fakt": "Encke kommt alle 3,3 Jahre an die Sonne, so oft wie kein anderer heller Komet."},
	"tschuri": {"name": "Tschuri", "himmel": "tschuri", "musik": "eis", "art": "Komet 67P, Landen möglich",
		"koerper": [["Tschuri", "haupt", 2.0, ["komet"]]], "fakt": "Tschurjumow-Gerassimenko, kurz Tschuri. Hier landete 2014 die Sonde Philae, zum ersten Mal auf einem Kometen."},
	"halley": {"name": "Halley", "himmel": "halley", "musik": "eis", "art": "Komet, Landen möglich",
		"koerper": [["Halley", "haupt", 5.5, ["komet"]]], "fakt": "Der berühmteste Komet. Er kommt nur alle 75 Jahre in unsere Nähe, zuletzt 1986."},
}
## Was unter dem Weltraum liegt. weich = Wolken ohne Boden. wo: Einflugort. funde: [Netz, x, z, Hoehe ueber Boden, Groesse, Gier, Text]
const BODEN := {
	"merkur": {"himmel": "merkur_boden", "fakt": "Ohne Luft bleibt der Himmel schwarz, auch wenn die Sonne scheint."},
	"venus_wolken": {"himmel": "venus_wolken", "gelaende": "venus", "weich": true, "fakt": "Die Wolken bestehen aus Schwefelsäure. Tauch hinein, dann geht es weiter hinab.",
		"funde": [["ballonstadt", 1240.0, 520.0, 60.0, 1.0, 0.4, "Aphrodite, die schwebende Stadt"]]},
	"venus": {"himmel": "venus_boden", "gelaende": "venusboden", "fakt": "460 Grad, und die Luft drückt wie das Meer in 900 Metern Tiefe."},
	"erde": {"himmel": "erde_boden", "fakt": "Willkommen zu Hause. Such dir einen schönen Platz zum Landen."},
	"mond": {"himmel": "mond_boden", "fakt": "Ohne Wind bleiben die Fußspuren der Astronauten sehr lange erhalten.",
		"funde": [["landestufe", 1300.0, 900.0, 0.0, 1.6, 0.5, "Landestufe einer alten Mondmission"]]},
	"mars": {"himmel": "mars_boden", "fakt": "Der Staub ist voller Eisenoxid, also Rost. Darum ist hier alles rot.",
		"funde": [["rover", 700.0, 900.0, 0.0, 1.6, 0.8, "Ein Rover auf Spurensuche"]], "wo": Vector2(640, 1500)},
	"phobos": {"himmel": "phobos_boden", "fakt": "Phobos ist nur 27 Kilometer lang und kommt dem Mars langsam immer näher."},
	"ceres": {"himmel": "ceres_boden", "fakt": "Ceres ist so klein, dass ein Erwachsener hier nur gut zwei Kilo wiegen würde."},
	"jupiter": {"himmel": "jupiter_wolken", "weich": true, "fakt": "Unter dir liegen Tausende Kilometer Gas. Einen festen Boden gibt es nicht."},
	"io": {"himmel": "io_boden", "fakt": "Nirgendwo gibt es mehr aktive Vulkane als auf Io."},
	"europa": {"himmel": "europa_boden", "fakt": "Unter dem Eis von Europa liegt vermutlich ein tiefer Ozean."},
	"ganymed": {"himmel": "ganymed_boden", "fakt": "Ganymed ist der größte Mond im Sonnensystem, größer noch als der Merkur."},
	"saturn": {"himmel": "saturn_wolken", "weich": true, "fakt": "Saturn ist so leicht, dass er im Wasser schwimmen würde. Landen geht hier nicht."},
	"enceladus": {"himmel": "enceladus_boden", "fakt": "Aus den blauen Spalten schießt Wasser ins All. Du kannst hindurchfliegen.", "fontaenen": true},
	"titan": {"himmel": "titan_boden", "fakt": "Der einzige Mond mit dichter Luft. Im Jahr 2005 ist hier die Sonde Huygens gelandet."},
	"uranus": {"himmel": "uranus_wolken", "weich": true, "fakt": "Methan in der Luft färbt den Uranus blaugrün. Landen kann man hier nicht."},
	"neptun": {"himmel": "neptun_wolken", "weich": true, "fakt": "Tief unten regnet es vielleicht Diamanten. Einen festen Boden gibt es nicht."},
	"pluto": {"himmel": "pluto_boden", "fakt": "Minus 230 Grad. Die Sonne ist von hier aus nur ein sehr heller Stern."},
	"rhea": {"himmel": "rhea_boden", "fakt": "Rhea ist der zweitgrößte Mond des Saturn. Sie besteht fast nur aus hart gefrorenem Eis."},
	"charon": {"himmel": "charon_boden", "fakt": "Charon und Pluto zeigen sich immer dieselbe Seite."},
	"deimos": {"himmel": "deimos_boden", "fakt": "Deimos ist nur 15 Kilometer lang. Wer hier kräftig springt, kommt nie wieder herunter."},
	"kallisto": {"himmel": "kallisto_boden", "fakt": "Kein Boden im Sonnensystem hat mehr Krater. Er ist rund vier Milliarden Jahre alt."},
	"miranda": {"himmel": "miranda_boden", "fakt": "Auf Miranda steht die höchste bekannte Klippe: Verona Rupes, bis zu 20 Kilometer hoch."},
	"ariel": {"himmel": "ariel_boden", "fakt": "Ariel ist der hellste Mond des Uranus. Lange Täler durchziehen sein Eis."},
	"umbriel": {"himmel": "umbriel_boden", "fakt": "Umbriel ist der dunkelste der großen Uranusmonde. Warum, weiß niemand genau."},
	"titania": {"himmel": "titania_boden", "fakt": "Titania ist der größte Mond des Uranus, aber nicht einmal halb so breit wie unser Mond."},
	"oberon": {"himmel": "oberon_boden", "fakt": "Oberon kreist von den großen Monden am weitesten außen um den Uranus."},
	"triton": {"himmel": "triton_boden", "fakt": "Triton umkreist den Neptun verkehrt herum. Aus seinem Eis schießen Fontänen aus Stickstoff."},
	"komet": {"himmel": "komet_boden", "duesen": true, "fakt": "Schwarzer Staub auf Eis. In der Nähe der Sonne verdampft das Eis und reißt den Staub mit. So entsteht der Schweif."},
}

## Der ganze Warp samt Wende und Ankunft: so lang mindestens und hoechstens, dazwischen je nach echter Entfernung.
const WARP_KURZ := 5.0
const WARP_LANG := 15.0
## Weiter als das (in Kilometern) sind zwei Ziele nie voneinander entfernt: 66-mal so weit wie die Erde von der Sonne.
const WARP_WEIT := 66.0 * Sonnensystem.AE
const DAUER_WENDE := 1.7 # Danach kommt im Klang "warp" der Schlag.
const DAUER_SPRUNG := 1.1
const DAUER_ANKUNFT := 2.6
## So nah muss ein Planet am Fadenkreuz sein, damit OK sofort dorthin fliegt (Grad).
const ANVISIERT := 6.5
## Das Tempo haengt nur daran, wie weit der Gas-Stick gedrueckt ist. In der Mitte steht das Schiff. Ganz vorn sind es hoechstens
## 10 Lichtjahre je Sekunde, ganz hinten 1. Nah an einem Himmelskoerper ist das Hoechsttempo kleiner, sonst waere man sofort vorbei.
const GAS_VOR := 10.0
const GAS_ZURUECK := 1.0
## Weiter weg von seinem Stern (Lichtjahre) ist das Schiff zwischen den Sternen. Planeten sind dann nicht mehr zu unterscheiden.
const DRAUSSEN := 0.05
## So weit sind die Monde wirklich von ihrem Planeten weg (Kilometer).
const ABSTAND := {"Mond": 384400.0, "Phobos": 9376.0, "Io": 421700.0, "Europa": 671000.0, "Ganymed": 1070400.0, "Enceladus": 238000.0, "Rhea": 527100.0, "Titan": 1221900.0, "Charon": 19600.0,
	"Deimos": 23463.0, "Kallisto": 1882700.0, "Miranda": 129900.0, "Ariel": 190900.0, "Umbriel": 266000.0, "Titania": 436300.0, "Oberon": 583500.0, "Triton": 354800.0}
const ZU := {"merkur": "zum Merkur", "venus": "zur Venus", "erde": "zur Erde", "mond": "zum Mond", "mars": "zum Mars", "guertel": "zu Ceres", "jupiter": "zum Jupiter",
	"saturn": "zum Saturn", "enceladus": "zum Enceladus", "uranus": "zum Uranus", "neptun": "zum Neptun", "pluto": "zum Pluto", "encke": "zum Kometen Encke", "tschuri": "zum Kometen Tschuri", "halley": "zum Kometen Halley"}
## Wechsel zwischen Weltraum und Boden: dunkel nach so vielen Sekunden, wieder hell ab, fertig
const DUNKEL := 0.55
const HELL := 0.75
const WIEDER_DA := 1.35
## Hoehe ueber dem Gelaende-Nullpunkt, ab der es zurueck in den Weltraum geht.
const DECKE := 400.0
const EINFLUG := 270.0
## Weiter weg vom Hauptkoerper beginnt der Flug zwischen den Planeten (siehe Fernflug).
const LEINE := 5600.0
const RINGDICKE := 26.0
const BILDER := {"erde": ["erde_orbit", "wolken", "mond"], "saturn": ["saturn", "saturnlicht", "enceladus", "rhea"],
	"mars": ["mars", "deimos"], "jupiter": ["jupiter", "io", "europa", "ganymed", "kallisto"], "uranus": ["uranus", "miranda", "ariel", "umbriel", "titania", "oberon"], "neptun": ["neptun", "triton"]}
## So schnell kann die Zeit im Weltraum laufen, als Vielfaches der normalen Zeit im Spiel (1x = 2,4 Minuten je Sekunde). 0 = Echtzeit.
## NORMAL ist die Stufe, mit der jeder Flug beginnt.
const ZEITSTUFEN: Array[int] = [0, 1, 2, 3, 5, 7, 10, 20, 30, 50, 70, 100]
const NORMAL := 1
## Bei 100x vergehen neben der Sonne 4 Tage je Sekunde: Der Merkur braucht 22 Sekunden fuer eine Runde, die Erde anderthalb Minuten.
const BEI_DER_SONNE := 24.0

var phase := FLUG
var platz := "erde"
## Warpziel waehrend der Reise.
var ziel_id := ""
## Koerper am Ort: {name, ort, radius, km, ebenen, platt}
var koerper: Array[Dictionary] = []
## Unter welchem Koerper und auf welcher Ebene das Schiff gerade ist. -1 = im Weltraum.
var unter := 0
var ebene := -1
var besucht: Array[String] = []
var zeitstufe := NORMAL

## Was davon gerade wirkt, weich nachgefuehrt
var _zeitfaktor := Himmel.ZEITRAFFER
## Die Uhr im Spiel als Julianischer Tag, beginnt mit diesem Augenblick. Danach richten sich Erddrehung, Monde und Finsternisse.
var _uhr := 0.0
## Tag und Nacht auf dem Boden: Winkel der Sonne auf ihrer Bahn, jetzt und beim Hinabfliegen
var tageszeit: Tageszeit
var _stand := 0.0
var _stand_ab := 0.0
var _stand_von_oben := false
## Fuer diesen Tag stehen die Planeten da. Folgt der Uhr, wartet aber, solange das Schiff bei normaler Zeit fliegt.
var _tag := 0.0
var _tag_rest := 0.0
## Die naechsten beiden Finsternisse, gesucht ab dem Tag "ab"
var _finster_am := {}
## Der Mond, bei dem das Schiff steht. Es kreist mit ihm, sonst floege er davon. -1 = keiner
var _mit := -1
## Wie weit es schon mitzieht, 0 bis 1. So gibt es beim Wechsel keinen Ruck.
var _mit_anteil := 0.0
var _t := 0.0
var _hin := Vector3.FORWARD
var _lage_von := Basis.IDENTITY
var _ab := Vector3.UP
## Der Stern samt Planeten, bei dem das Schiff gerade ist. Jedes System wird nur einmal gerechnet.
var system: Sonnensystem
var _systeme := {}
## Andere Sterne: Kennung -> Weg dorthin vom Stern dieses Systems aus, in Lichtjahren im Himmelsnetz
var _nachbarn := {}
var _pfeil_ziele: Array[Array] = []
var _pfeil_platz := ""
var _pfeil_rest := 0.0
## Welche davon ihren Namen zeigen, wenn die Nase auf sie zeigt
var _namhafte: Array[String] = []
## Wo das Schiff gegenueber dem Stern dieses Systems steht, in Lichtjahren im Himmelsnetz
var _draussen := Vector3.ZERO
var _unbekannt := ""
var _sternblende := 1.0
var _stern_an := ""
## Das Schiff ist nah bei einem Stern. Dort bleibt der Fernflug an, denn landen kann man nicht.
var am_stern := false
var _heiss_rest := 0.0
## Die Auswahl zeigt gerade die Liste der anderen Sterne.
var sternliste := false
## Stattdessen die Karte der ganzen Milchstrasse
var galaxiekarte := false
## Der Bildschirm "Umlaufbahnen" ist offen: "monde" oder "stern" (umlaufkarte.gd)
var umlauf := ""
var wegweiser: Wegweiser
var _anvisiert := ""
## Gas-Stick, -1 bis 1. Ohne Controller stellt der Temporegler gas_fest ein, in Zehnteln.
var gas_stick := 0.0
var gas_fest := 0
## Was davon gerade wirkt, weich nachgefuehrt
var gas := 0.0
## Welcher Teil des Hoechsttempos gerade geflogen wird, -1 bis 1. Folgt dem Gas traege, damit das Schiff weich ausrollt.
var schwung := 0.0
## Nach einem Warp steht das Schiff. Erst wenn der Stick einmal losgelassen war, wirkt er wieder.
var gas_sperre := false
## Echtes Tempo in diesem Augenblick, in Kilometern je Sekunde
var tempo_echt := 0.0
var _ton_alt := -1.0
## Fernflug: Das Schiff ist zwischen den Planeten. _p ist sein Ort in Kilometern (wie in sonnensystem.gd), _dreh dreht von dort in
## den Raum des Spiels. platz ist der Ort, dessen Himmel gerade gezeigt wird. ort treibt nur noch fuer Staub und Kamera mit.
var fern := false
var _p := PackedFloat64Array([0.0, 0.0, 0.0])
var _fern_von := PackedFloat64Array([0.0, 0.0, 0.0])
var _fern_start := ""
var _fern_weit := 0.0
var _dreh := Basis.IDENTITY
var _koerper_an := true
## Beim Warp aus dem Fernflug heraus: Das Ziel ist schon als Kugel zu sehen und bleibt vor dem Schiff stehen.
var _fern_halt := false
var _warp_weit := ""
## Entfernung zu Beginn des Warps und was davon noch uebrig ist, in Kilometern
var _warp_km := 0.0
var _rest_km := 0.0
## Mehrere Ziele dicht beieinander, zum Beispiel die inneren Planeten von Neptun aus. Dann fragt OK lieber nach.
var _mehrere := false
var _streckung := 1.0
var _striche: MultiMeshInstance3D
var _strich: ShaderMaterial
var _lauf := 0.0
var _blitz_schein: MeshInstance3D
## Was laedt, was da ist und welche Boeden noch aufgebaut werden. Alles bleibt da, damit kein Wechsel haengt.
var _angefragt := {}
var _vorrat := {}
var _zu_bauen: Array[String] = []
var _himmel_lager := {}
var _felder_lager := {}
var _boden_lager := {}
var _aufwaermen_boden: Array[Node3D] = []
## Auf diesen Boden wartet der Wechsel im Dunkeln.
var _warten_auf := ""
var _gewartet := 0.0
## Warp: Dauer von Wende und Reise, Bogen um einen Planeten herum, Lage in Flugrichtung, Ziel am selben Ort
var _dauer_wende := DAUER_WENDE
var _dauer_reise := 1.0
var _bogen := {}
var _fahrt := Basis.IDENTITY
var _fahrt_von := Quaternion.IDENTITY
var _fahrt_bis := Quaternion.IDENTITY
var _ziel_knoten: Node3D
var _ziel_abstand := 0.0
var _winkel := 0.0024
var _tempo_von := 0.0
var _klang_in := -1.0
var _ende := {}
var _abstand_von := 1.0
var _im_ring := false
var _tief_gesagt := false
var _seit_ankunft := 0.0
var _von := Vector3.ZERO
var _lande_ort := Vector3.ZERO
var _lande_lage := Basis.IDENTITY
var _lande_dauer := 1.0
var _fuss := 1.2
var _schau := Vector2(0.6, 0.22)
var _schau_a := 0.0
var _schau_ruht := 0.0
var _gehoert_landung := false
var _start_hoch := 0.0
var _radien := {}
## Sehenswuerdigkeiten: [Knoten, x, z, Hoehe, Text, schon genannt]
var _funde: Array[Array] = []


func _init(keim := 0, stand_ := {}) -> void:
	super(keim, stand_)
	platz = stand_.get("ort", Spielstand.daten().get("frei_ort", "erde"))
	if orts_werte(platz).is_empty():
		platz = "erde"
	_system_setzen(platz)
	_tag = system.tag
	_uhr = _tag


## Alles ueber einen Ort, auch bei anderen Sternen (sterne.gd).
static func orts_werte(id: String) -> Dictionary:
	return ORTE[id] if ORTE.has(id) else Sterne.ort(id)


static func boden_werte(id: String) -> Dictionary:
	return BODEN[id] if BODEN.has(id) else Sterne.boden(id)


func _system_fuer(id: String) -> Sonnensystem:
	var s := Sterne.stern_von(id)
	if not _systeme.has(s):
		_systeme[s] = Sonnensystem.new(-1.0, s)
	if _tag > 0.0 and absf((_systeme[s] as Sonnensystem).tag - _tag) > 0.02:
		_systeme[s].stellen(_tag)
	return _systeme[s]


func _system_setzen(id: String) -> void:
	var neu := _system_fuer(id)
	if neu == system:
		return
	system = neu
	_nachbarn.clear()
	_draussen = Vector3.ZERO
	_unbekannt = ""
	_namhafte.clear()
	for s: String in ["sonne"] + Sterne.alle():
		if s != system.stern:
			_nachbarn[s] = Sterne.platz(s) - Sterne.mitte(system.stern)
	# Weit weg von der Sonne liegen ihre Nachbarn alle in derselben Richtung. Dort tragen nur wenige Ziele Namen.
	if system.stern == "aussen" or (_nachbarn.get("sonne", Vector3.ZERO) as Vector3).length() > 3000.0 and Milchstrasse.ist(system.stern):
		_namhafte.assign(["sonne", "sgra"])
	else:
		_namhafte.assign(_nachbarn.keys())
	if Milchstrasse.ist(system.stern):
		_namhafte.append(Milchstrasse.naechster(system.stern))


## Liegt dieser Ort bei einem anderen Stern?
func _woanders(id: String) -> bool:
	return Sterne.stern_von(id) != system.stern


## Richtung zu einem anderen Stern im Raum des Spiels.
func _sternrichtung(s: String) -> Vector3:
	return _dreh * Sonnensystem.sterne() * _sternweg(s).normalized()


## Vom Schiff zu einem anderen Stern, in Lichtjahren im Himmelsnetz
func _sternweg(s: String) -> Vector3:
	if not _nachbarn.has(s):
		return Sterne.platz(s) - Sterne.mitte(system.stern) - _draussen
	return (_nachbarn[s] as Vector3) - _draussen


func _lj_bis(s: String) -> float:
	return _sternweg(s).length()


func _richtung_zu(id: String) -> Vector3:
	return _sternrichtung(Sterne.stern_von(id)) if _woanders(id) else wegweiser.richtungen[_schild_von(id)]


func _himmel_bauen() -> Himmel:
	return _himmel_neu(orts_werte(platz)["himmel"], platz)


## Jeder Himmel wird nur einmal gebaut und danach nur noch aus- und eingeblendet. id = Ort im Weltraum, leer = Himmel ueber dem Boden.
func _himmel_neu(art: String, id := "") -> Himmel:
	if not _himmel_lager.has(art):
		var h := Himmel.new(art)
		_himmel_lager[art] = h
		if id != "":
			# Hier kommt man auch an die Nachtseiten heran. Ganz schwarz saehe man nicht, dass dort etwas ist.
			for k in h.get_children():
				var m := (k as GeometryInstance3D).material_override as ShaderMaterial if k is GeometryInstance3D else null
				if m != null:
					m.set_shader_parameter("nacht", 0.11)
		if himmel != null:
			h.visible = false
			add_child(h)
			himmel.leuchten() # Ein neuer Himmel stellt sonst schon sein eigenes Licht ein.
	if id != "":
		_himmel_stellen(_himmel_lager[art], id)
	return _himmel_lager[art]


## Sterne und Monde stehen so, wie es die Uhr des Spiels sagt.
func _himmel_stellen(h: Himmel, id: String) -> void:
	var sicht := _system_fuer(id).lage(id, h.sonne) * Sonnensystem.sterne()
	h.festmachen(sicht)
	h.uhr_stellen(_uhr)
	if Sonnensystem.KOMETEN.has(id):
		_komet_stellen(h, id)
	if Himmel.MONDE.has(h.art):
		for k: Array in orts_werte(id)["koerper"]:
			if k[1] is int:
				h.mond_stellen(k[1], Himmel.mondort(h.art, k[1], _uhr, sicht), _uhr, sicht)


func _komet_stellen(h: Himmel, id: String) -> void:
	var s := _system_fuer(id)
	h.komet_stellen(s.sonnenweite(id), s.aktiv(id), Sonnensystem.KOMETEN[id][6], s.lage(id, h.sonne) * s.flugrichtung(id))


func _himmel_fuer(id: String) -> Himmel:
	return _himmel_neu(orts_werte(id)["himmel"], id)


func _felder_bauen() -> Felder:
	return _felder_fuer(platz)


## Brocken gibt es nur, wo es sie wirklich gibt: im Guertel und in den Saturnringen.
func _felder_fuer(id: String) -> Felder:
	return _felder_neu("guertel" if id == "guertel" else ("ringe" if orts_werte(id)["himmel"] == "saturn" else "leer"))


func _felder_neu(art: String) -> Felder:
	if not _felder_lager.has(art):
		var f := Felder.new(_keim, RINGDICKE if art == "ringe" else 0.0, art == "leer")
		_felder_lager[art] = f
		if felder != null:
			f.visible = false
			add_child(f)
	return _felder_lager[art]


func _schauplatz() -> void:
	im_vorspann = false
	vorspann_dauer = 0.0
	tempo = reise
	reparaturen = 99
	(_kreuz.material_override as ShaderMaterial).set_shader_parameter("farbe", Color(0.55, 0.95, 1.0, 0.5))
	_fuss = maxf(0.8 if _rotoren.is_empty() else 0.3, -_rumpf.mesh.get_aabb().position.y + 0.1)
	wegweiser = Wegweiser.new()
	add_child(wegweiser)
	_warp_bauen()
	_shader_vorwaermen()
	# Hinter dem schwarzen Startbild: die Bilder aller Planeten (zusammen nur rund 14 MB) und die Boeden dieses Orts.
	for id: String in ORTE:
		_sofort(_bilder(orts_werte(id)["himmel"]))
	for id: String in system.orte:
		_sofort(_bilder(orts_werte(id)["himmel"]))
	_ankommen(platz)
	_ort_vorladen(platz)
	while not _zu_bauen.is_empty():
		_sofort(_pfade(_zu_bauen[0]))
		_bauen_schritt()
	for k in _aufwaermen_boden:
		_spaeter_dabei(k)
	_aufwaermen_boden.clear()
	_versetzen(ort, _gier, _nick)
	if Sterne.ist_stern(platz):
		_fern_beginnen()


func _warp_bauen() -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 3
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = 320
	for i in 320:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(z.randf(), pow(z.randf(), 0.7), z.randf(), z.randf()))
	_striche = MultiMeshInstance3D.new()
	_striche.multimesh = mm
	_strich = Himmel.material("warp")
	_striche.material_override = _strich
	_striche.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	_striche.visible = false
	add_child(_striche)
	_spaeter_dabei(_striche)
	_blitz_schein = Himmel._koerper(QuadMesh.new(), "schein", {"farbe": Color(0.65, 0.82, 1.0), "kern": 0.10}, Vector3.ZERO, self)
	_blitz_schein.custom_aabb = AABB(-Vector3.ONE, Vector3.ONE * 2.0)
	_blitz_schein.visible = false
	_spaeter_dabei(_blitz_schein)


## Jeden Shader, der spaeter irgendwo vorkommt, schon beim Laden uebersetzen lassen.
func _shader_vorwaermen() -> void:
	for s: String in ["boden", "dom", "tagboden", "tagdom", "planet", "luft", "erde", "mond", "saturn", "saturnringe", "saturnringe_fern", "kartenring", "stern", "nebel", "loch", "galaxie", "galaxiekern", "sterne_loch", "fontaene", "netz", "brocken", "milchstrasse", "sterne"]:
		var k := Himmel._koerper(QuadMesh.new(), s, {}, Vector3.ZERO, self)
		k.visible = false
		_spaeter_dabei(k)


# ---------------------------------------------------------------- Orte

## Wo das Schiff an diesem Ort ankommt: {ort, gier, nick, hin}. hin zeigt genau auf den Hauptkoerper.
func _ankunftslage(id: String, liste: Array[Dictionary]) -> Dictionary:
	var k := liste[0]
	var zu: Vector3 = (k["ort"] as Vector3).normalized()
	var r: float = k["radius"]
	var wo := Vector3.ZERO
	var daneben := 0.0
	if Sterne.wunder(id) != "":
		wo = zu * (-1900.0 if Sterne.wunder(id) == "nebel" else -900.0) # So passt das Ganze ins Bild.
		if id == "aussen":
			wo = (k["ort"] as Vector3) - zu * Milchstrasse.AUSSICHT.length() * Milchstrasse.MASS
	elif orts_werte(id)["himmel"] == "saturn" and r > 1000.0:
		wo = Vector3(0, 560, 260)
	elif r > 1000.0 and Himmel.MONDE.has(orts_werte(id)["himmel"]) and orts_werte(id)["himmel"] != "erde":
		# Etwas von oben oder unten, dann sieht man die Monde kreisen und nicht nur hin und her wandern. Dort stoesst auch keiner an.
		var art: String = orts_werte(id)["himmel"]
		var a := Himmel.mondachse(art, 0, _uhr, _sicht(id))
		var hoch := asin(clampf(-zu.dot(a), -1.0, 1.0))
		var soll := (1.0 if hoch >= 0.0 else -1.0) * maxf(absf(hoch), deg_to_rad(24.0))
		wo = (k["ort"] as Vector3) + ((-zu - a * sin(hoch)).normalized() * cos(soll) + a * sin(soll)) * (k["ort"] as Vector3).length()
	elif k.has("mond"):
		# Beim Mond steht der Planet schraeg dahinter, auf der Seite, von der aus der Mond gut beleuchtet ist.
		var s: Vector3 = Himmel.werte(orts_werte(id)["himmel"]).get("sonne", Himmel.SONNE_SATURN if orts_werte(id)["himmel"] == "saturn" else Himmel.SONNE_ERDE).normalized()
		zu = ((liste[1]["ort"] as Vector3) - (k["ort"] as Vector3)).normalized()
		var quer := (s - zu * s.dot(zu)) * Vector3(1.0, 0.25, 1.0) # Lieber daneben als darueber
		quer -= zu * quer.dot(zu)
		quer = quer.normalized() if quer.length() > 0.05 else zu.cross(Vector3.UP).normalized()
		# Steht der Planet von hier aus vor der Sonne (Vollmond), muss das Schiff weiter herum, sonst saehe man nur die Nachtseite.
		var w := lerpf(30.0, 72.0, smoothstep(-0.2, 1.0, s.dot(zu)))
		var ab := (r * 3.0 + 160.0)
		for versuch: float in [0.0, 12.0, -12.0, 24.0, -24.0]: # Kein anderer Mond soll dort stehen.
			var hin := zu.rotated(zu.cross(-quer).normalized(), deg_to_rad(w + versuch))
			wo = (k["ort"] as Vector3) - hin * ab
			if liste.all(func(m: Dictionary) -> bool: return m == k or _ueber(m, wo) > float(m["radius"]) + 120.0):
				break
		daneben = smoothstep(0.1, 1.0, s.dot(zu)) * 0.22
		if zu.dot(Vector3(-((k["ort"] as Vector3) - wo).z, 0.0, ((k["ort"] as Vector3) - wo).x)) > 0.0:
			daneben = -daneben - 0.48 # Der Planet steht rechts vom Mond, also schaut das Schiff etwas nach rechts.
	elif r <= 1000.0:
		wo = (k["ort"] as Vector3) - zu * (r * 3.0 + 160.0)
	# Der Planet liegt etwas neben der Flugrichtung, so verdeckt ihn das Schiff nicht.
	var rel: Vector3 = (k["ort"] as Vector3) - wo
	return {"ort": wo, "gier": atan2(-rel.x, -rel.z) + 0.24 + daneben, "nick": clampf(asin(rel.normalized().y) + 0.10, -0.6, 0.6), "hin": rel.normalized()}


## Stellt das Schiff an seinen Platz an diesem Ort. Himmel und Brocken stehen schon.
func _ankommen(id: String) -> void:
	_fern_aus()
	am_stern = false
	platz = id
	_system_setzen(id)
	ebene = -1
	gelaende = null
	boden_weich = false
	koerper = _koerper_lesen(id)
	var k := koerper[0]
	var r: float = k["radius"]
	var l := _ankunftslage(id, koerper)
	ort = l["ort"]
	_gier = l["gier"]
	_nick = l["nick"]
	_mit = -1
	_dreh = system.lage(id, himmel.sonne)
	var hier := {}
	if Sterne.ist_stern(id):
		# Bei einem Stern steht das Schiff weit weg von der Mitte.
		_p = _sternort(id).duplicate()
		_ruecken((ort - _hauptkoerper()) * _massstab())
		for n: String in system.fern:
			if n != id:
				hier[n] = _nach(_sternort(n)).normalized()
	wegweiser.aufstellen(id, system, himmel, koerper, hier)
	_im_ring = true
	_brocken_im_ring()
	if orts_werte(id)["himmel"] == "guertel":
		felder.frei_ort = k["ort"]
		felder.frei_radius = r + 90.0
	else:
		felder.frei_ort = ort
		felder.frei_radius = 60.0
	_seit_ankunft = 0.0
	if not id in besucht:
		besucht.append(id)
	if not automatik:
		Spielstand.daten()["frei_ort"] = id
		Spielstand.sichern()


## Dreht das Netz der Sterne so, wie es an diesem Ort zu sehen ist.
func _sicht(id: String) -> Basis:
	var art: String = orts_werte(id)["himmel"]
	var s: Vector3 = Himmel.werte(art).get("sonne", Himmel.SONNE_SATURN if art == "saturn" else Himmel.SONNE_ERDE)
	return _system_fuer(id).lage(id, s.normalized()) * Sonnensystem.sterne()


func _koerper_lesen(id: String) -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	var art: String = orts_werte(id)["himmel"]
	var o: Dictionary = Himmel.werte(art)
	var sicht := _sicht(id)
	for k: Array in orts_werte(id)["koerper"]:
		var d := {"name": k[0], "km": k[2], "ebenen": k[3], "platt": 1.0, "durch": o.get("wunder", "") in ["nebel", "galaxie"]}
		if k[1] is int and Himmel.MONDE.has(art):
			d["mond"] = k[1]
			d["ort"] = Himmel.mondort(art, k[1], _uhr, sicht)
			d["radius"] = Himmel.MONDE[art][k[1]][0]
		elif art == "erde":
			d["ort"] = Himmel.mitte(art)
			d["radius"] = 1650.0
		elif art == "saturn":
			d["ort"] = Himmel.mitte(art)
			d["radius"] = Himmel.SATURN_RADIUS
			d["platt"] = 0.902
		elif k[1] is String:
			d["ort"] = (o["hin"] as Vector3).normalized() * Himmel.ERDE_WEIT
			d["radius"] = o["radius"]
			d["platt"] = o.get("flach", 1.0)
		else:
			var m: Array = o["monde"][k[1]]
			d["ort"] = (m[2] as Vector3).normalized() * float(m[3])
			d["radius"] = m[1]
		liste.append(d)
	return liste


## Hoehe ueber der Oberflaeche eines Koerpers, in Spielmetern.
func _ueber(k: Dictionary, wo: Vector3) -> float:
	var r: Vector3 = wo - (k["ort"] as Vector3)
	r.y /= float(k["platt"])
	return r.length() - float(k["radius"])


## So nah heran beginnt der Sinkflug.
func _eintritt(k: Dictionary) -> float:
	return clampf(float(k["radius"]) * 0.14, 32.0, 200.0)


func naechster() -> int:
	var best := 0
	for i in koerper.size():
		if _ueber(koerper[i], wo()) < _ueber(koerper[best], wo()):
			best = i
	return best


func boden_id() -> String:
	return koerper[unter]["ebenen"][ebene] if ebene >= 0 else ""


func fester_boden() -> bool:
	return ebene >= 0 and not boden_weich


func _felder_tauschen(neu: Felder) -> void:
	if neu != felder:
		felder.zerstoert.disconnect(_zerstoert)
		felder.visible = false
		felder = neu
		felder.zerstoert.connect(_zerstoert)
	felder.visible = true
	felder.position = Vector3.ZERO
	for i in Felder.STUECKE:
		felder.stuecke[i][3] = 0.0
	if felder.orte.size() > 0:
		felder.hoechstens = 60
		felder.neu_aufstellen(ort)
	ziel.clear()
	_schuesse.clear()


func _himmel_tauschen(neu: Himmel) -> void:
	himmel.visible = false
	himmel = neu
	himmel.visible = true
	himmel.leuchten()


# ---------------------------------------------------------------- Vorab laden

## Laedt Bilder und Netze im Hintergrund, damit der Ortswechsel nicht haengt.
func _anfragen(pfade: Array[String]) -> void:
	for p in pfade:
		if not _angefragt.has(p) and not _vorrat.has(p) and ResourceLoader.load_threaded_request(p) == OK:
			_angefragt[p] = true


## Holt fertig Geladenes ab, ohne je darauf zu warten.
func _abholen() -> void:
	for p: String in _angefragt.keys():
		if ResourceLoader.load_threaded_get_status(p) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_vorrat[p] = ResourceLoader.load_threaded_get(p)
			_angefragt.erase(p)


func _sofort(pfade: Array[String]) -> void:
	for p in pfade:
		if not _vorrat.has(p):
			_vorrat[p] = ResourceLoader.load_threaded_get(p) if _angefragt.has(p) else load(p)
			_angefragt.erase(p)


## Alle Bilder und Netze eines Bodens.
func _pfade(boden: String) -> Array[String]:
	var b: Dictionary = boden_werte(boden)
	var g: String = b.get("gelaende", boden)
	var w: Dictionary = Gelaende.werte_fuer(g)
	var p: Array[String] = ["res://netze/gelaende_%s.res" % w.get("netz", g)]
	p.append_array(Gelaende.bilder(g, w, true))
	var himmel_: Dictionary = Himmel.werte(b["himmel"])
	if himmel_.get("system", "sonne") != "sonne" and himmel_.has("dom"): # Nachts sieht man auch durch die Luft die Sterne.
		p.append("res://netze/sterne_%s.res" % Sterne.sternbild(himmel_["system"]))
	for f: Array in b.get("funde", []):
		p.append("res://netze/%s.res" % f[0])
	return p + _bilder(b["himmel"])


## Alle Boeden, die man an diesem Ort erreichen kann.
func _ort_vorladen(id: String) -> void:
	for k: Array in orts_werte(id)["koerper"]:
		for b: String in k[3]:
			if not _boden_lager.has(b) and not b in _zu_bauen:
				_zu_bauen.append(b)
				_anfragen(_pfade(b))


## Baut hoechstens einen Boden je Bild auf. Er bleibt unsichtbar, bis das Schiff dort ankommt.
func _bauen_schritt() -> void:
	for k in _aufwaermen_boden:
		# Was erst im letzten Augenblick fertig wurde, ist jetzt vielleicht schon in Gebrauch und muss sichtbar bleiben.
		k.visible = k == gelaende or k == himmel
	_aufwaermen_boden.clear()
	if _zu_bauen.is_empty():
		return
	var id := _zu_bauen[0]
	for p in _pfade(id):
		if not _vorrat.has(p):
			return
	_zu_bauen.pop_front()
	var b: Dictionary = boden_werte(id)
	var g: String = b.get("gelaende", id)
	var werte := Gelaende.werte_fuer(g)
	var netz := Gelaende.new(g, werte, true)
	add_child(netz)
	var wo: Vector2 = b.get("wo", Vector2(1240, 1500))
	netz.folgen(Vector3(wo.x, 0, wo.y))
	var h := _himmel_neu(b["himmel"])
	var liste := _funde_bauen(b)
	netz.visible = false
	for f in liste:
		f[0].visible = false
	var zeit_ := Tageszeit.new(h, netz, werte.get("netz", g), werte.get("bild", g), liste)
	_boden_lager[id] = {"gelaende": netz, "himmel": h, "funde": liste, "zeit": zeit_}
	_aufwaermen_boden.append(netz)
	_aufwaermen_boden.append(h)
	for f in liste:
		_aufwaermen_boden.append(f[0])


func _bilder(art: String) -> Array[String]:
	var o: Dictionary = Himmel.werte(art)
	var p: Array[String] = []
	for n: String in BILDER.get(art, [o["karte"]] if o.has("karte") else []):
		p.append("res://grafik/%s.%s" % [n, "webp" if n in ["erde_orbit", "wolken"] else "jpg"])
	if o.get("wunder", "") == "galaxie":
		p.append_array(["res://grafik/galaxie.jpg", "res://netze/galaxie_sterne.res"])
	elif o.get("wunder", "") == "nebel":
		p.append(Himmel.bilddatei("nebel_" + o["bild"]))
		p.append("res://netze/nebel_%s.res" % o["bild"])
	elif o.get("wunder", "") == "loch":
		p.append_array(["res://grafik/lichtbahnen.res", "res://grafik/gasscheibe.jpg"])
	if o.get("system", "sonne") != "sonne" and not o.has("dom"):
		p.append("res://netze/sterne_%s.res" % Sterne.sternbild(o["system"]))
	for m: Array in o.get("monde", []):
		if m[0] != "oberflaeche":
			p.append("res://grafik/%s.jpg" % m[0])
	return p


# ---------------------------------------------------------------- Auswahl

## Was man gerade tun kann: [Kennung, Name, Zusatzzeile]
func wahl() -> Array[Array]:
	var w: Array[Array] = []
	if phase == GELANDET:
		w.append(["abheben", "Abheben", "Weiterfliegen über %s" % koerper[unter]["name"]])
	elif phase != FLUG or _wechsel >= 0.0:
		return w
	elif ebene >= 0:
		if fester_boden():
			w.append(["landen", "Landen", "Das Schiff sucht sich selbst einen ebenen Platz"])
		elif ebene + 1 < (koerper[unter]["ebenen"] as Array).size():
			w.append(["tiefer", "Hinab zum Boden", "Durch die Wolken hindurch"])
		w.append(["hinauf", "Zurück in den Weltraum", "Über %s" % koerper[unter]["name"]])
	elif not fern:
		for i in koerper.size():
			var fest: bool = not boden_werte(koerper[i]["ebenen"][-1]).get("weich", false)
			w.append(["hinab:%d" % i, "Hinab:  %s" % koerper[i]["name"], "Fester Boden, Landen möglich" if fest else "Kein fester Boden, nur Flug über den Wolken"])
	if sternliste:
		return _wahl_sterne()
	if system.stern != platz or not am_stern:
		w.append(["warp:" + system.stern, "Warp:  %s" % orts_werte(system.stern)["name"], "%s     %s" % [Sonnensystem.worte(entfernung(system.stern)), orts_werte(system.stern)["art"]]])
	for id in system.ziele:
		if id != platz or fern and not am_stern:
			w.append(["warp:" + id, "Warp:  %s" % orts_werte(id)["name"], "%s     %s" % [system.weit(platz, id) if not fern else Sonnensystem.worte(entfernung(id)), orts_werte(id)["art"]]])
	if system.stern != "sonne":
		w.append(["warp:erde", "Nach Hause:  Erde", _lichtjahre(_lj_bis("sonne"))])
	if not fern and phase == FLUG and ebene < 0 and orts_werte(platz)["himmel"] == "erde":
		for x: Array in [["sonnenfinsternis", "Nächste Sonnenfinsternis", true, "Der Mondschatten zieht über die Erde"], ["mondfinsternis", "Nächste Mondfinsternis", false, "Der Mond taucht in den Schatten der Erde"]]:
			w.append([x[0], x[1], "%s     %s" % [datum(_finsternis_am(x[2]), 7), x[3]]])
	if not fern and phase == FLUG and ebene < 0 and Sonnensystem.KOMETEN.has(platz):
		w.append(["sonnennaehe", "Nächste Sonnennähe", "%s     Dann ist der Schweif am längsten" % datum(Sonnensystem.sonnennaehe(platz, _uhr + 0.5), 7)])
	if ebene >= 0 and tageszeit != null and _sonnentag() != 0.0:
		w.append(["sonnenaufgang", "Sonnenaufgang", "Ein Tag dauert hier %s" % _tageslaenge()])
		w.append(["sonnenuntergang", "Sonnenuntergang", "Ein Tag dauert hier %s" % _tageslaenge()])
	if Eingabe.controller: # Die Karten der Sterne liegen auf RB. B oeffnet hier keine Pause, darum steht sie in dieser Liste.
		w.append(["pause", "Pause und Einstellungen", "Ansicht wechseln, Einstellungen, Flug verlassen"])
	else:
		if not Umlaufkarte.moeglich(self).is_empty():
			w.append(["umlauf", "Umlaufbahnen", "So kreisen sie wirklich"])
		w.append(["sterne", "Sternkarte", "%d echte Sterne, %d Nebel und ein Schwarzes Loch" % [Sterne.STERNE.size(), Sterne.WUNDER.size() - 1]])
		w.append(["milchstrasse", "Karte der Milchstraße", "Hunderttausende Sterne zum Entdecken"])
	return w


func _tageslaenge() -> String:
	var h := absf(_sonnentag())
	return "%d Stunden" % roundi(h) if h < 72.0 else "%d Erdentage" % roundi(h / 24.0)


## Alle anderen Sterne, Nebel und das Schwarze Loch, die naechsten zuerst. Zuletzt der Aussichtspunkt ueber der Milchstrasse.
func _wahl_sterne() -> Array[Array]:
	var w: Array[Array] = []
	for s: String in _nachbarsterne():
		w.append(["warp:" + s, "Warp:  %s" % orts_werte(s)["name"], "%s     %s%s" % [_lichtjahre(_lj_bis(s)), orts_werte(s)["art"], Sterne.planetenzahl(s)]])
	if system.stern != "aussen":
		w.append(["warp:aussen", "Milchstraße von außen", "%s     Blick auf unsere ganze Galaxie" % _lichtjahre(_lj_bis("aussen"))])
	return w


## Dieselbe Reihenfolge wie _wahl_sterne, nur die Kennungen.
func wahl_kennungen() -> Array[String]:
	var l: Array[String] = []
	for x in _wahl_sterne():
		l.append((x[0] as String).trim_prefix("warp:"))
	return l


static func _lichtjahre(lj: float) -> String:
	return Sonnensystem.lichtjahre(lj)


## Aendert sich, sobald eine schon geoeffnete Auswahl nicht mehr passt.
func lage_kurz() -> String:
	return "%s %d %d %d %s %s %s %s %s" % [platz, unter, ebene, phase, _wechsel >= 0.0, fern, sternliste, galaxiekarte, umlauf]


## Welcher Eintrag beim Oeffnen vorgewaehlt ist: was vor der Nase liegt, sonst das naechste Warpziel oder das Naheliegende.
func vorauswahl() -> int:
	var w := wahl()
	if sternliste:
		return maxi(w.find_custom(func(x: Array) -> bool: return x[0] == "warp:" + _stern_an), 0)
	if ebene < 0 and phase == FLUG:
		var n := "warp:" + system.ziele[(system.ziele.find(platz) + 1) % system.ziele.size()] if not system.ziele.is_empty() else ""
		if _anvisiert != "":
			n = "warp:" + _anvisiert
		else:
			var k := _davor()
			if k >= 0 and not fern and _ueber(koerper[k], ort) < 1200.0:
				n = "hinab:%d" % k
		for i in w.size():
			if w[i][0] == n:
				return i
	return 0


## Der Koerper dieses Orts, auf den die Nase zeigt, oder -1.
func _davor() -> int:
	var best := -1
	for i in koerper.size():
		var zu: Vector3 = (koerper[i]["ort"] as Vector3) - wo()
		var w := (-lage.z).angle_to(zu) - asin(clampf(float(koerper[i]["radius"]) / zu.length(), 0.0, 1.0))
		if w < deg_to_rad(4.0) and (best < 0 or zu.length() < wo().distance_to(koerper[best]["ort"])):
			best = i
	return best


## Ziel, auf das die Nase gerade zeigt, oder leer. OK fliegt dann sofort los.
func anvisiert() -> String:
	if phase != FLUG or ebene >= 0 or _wechsel >= 0.0:
		return ""
	if _anvisiert == "" or am_stern and _anvisiert == platz:
		return _stern_an
	return _anvisiert if not _mehrere else ""


func _ziel_suchen() -> void:
	var vorn := -lage.z
	var neu := ""
	if phase == FLUG and ebene < 0 and _wechsel < 0.0:
		var best := deg_to_rad(ANVISIERT)
		var allein := zwischen_sternen()
		for n: String in wegweiser.richtungen:
			if system.stern == "aussen" or allein and n != system.stern:
				continue
			var w := vorn.angle_to(wegweiser.richtungen[n])
			if n == _anvisiert:
				w -= deg_to_rad(1.0) # Nicht staendig zwischen zwei Nachbarn wechseln.
			if n == platz:
				w -= _scheinbar()
			elif n == system.stern:
				w -= wegweiser.sonne_w
			if w < best and (n == platz or _im_weg(wo(), wegweiser.richtungen[n], 1e9) < 0):
				best = w
				neu = n
		for i in koerper.size():
			var id := (koerper[i]["name"] as String).to_lower()
			if fern or not id in ZIELE or id == platz or _ueber(koerper[i], ort) < 700.0:
				continue
			var zu: Vector3 = (koerper[i]["ort"] as Vector3) - ort
			var w := vorn.angle_to(zu) - asin(clampf(float(koerper[i]["radius"]) / zu.length(), 0.0, 1.0))
			if w < best and _im_weg(ort, zu.normalized(), zu.length(), i) < 0:
				best = w
				neu = id
	_anvisiert = neu
	_mehrere = false
	if wegweiser.richtungen.has(neu) and not zwischen_sternen():
		for n: String in wegweiser.richtungen:
			if n != neu and n != system.stern and (wegweiser.richtungen[n] as Vector3).angle_to(wegweiser.richtungen[neu]) < deg_to_rad(2.5):
				_mehrere = true
	if phase == FLUG:
		_stern_suchen()
	wegweiser.markieren(_schild_von(ziel_id) if phase in [WENDE, SPRUNG, REISE] else neu)
	if fern and neu != "" and tempo_echt != 0.0:
		_ort_vorladen(neu) # Unterwegs ist Zeit genug, die Boeden des Ziels zu laden.


## Zeigt die Nase auf keinen Planeten, aber auf einen anderen Stern, dann bekommt der seinen Namen.
func _stern_suchen() -> void:
	var neu := ""
	if _anvisiert == "" and ebene < 0 and _wechsel < 0.0:
		var vorn := (_dreh * Sonnensystem.sterne()).transposed() * -lage.z
		var best := cos(deg_to_rad(4.0))
		if system.stern == "aussen":
			neu = "sonne" # Von aussen soll man immer sehen, wo wir zu Hause sind.
		for s: String in _namhafte if _unbekannt == "" else _namhafte + ([_unbekannt] as Array[String]):
			var c := vorn.dot(_sternweg(s).normalized()) + (0.0006 if s == _stern_an else 0.0)
			if c > best:
				best = c
				neu = s
		for k in (koerper if not Sterne.wunder(platz) in ["nebel", "galaxie"] else [] as Array[Dictionary]): # Hinter einem Planeten oder dicht daneben waere der Name nicht zu lesen.
			var zu: Vector3 = (k["ort"] as Vector3) - wo()
			if neu != "" and zu.angle_to(_sternrichtung(neu)) < asin(clampf(float(k["radius"]) / zu.length(), 0.0, 1.0)) + 0.06:
				neu = ""
	_stern_an = neu
	wegweiser.anderer_stern(neu, _sternrichtung(neu) if neu != "" else Vector3.FORWARD)


## Welcher Koerper in dieser Richtung den Weg versperrt: der groesste, oder -1.
func _im_weg(von: Vector3, hin: Vector3, weit: float, ausser := -1, platz_ := 1.0) -> int:
	var best := -1
	for i in koerper.size():
		if i == ausser or koerper[i].get("durch", false):
			continue
		var zu: Vector3 = (koerper[i]["ort"] as Vector3) - von
		var vor := zu.dot(hin)
		if vor > 0.0 and vor < weit and (zu - hin * vor).length() < float(koerper[i]["radius"]) * platz_ and (best < 0 or koerper[i]["radius"] > koerper[best]["radius"]):
			best = i
	return best


func waehlen(id: String) -> void:
	var t := id.split(":")
	match t[0]:
		"landen": _landung_beginnen()
		"abheben": _start_beginnen()
		"hinauf": _wechseln(_hinauf)
		"tiefer": _hinab(unter, ebene + 1)
		"hinab": _hinab(int(t[1]), 0)
		"sonnenfinsternis", "mondfinsternis": _zur_finsternis(t[0] == "sonnenfinsternis")
		"sonnennaehe": _zur_sonnennaehe()
		"sonnenaufgang", "sonnenuntergang": _zur_sonne(t[0] == "sonnenaufgang")
		"sterne": sternliste = true
		"milchstrasse": galaxiekarte = true
		"umlauf": umlauf = Umlaufkarte.moeglich(self)[0]
		"warp":
			ziel_id = t[1]
			if ebene >= 0:
				_wechseln(func() -> void:
					ebene = 0 # Auch von ganz unten geradewegs in den Weltraum.
					_hinauf()
					_warp_beginnen())
			else:
				_warp_beginnen()


# ---------------------------------------------------------------- Hinab und hinauf

func _hinab(i: int, tiefe: int) -> void:
	if _wechsel >= 0.0 or fern:
		return
	var k := koerper[i]
	if ebene < 0:
		_ab = (ort - (k["ort"] as Vector3)).normalized()
		_stand_von_oben = true
	zeit_normal()
	_warten_auf = k["ebenen"][tiefe]
	if _warten_auf in _zu_bauen: # Vordraengeln: Laedt noch etwas von einem anderen Ort, soll das hier nicht darauf warten.
		_zu_bauen.erase(_warten_auf)
		_zu_bauen.push_front(_warten_auf)
	Klang.effekt("schub", 0.7)
	_wechseln(func() -> void: _unten_ankommen(i, tiefe))


## Bild wird dunkel, der Schauplatz wechselt, Bild wird wieder hell. Anders als in den Missionen zittert dabei nichts, und
## gewartet wird nur im Dunkeln.
func _wechsel_schritt(delta: float) -> void:
	var vorher := _wechsel
	_wechsel += delta
	if vorher < DUNKEL and _wechsel >= DUNKEL:
		if _warten_auf != "" and not _boden_lager.has(_warten_auf):
			_gewartet += delta
			_wechsel = DUNKEL - 0.0001
			if _gewartet > 4.0:
				_sofort(_pfade(_warten_auf))
			if kopf != null:
				kopf.schleier(1.0)
			return
		_warten_auf = ""
		_gewartet = 0.0
		_wechsel_tun.call()
	if kopf != null:
		kopf.schleier(smoothstep(0.0, DUNKEL - 0.03, _wechsel) if _wechsel < DUNKEL else 1.0 - smoothstep(HELL, WIEDER_DA, _wechsel))
	if _wechsel >= WIEDER_DA:
		_wechsel = -1.0


func _unten_ankommen(i: int, tiefe: int) -> void:
	_boden_weg()
	unter = i
	ebene = tiefe
	var id := boden_id()
	var b: Dictionary = boden_werte(id)
	var l: Dictionary = _boden_lager[id]
	wegweiser.ferne(0.0)
	_himmel_tauschen(l["himmel"])
	_felder_tauschen(_felder_neu("leer"))
	_im_ring = false
	gelaende = l["gelaende"]
	gelaende.visible = true
	tageszeit = l["zeit"]
	if _stand_von_oben:
		_stand = _stand_hier()
		_stand_ab = _stand
		_stand_von_oben = false
	_funde = l["funde"]
	if b.get("duesen", false) and system.aktiv(platz) < 0.1:
		_funde = [] # So weit weg von der Sonne verdampft nichts.
	boden_weich = b.get("weich", false)
	var wo: Vector2 = b.get("wo", Vector2(1240, 1500))
	_versetzen(Vector3(wo.x, maxf(EINFLUG, gelaende.gipfel(wo.x, wo.y, 60.0) + 90.0), wo.y), 0.0, -0.16 if gas >= 0.0 else 0.10)
	phase = FLUG
	_tief_gesagt = false
	_licht_stellen()
	print("UNTEN %s" % id)


func _boden_weg() -> void:
	if gelaende != null:
		gelaende.visible = false
		gelaende = null
	tageszeit = null
	boden_weich = false
	for f in _funde:
		f[0].visible = false
	_funde = []


func _hinauf() -> void:
	zeit_normal()
	if ebene > 0:
		# Aus der Tiefe erst wieder ueber die Wolken.
		_unten_ankommen(unter, ebene - 1)
		return
	_boden_weg()
	ebene = -1
	_schau_a = 0.0
	Klang.triebwerk(ton())
	# Unten ist Zeit vergangen: Der Boden hat sich mit seinem Planeten weitergedreht, und die Monde stehen anderswo.
	var gedreht := _stand - _stand_ab
	_tag = _uhr
	system.stellen(_tag)
	_himmel_tauschen(_himmel_fuer(platz))
	_dreh = system.lage(platz, himmel.sonne)
	koerper = _koerper_lesen(platz)
	_ab = _ab.rotated(_drehachse(), gedreht * signf(_sonnentag()))
	var k := koerper[unter]
	wegweiser.ferne(1.0)
	_im_ring = true
	var r: float = k["radius"]
	var wo: Vector3 = (k["ort"] as Vector3) + _ab * (r + _eintritt(k) + maxf(r * 0.22, 60.0))
	# Blick schraeg ueber den Planeten hinweg zu seiner hellen Seite, dann sieht man, wo man gerade war.
	var quer := himmel.sonne - _ab * himmel.sonne.dot(_ab)
	quer = quer.normalized() if quer.length() > 0.1 else _ab.cross(Vector3.UP).normalized()
	var hin := (quer * 0.86 - _ab * 0.50).normalized()
	_versetzen(wo, atan2(-hin.x, -hin.z), clampf(asin(hin.y), -0.9, 0.9))
	_felder_tauschen(_felder_fuer(platz))
	phase = FLUG
	if orts_werte(platz)["himmel"] == "guertel":
		felder.frei_ort = koerper[0]["ort"]
		felder.frei_radius = float(koerper[0]["radius"]) + 90.0
	else:
		felder.frei_ort = wo
		felder.frei_radius = 60.0
	_brocken_im_ring()
	print("OBEN %s" % platz)


func _funde_bauen(b: Dictionary) -> Array[Array]:
	var liste: Array[Array] = []
	for f: Array in b.get("funde", []):
		var k := _netz(f[0], {"oberflaeche": load("res://grafik/oberflaeche.png"), "streulicht": 0.20}, self)
		k.scale = Vector3.ONE * float(f[4])
		k.rotation.y = f[5]
		liste.append([k, f[1], f[2], f[3], f[6], false])
	if b.get("fontaenen", false):
		for i in 5:
			var z := 180.0 + i * 500.0
			var p := TAU * z / 2560.0
			var nr := i % 3
			var x := 427.0 + 853.0 * nr + 70.0 * sin(p + 1.3 * nr) + 34.0 * sin(p * 3.0 + 2.1 * nr) # Mitte der Spalte, wie in enceladus.gd
			var k := _netz("saeule", {"korn": load("res://grafik/oberflaeche.png"), "farbe": Color(0.60, 0.82, 1.0), "staerke": 1.2}, self, "fontaene")
			k.scale = Vector3(46.0, 330.0 + 60.0 * nr, 46.0)
			liste.append([k, x, z, 0.0, "", true])
	if b.get("duesen", false): # Staub und Dampf, die aus dem Kometen schiessen
		for i in 16:
			var k := _netz("saeule", {"korn": load("res://grafik/oberflaeche.png"), "farbe": Color(0.52, 0.56, 0.58), "staerke": 1.3, "fluss": 2.2}, self, "fontaene")
			k.scale = Vector3(30.0 + 12.0 * (i % 3), 360.0 + 70.0 * (i % 4), 30.0 + 12.0 * (i % 3))
			liste.append([k, 250.0 + 640.0 * (i % 4) + 170.0 * sin(i * 2.1), 200.0 + 640.0 * (i / 4) + 150.0 * cos(i * 1.7), -4.0, "", true])
	return liste


## Die Landschaft wiederholt sich, darum stehen die Funde immer am naechsten Abbild ihres Platzes.
func _funde_schritt() -> void:
	var bx := gelaende._nx * Gelaende.RASTER
	var bz := gelaende._nz * Gelaende.RASTER
	for f in _funde:
		var x: float = f[1] + bx * roundf((ort.x - f[1]) / bx)
		var z: float = f[2] + bz * roundf((ort.z - f[2]) / bz)
		var k: Node3D = f[0]
		k.position = Vector3(x, gelaende.hoehe(x, z) + f[3], z)
		if f[5] and f[4] == "": # Fontaenen sinken mit dem Boden hinter den Horizont.
			k.position.y -= gelaende.kruemmung * Vector2(x - ort.x, z - ort.z).length_squared()
		k.visible = Vector2(x - ort.x, z - ort.z).length() < 1000.0
		if not f[5] and k.position.distance_to(ort) < 170.0:
			f[5] = true
			meldung.emit("Entdeckt:  %s" % f[4], "gut")
			Klang.effekt("kristall")
	# Nach sehr langem Geradeausflug wuerden die Zahlen ungenau. Ein Sprung um ganze Landschaften faellt nicht auf.
	if absf(ort.x) > bx * 4.0 or absf(ort.z) > bz * 4.0:
		ort -= Vector3(bx * roundf(ort.x / bx), 0, bz * roundf(ort.z / bz))


# ---------------------------------------------------------------- Umgebung

func _umgebung(delta: float) -> float:
	if ebene >= 0:
		if phase != FLUG:
			if gelaende != null:
				gelaende.folgen(ort)
				_funde_schritt()
			return 0.0
		_funde_schritt()
		if _wechsel < 0.0:
			if ort.y > DECKE and -lage.z.y * (-1.0 if tempo < 0.0 else 1.0) > -0.05:
				Klang.effekt("schub")
				_wechseln(_hinauf)
			elif boden_weich and ort.y < gelaende.hoehe(ort.x, ort.z) + 7.0:
				if not _tief_gesagt and ebene + 1 == (koerper[unter]["ebenen"] as Array).size():
					_tief_gesagt = true
					meldung.emit("Tiefer geht es nicht", "warnung")
		return super(delta)
	if phase != FLUG:
		return 0.0
	if fern:
		_fern_schritt(delta)
		return 0.0
	_brocken_im_ring()
	for i in koerper.size():
		var k := koerper[i]
		if k.has("mond") and zeitstufe > NORMAL and i != _mit:
			continue # Im Zeitraffer saust ein Mond vorbei und schiebt das Schiff nicht vor sich her.
		var h := _ueber(k, ort)
		var rand := _eintritt(k) * 0.98 # Von allein taucht das Schiff nirgends ein, erst nach OK.
		if h < rand:
			ort += (ort - (k["ort"] as Vector3)).normalized() * (rand - h)
	var mitte: Vector3 = _hauptkoerper()
	var weg := ort.distance_to(mitte)
	if orts_werte(platz)["himmel"] == "guertel":
		# Nach aussen hin werden die Brocken weniger, bis keiner mehr da ist.
		felder.hoechstens = 60 if weg < LEINE * 0.8 else 0
	if weg > LEINE and _wechsel < 0.0:
		_fern_beginnen()
	return 0.0


func _haupt() -> Dictionary:
	var g := koerper[0]
	for k in koerper:
		if k["radius"] > g["radius"]:
			g = k
	return g


func _hauptkoerper() -> Vector3:
	return _haupt()["ort"]


## Eisbrocken schweben nur in den Ringen, nicht rund um den Saturn.
func _brocken_im_ring() -> void:
	if orts_werte(platz)["himmel"] != "saturn" or felder.flach <= 0.0:
		return
	var weit := Vector2(ort.x - _hauptkoerper().x, ort.z - _hauptkoerper().z).length() / Himmel.SATURN_RADIUS
	var drin := absf(ort.y) < 330.0 and weit > 1.24 and weit < 2.27
	if drin == _im_ring:
		return
	_im_ring = drin
	felder.visible = drin
	if drin:
		felder.hoechstens = 60
		felder.neu_aufstellen(ort)
	else:
		felder.hoechstens = 0
		felder.neu_aufstellen(Vector3(1e6, 1e6, 1e6))


## Beruehrungen schaden nicht, hier geht es ums Erkunden.
func _zusammenstoss(_r: float) -> void:
	zusammenstoesse += 1
	_ruetteln = 0.8
	Klang.effekt("treffer", 1.0, -6.0)


func _schild_leer() -> void:
	schild = 1.0


# ---------------------------------------------------------------- Fliegen

func _lenken(delta: float) -> void:
	if phase == FLUG:
		super(delta)
		return
	_rate = _rate.lerp(Vector2.ZERO, 1.0 - exp(-4.0 * delta))
	_roll = lerpf(_roll, 0.0, 1.0 - exp(-4.0 * delta))
	_kreis = 0.0


func _werte_nachfuehren(delta: float) -> void:
	# renn sagt nur noch, was hier schnell wirkt: fuer Staub, Kamera und den Flug ueber dem Boden.
	var f := 1.0
	if ebene < 0:
		f = 4.2 if fern and not am_stern else 1.0 + 3.2 * smoothstep(120.0, 1500.0, _ueber(koerper[naechster()], wo()))
	var davor := renn
	renn = TEMPO_BOOST * float(schiff["tempo"]) * f
	if davor > 0.0 and absf(renn - davor) < davor:
		renn = lerpf(davor, renn, 1.0 - exp(-6.0 * delta))
	reise = TEMPO * float(schiff["tempo"])
	if absf(gas_stick) < 0.02:
		gas_sperre = false
	var soll := gas_fest / 10.0 if gas_stick == 0.0 or gas_sperre else gas_stick
	if boost_wunsch and not gas_sperre:
		soll = 1.0
	if phase != FLUG:
		soll = 0.0
	gas = lerpf(gas, soll, 1.0 - exp(-5.0 * delta))
	if absf(gas - soll) < 0.004:
		gas = soll
	if absf(gas) > 0.85 and not _boost_an and phase == FLUG:
		Klang.effekt("schub")
	_boost_an = absf(gas) > (0.75 if _boost_an else 0.85)
	var kraft := signf(gas) * gas * gas
	# Langsamer werden dauert so lange, wie die Drohne zum Zurueckkippen braucht (_darstellen in flugwelt.gd).
	var bremst := kraft * schwung < 0.0 or absf(kraft) < absf(schwung)
	schwung = lerpf(schwung, kraft, 1.0 - exp(-(2.8 if bremst else 6.0) * delta))
	if absf(schwung - kraft) < 0.0005:
		schwung = kraft
	if phase != FLUG:
		schwung = 0.0
		tempo = 0.0
		tempo_echt = 0.0
	elif ebene >= 0:
		tempo = schwung * renn * (1.5 if schwung > 0.0 else 0.6)
		tempo_echt = tempo / 1000.0
	elif fern:
		tempo = schwung * renn # Das echte Tempo rechnet _fern_schritt aus.
	else:
		tempo = schwung * _hoechst_nah(-lage.z * signf(schwung)) * (1.0 if schwung > 0.0 else 0.5)
		tempo_echt = tempo * _massstab()
	if absf(ton() - _ton_alt) > 0.04 and phase == FLUG:
		_ton_alt = ton()
		Klang.triebwerk(_ton_alt)
	boost = 1.0
	schild = 1.0
	_seit_treffer += delta


## So viele Spielmeter je Sekunde sind in dieser Hoehe ueber einem Himmelskoerper erlaubt. Mit jeder Sekunde Vollgas vervielfacht
## sich der Abstand, darum kommt man schnell hinaus und beim Naehern von allein sanft zum Stehen.
static func _erlaubt(h: float) -> float:
	h = maxf(h, 0.0)
	return 40.0 + h * (0.6 + 1.4 * smoothstep(0.0, 1.0, log(maxf(h, 2e3) / 2e3) / log(1000.0)) + 2.0 * smoothstep(0.0, 1.0, log(maxf(h, 2e6) / 2e6) / log(1000.0)))


## Hoechsttempo in Spielmetern je Sekunde rund um einen Planeten, in Richtung hin.
func _hoechst_nah(hin: Vector3) -> float:
	var v := INF
	for k in koerper:
		var h := _ueber(k, ort)
		var g := _erlaubt(h)
		var c := ((k["ort"] as Vector3) - ort).normalized().dot(hin)
		if c > 0.05:
			g = minf(g, maxf(h - _eintritt(k), 0.0) * 1.2 / c)
		v = minf(v, g)
	if _im_ring and orts_werte(platz)["himmel"] == "saturn" and absf(ort.y) < 120.0 or orts_werte(platz)["himmel"] == "guertel" and felder.hoechstens > 0:
		v = minf(v, TEMPO_BOOST * 1.8) # Zwischen Brocken braucht es Zeit zum Ausweichen.
	return v


## Dasselbe weiter draussen, in Kilometern je Sekunde.
func _hoechst_fern(vor: bool) -> float:
	var v := (GAS_VOR if vor else GAS_ZURUECK) * Sterne.LJ_KM
	if system.stern == "aussen":
		v = INF # Hier passt die ganze Milchstrasse ins Bild. Mit 10 Lichtjahren je Sekunde braeuchte man zwei Stunden hinein.
	for id: String in system.orte:
		if Sonnensystem.MONDE.has(id):
			continue
		v = minf(v, _hoechst_bei(id, _strecke(_p, _sternort(id))) * (1.0 if vor else 0.5))
	if _stern_an != "" and vor:
		v = minf(v, _hoechst_bei(_stern_an, _lj_bis(_stern_an) * Sterne.LJ_KM))
	return v


func _hoechst_bei(id: String, d: float) -> float:
	var r := _radius_km(id)
	var m := r / _radius_spiel(id)
	if Sterne.wunder(id) in ["nebel", "galaxie"]:
		return m * (260.0 + 0.6 * maxf(d - r, 0.0) / m)
	# Vor Sternen haelt das Schiff schon weiter draussen an, siehe _fern_schritt.
	return m * _erlaubt((d - r * (1.35 if Sterne.ist_stern(id) else 1.0)) / m)


## Eine Stufe mehr (1) oder weniger (-1) Gas, nur ohne Controller. false: es geht nicht weiter.
func tempo_stufe(r: int) -> bool:
	var neu := clampi(gas_fest + r, -10, 10)
	if neu == gas_fest:
		return false
	gas_fest = neu
	return true


## Ohne Gas bleibt das Schiff stehen, auch wenn der Stick noch nach vorn zeigt.
func anhalten() -> void:
	gas_fest = 0
	gas = 0.0
	schwung = 0.0
	gas_sperre = true
	tempo = 0.0
	tempo_echt = 0.0


## Zahl mit Punkten, zum Beispiel 1.250.000
static func punkte_zahl(n: int) -> String:
	var t := str(absi(n))
	var i := t.length() - 3
	while i > 0:
		t = t.insert(i, ".")
		i -= 3
	return ("\u2212" if n < 0 else "") + t


## Wie viel Gas der Temporegler gibt (ohne Controller).
func tempo_text() -> String:
	return "Halt" if gas_fest == 0 else "%s  %d %%" % ["Rückwärts" if gas_fest < 0 else "Vorwärts", absi(gas_fest) * 10]


## Das Tempo in diesem Augenblick.
func tempo_jetzt() -> String:
	if phase in [WENDE, SPRUNG, REISE, ANKUNFT, HUEPFER]:
		return "Warp 9"
	return tempo_worte(tempo_echt)


## Gerundet, in Kilometern oder Lichtjahren je Sekunde
static func tempo_worte(v: float) -> String:
	var minus := "\u2212" if v < 0.0 else ""
	v = absf(v)
	var lj := v / Sterne.LJ_KM
	if lj >= 100.0:
		return "%s%s Lichtjahre/s" % [minus, punkte_zahl(_zwei(lj))]
	if lj >= 0.01:
		return minus + ("%.2f Lichtjahre/s" % lj if lj < 0.995 else ("%.1f Lichtjahre/s" % lj if lj < 9.95 else "%d Lichtjahre/s" % roundi(lj))).replace(".", ",")
	if v < 0.005:
		return "0 km/s"
	for x: Array in [[1e9, "Mrd. "], [1e6, "Mio. "]]:
		if v >= x[0] * 0.995:
			v /= x[0]
			return minus + (("%.1f" % v).replace(".", ",") if v < 9.95 else punkte_zahl(_zwei(v))) + " %skm/s" % x[1]
	return minus + (("%.2f" % v).replace(".", ",") if v < 0.995 else (("%.1f" % v).replace(".", ",") if v < 9.95 else punkte_zahl(_zwei(v)))) + " km/s"


## Auf zwei Ziffern gerundet
static func _zwei(w: float) -> int:
	var stufe := 1
	while w / stufe >= 100.0:
		stufe *= 10
	return roundi(w / stufe) * stufe


func ton() -> float:
	return 0.35 + 1.75 * absf(gas)


func _antrieb() -> float:
	return absf(gas) * 1.9 - 0.4 if gas != 0.0 else -0.5


func _vortrieb() -> float:
	return gas if phase == FLUG else (0.8 if phase in [REISE, SPRUNG, HUEPFER] else 0.0)


func _rotorlauf() -> float:
	return 0.0 if phase == GELANDET else 1.0


## Der Laser feuert hier nie von allein, nur mit RT am Controller.
func _schiessen(delta: float) -> void:
	_feuer = maxf(0.0, _feuer - delta)


func schuss_von_hand() -> void:
	if phase == FLUG:
		super()


func _automatik() -> void:
	var wohin: Variant = umweg
	eingabe = Vector2.ZERO
	boost_wunsch = false
	if wohin != null:
		var r: Vector3 = lage.inverse() * ((wohin as Vector3) - ort)
		eingabe = Vector2(clampf(r.x / maxf(-r.z, 1.0) * 6.0, -1.0, 1.0), 0.0) if absf(r.x) > absf(r.y) else Vector2(0.0, clampf(r.y / maxf(-r.z, 1.0) * 6.0, -1.0, 1.0))


func zielort() -> Variant:
	return null


# ---------------------------------------------------------------- Ablauf

func _ablauf(delta: float) -> void:
	_t += delta
	_seit_ankunft += delta
	_abholen()
	_bauen_schritt()
	if _klang_in >= 0.0:
		_klang_in -= delta
		if _klang_in < 0.0:
			Klang.effekt("warp")
	match phase:
		WENDE: _wende_schritt(delta)
		SPRUNG: _sprung_schritt(delta)
		REISE: _reise_schritt(delta)
		ANKUNFT: _ankunft_schritt(delta)
		HUEPFER: _huepfer_schritt(delta)
		LANDUNG: _landung_schritt()
		GELANDET: _gelandet_schritt(delta)
		START: _start_schritt(delta)
	if _wechsel >= 0.0:
		_wechsel_schritt(delta)
	_zeit_schritt(delta)
	_ziel_suchen()


# ---------------------------------------------------------------- Zeit

## Kann man gerade an der Zeit drehen? Im Warp, beim Landen und beim Abheben laeuft sie immer normal.
func zeit_frei() -> bool:
	return phase in [FLUG, GELANDET] and _wechsel < 0.0


## 1 = eine Stufe schneller, -1 = langsamer. false: es geht nicht weiter.
func zeit_schalten(r: int) -> bool:
	var neu := clampi(zeitstufe + r, 0, ZEITSTUFEN.size() - 1)
	if neu == zeitstufe or not zeit_frei():
		return false
	zeitstufe = neu
	return true


## Wie viel von der Sonne zu sehen ist. Hinter einem Planeten oder Mond blendet sie nicht.
func sonne_frei() -> float:
	if ebene >= 0 and tageszeit != null:
		return tageszeit.blendet
	if fern:
		return 1.0
	var frei := 1.0
	for k in koerper:
		var zu: Vector3 = (k["ort"] as Vector3) - ort
		var w := asin(clampf(float(k["radius"]) / zu.length(), 0.0, 1.0))
		frei = minf(frei, smoothstep(w - 0.012, w + 0.025, zu.angle_to(himmel.sonne)))
	return frei


func zeit_normal() -> void:
	zeitstufe = NORMAL


## Spielsekunden je Sekunde in der eingestellten Stufe
func zeit_soll() -> float:
	if ebene >= 0: # Auf dem Mond dauert ein Tag vier Wochen. Ab 2x vergeht er dort so schnell wie auf der Erde.
		return (ZEITSTUFEN[zeitstufe] * Himmel.ZEITRAFFER * (maxf(absf(_sonnentag()) / 24.0, 1.0) if zeitstufe > NORMAL else 1.0)) if zeitstufe > 0 else 1.0
	# Unsere Planeten brauchen Monate bis Jahrhunderte fuer eine Runde. Bei der Sonne laeuft die Zeit darum ab 2x noch viel schneller.
	return ZEITSTUFEN[zeitstufe] * Himmel.ZEITRAFFER * (BEI_DER_SONNE if zeitstufe > NORMAL and am_stern and platz == "sonne" else 1.0) if zeitstufe > 0 else 1.0


func zeit_worte() -> String:
	return "Zeit:  %s     %s" % ["%dx" % ZEITSTUFEN[zeitstufe] if zeitstufe > 0 else "Echtzeit", datum(_uhr, zeitstufe) if ebene < 0 or tageszeit == null else tageszeit.worte()] if zeit_frei() else ""


## Datum und Uhrzeit, wie sie hier auf der Uhr stehen. Je schneller die Zeit laeuft, desto weniger Ziffern.
static func datum(tag: float, stufe := 0) -> String:
	const MONATE := ["Jan.", "Feb.", "März", "April", "Mai", "Juni", "Juli", "Aug.", "Sept.", "Okt.", "Nov.", "Dez."]
	var unix := (tag - 2440587.5) * 86400.0
	var z := Time.get_datetime_dict_from_unix_time(roundi(unix + _ortszeit(unix)))
	var s := "%d. %s %d" % [z["day"], MONATE[int(z["month"]) - 1], z["year"]]
	if stufe == 0:
		s += ", %d:%02d Uhr" % [z["hour"], z["minute"]]
	elif stufe <= 6:
		s += ", %d Uhr" % z["hour"]
	return s


## Unterschied zur Weltzeit in Sekunden. In Europa gilt im Sommer die Sommerzeit, auch wenn das Spiel dorthin nur vorausschaut.
static func _ortszeit(unix: float) -> float:
	var jetzt_ := Time.get_unix_time_from_system()
	var b := float(Time.get_time_zone_from_system()["bias"]) * 60.0
	if b >= 0.0 and b <= 10800.0 and (b > 0.0 or _sommer(jetzt_)) :
		b += (3600.0 if _sommer(unix) else 0.0) - (3600.0 if _sommer(jetzt_) else 0.0)
	return b


## Vom letzten Sonntag im Maerz bis zum letzten Sonntag im Oktober, jeweils 1 Uhr Weltzeit
static func _sommer(unix: float) -> bool:
	var jahr: int = Time.get_datetime_dict_from_unix_time(int(unix))["year"]
	var grenzen: Array[float] = []
	for monat: int in [3, 10]:
		var letzter := Time.get_unix_time_from_datetime_dict({"year": jahr, "month": monat, "day": 31, "hour": 1, "minute": 0, "second": 0})
		grenzen.append(float(letzter - 86400 * int(Time.get_datetime_dict_from_unix_time(letzter)["weekday"])))
	return unix >= grenzen[0] and unix < grenzen[1]


## Laesst die Zeit laufen: Planeten drehen sich, Monde kreisen, und alle Planeten ruecken auf ihrer Bahn um die Sonne weiter.
func _zeit_schritt(delta: float) -> void:
	if ebene >= 0 and tageszeit != null:
		_boden_zeit(delta)
		return
	if not zeit_frei():
		_zeitfaktor = Himmel.ZEITRAFFER
		himmel.drehen(delta * _zeitfaktor / 3600.0, delta)
		return # Uhr und Monde warten, damit das Ziel nicht wegfliegt.
	_zeitfaktor = exp(lerpf(log(_zeitfaktor), log(zeit_soll()), 1.0 - exp(-5.0 * delta)))
	var stunden := delta * _zeitfaktor / 3600.0
	himmel.drehen(stunden, delta)
	_mit_suchen(delta)
	if zeitstufe > 0:
		_uhr += stunden / 24.0
	else:
		_uhr_stellen_auf_jetzt(delta)
	himmel.uhr_stellen(_uhr)
	var sicht := _dreh * Sonnensystem.sterne()
	for i in koerper.size():
		if koerper[i].has("mond"):
			_mond_schritt(i, sicht)
	var jahr := system.jahr(platz)
	# Manche fremden Planeten umrunden ihren Stern in wenigen Tagen. Der Himmel soll sich dabei nicht schneller als 6 Grad je Sekunde drehen.
	# Bei normaler Zeit warten die Planeten, solange das Schiff fliegt. Sonst wuerde die Entfernung zwischendurch wieder steigen.
	if zeitstufe > NORMAL or tempo == 0.0:
		if jahr == 0.0:
			_tag += stunden / 24.0
			_tag += (_uhr - _tag) * (1.0 - exp(-1.5 * delta)) # Was sie dabei versaeumt haben, holen sie nach.
		else:
			_tag += minf(stunden / 24.0, jahr / 60.0 * delta)
	_tag_rest += delta
	if absf(_tag - system.tag) > (0.0 if system.stern != "sonne" else (0.004 if zeitstufe <= NORMAL else 0.02)):
		_planeten_stellen(_tag_rest)
		_tag_rest = 0.0


## Auf dem Boden wandert die Sonne. Die Uhr laeuft mit, die Monde und Planeten ruecken erst beim Aufsteigen nach.
func _boden_zeit(delta: float) -> void:
	var soll := zeit_soll() if zeit_frei() else Himmel.ZEITRAFFER
	_zeitfaktor = exp(lerpf(log(_zeitfaktor), log(soll), 1.0 - exp(-5.0 * delta)))
	var stunden := delta * _zeitfaktor / 3600.0
	var tag := absf(_sonnentag())
	himmel.drehen(stunden, delta)
	if zeitstufe > 0:
		_uhr += stunden / 24.0
	else: # Zurueck zu jetzt: Uhr und Sonne springen gemeinsam.
		var weit := Sonnensystem.jetzt() - _uhr
		stunden = (weit * (1.0 - exp(-3.0 * delta)) if absf(weit) < 1.0 and absf(weit) > 1e-5 else weit) * 24.0
		_uhr += stunden / 24.0
	if tag > 0.0:
		_stand += TAU * stunden / tag
	_licht_stellen()


func _licht_stellen() -> void:
	tageszeit.stellen(_stand, ort.y - gelaende.mittel)


## So viele Stunden dauert hier ein Tag von Mittag bis Mittag. Unter 0: Die Sonne geht im Westen auf. 0: Immer dieselbe Seite liegt im Licht.
func _sonnentag() -> float:
	var art: String = orts_werte(platz)["himmel"]
	var k := koerper[unter]
	if k.has("mond"):
		if art == "erde":
			return 708.7
		return 24.0 * 360.0 / absf(float(Mondbahn.MONDE[Himmel.MONDE[art][k["mond"]][2]][3]))
	art = art if Himmel.STUNDEN.has(art) else (k["name"] as String).to_lower() # Ceres steht im Himmel des Asteroidenguertels.
	return float(Himmel.STUNDEN[art]) if Himmel.STUNDEN.has(art) else Himmel.stunden(Himmel.werte(orts_werte(platz)["himmel"]))


## Achse, um die sich der Boden unter dem Schiff dreht
func _drehachse() -> Vector3:
	var art: String = orts_werte(platz)["himmel"]
	if koerper[unter].has("mond"):
		return Himmel.mondachse(art, koerper[unter]["mond"], _uhr, _sicht(platz))
	return Himmel.achse(art, _sicht(platz))


## Wie hoch steht die Sonne dort, wo das Schiff hinabgeflogen ist? Auf der hellen Seite ist Tag, auf der dunklen Nacht.
func _stand_hier() -> float:
	var s := (_himmel_fuer(platz)).sonne
	var a := _drehachse()
	var richtung := 1.0 if _sonnentag() >= 0.0 else -1.0
	var u := _ab - a * _ab.dot(a)
	var v := s - a * s.dot(a)
	return tageszeit.winkel_fuer(_ab.dot(s), v.signed_angle_to(u, a) * richtung < 0.0)


## Stellt die Uhr kurz vor den naechsten Sonnenaufgang oder Sonnenuntergang und dreht den Blick zur Sonne.
func _zur_sonne(auf: bool) -> void:
	if _wechsel >= 0.0:
		return
	_wechseln(func() -> void:
		var ziel := deg_to_rad(-4.0 if auf else 175.0)
		var vor := fposmod(ziel - _stand, TAU)
		_stand += vor
		_uhr += vor / TAU * absf(_sonnentag()) / 24.0
		zeitstufe = NORMAL if absf(_sonnentag()) < 40.0 else NORMAL + 1 # Sie braucht dann rund zehn Sekunden.
		var hin := tageszeit.richtung(deg_to_rad(3.0 if auf else 177.0))
		var gier := atan2(-hin.x, -hin.z)
		if phase == GELANDET:
			_schau = Vector2(wrapf(gier - _gier + 0.35, -PI, PI), 0.02)
			_schau_ruht = -60.0 # So lange bleibt der Blick dort.
		else:
			# Kein Berg soll davor stehen.
			var hoch := ort.y
			for i in range(1, 25):
				hoch = maxf(hoch, gelaende.hoehe(ort.x + hin.x * i * 60.0, ort.z + hin.z * i * 60.0) + 24.0)
			_versetzen(Vector3(ort.x, hoch, ort.z), gier + 0.24, -0.15)
		_licht_stellen())
	print("SONNE %s %s" % ["AUF" if auf else "UNTER", boden_id()])


## In Echtzeit gilt die Uhr des Geraets. Ist die Uhr im Spiel nur etwas vorgelaufen, gleitet sie zurueck, sonst springt sie.
func _uhr_stellen_auf_jetzt(delta: float) -> void:
	var jetzt := Sonnensystem.jetzt()
	var weit := jetzt - _uhr
	if absf(weit) < 1.0:
		_uhr += weit * (1.0 - exp(-3.0 * delta)) if absf(weit) > 1e-5 else weit
		return
	_uhr = jetzt
	_tag = jetzt
	_planeten_stellen(0.0)


## Wer bei normaler Zeit dicht bei einem Mond ist, bleibt bei ihm, auch wenn die Zeit dann schneller laeuft.
## Wer auf einen Mond zufliegt, zieht ebenfalls mit ihm, sonst wandert er vor der Nase weg (Phobos braucht nur 8 Stunden fuer eine Runde).
func _mit_suchen(delta: float) -> void:
	if _mit >= koerper.size() or fern:
		_mit = -1
		_mit_anteil = 0.0
	if fern:
		return
	var neu := -1
	if zeitstufe <= NORMAL:
		var vorn := _davor() if tempo > 0.5 else -1
		if vorn >= 0 and koerper[vorn].has("mond"):
			neu = vorn
		for i in koerper.size():
			if koerper[i].has("mond") and _ueber(koerper[i], ort) < 2.0 * float(koerper[i]["radius"]) + 190.0:
				neu = i
	elif _mit >= 0 and _ueber(koerper[_mit], ort) < 3.0 * float(koerper[_mit]["radius"]) + 400.0:
		neu = _mit
	if neu != _mit and _mit_anteil > 0.0 and _mit >= 0:
		_mit_anteil = maxf(0.0, _mit_anteil - 2.0 * delta) # Erst weich loslassen.
		return
	_mit = neu
	_mit_anteil = minf(1.0, _mit_anteil + 2.0 * delta) if neu >= 0 else 0.0


func _mond_schritt(i: int, sicht: Basis) -> void:
	var k := koerper[i]
	var nr: int = k["mond"]
	var neu := Himmel.mondort(himmel.art, nr, _uhr, sicht)
	if i == _mit:
		ort += (neu - (k["ort"] as Vector3)) * smoothstep(0.0, 1.0, _mit_anteil)
	k["ort"] = neu
	himmel.mond_stellen(nr, neu, _uhr, sicht)


## Naechste Finsternis nach diesem Tag: [Julianischer Tag der Mitte, Art]. sonne_: eine Sonnenfinsternis, bei der die Achse des Mondschattens
## die Erde trifft, sonst eine Mondfinsternis, bei der der Mond ganz in den Kernschatten taucht.
static func naechste_finsternis(ab: float, sonne_: bool) -> float:
	var t := ab
	for i in 60:
		# Erst zum naechsten Neumond oder Vollmond, dann genau dorthin, wo der Abstand von der Achse am kleinsten ist.
		for k in 6:
			var m := Mondbahn.erdmond(t)
			var s := Sonnensystem.sonne_von_erde(t) * (1.0 if sonne_ else -1.0)
			var pol := Sonnensystem.sterne().transposed() * Vector3(0, 0, 1)
			var w := (s - pol * s.dot(pol)).signed_angle_to(m - pol * m.dot(pol), pol)
			t += fposmod(-w, TAU) / TAU * 29.53 if k == 0 else -w / TAU * 29.53
		var schritt := 0.04
		while schritt > 0.0002:
			var hier := _neben(t)
			if _neben(t + schritt) < hier:
				t += schritt
			elif _neben(t - schritt) < hier:
				t -= schritt
			else:
				schritt *= 0.5
		if t > ab and _neben(t) < (0.95 if sonne_ else 0.44):
			return t
		t += 20.0
	return 0.0


## Abstand des Monds von der Linie durch Sonne und Erde, in Erdradien
static func _neben(t: float) -> float:
	var m := Mondbahn.erdmond(t)
	var s := Sonnensystem.sonne_von_erde(t)
	return (m - s * m.dot(s)).length()


## Dieselbe Rechnung fuer das Menue, nur einmal je Spieltag
func _finsternis_am(sonne_: bool) -> float:
	if _finster_am.is_empty() or _uhr + 0.5 > float(_finster_am[sonne_]) or _uhr + 0.5 < float(_finster_am["ab"]):
		_finster_am = {"ab": _uhr + 0.5, true: naechste_finsternis(_uhr + 0.5, true), false: naechste_finsternis(_uhr + 0.5, false)}
	return _finster_am[sonne_]


## Stellt die Uhr kurz vor die naechste Finsternis und das Schiff dorthin, wo man sie gut sieht.
func _zur_finsternis(sonne_: bool) -> void:
	zeit_normal()
	var t := _finsternis_am(sonne_)
	if t == 0.0 or _wechsel >= 0.0:
		return
	_wechseln(func() -> void:
		_uhr = t - (1.3 if sonne_ else 1.9) / 24.0
		_tag = _uhr
		system.stellen(_tag)
		_himmel_stellen(himmel, "erde" if sonne_ else "mond")
		_ankommen("erde" if sonne_ else "mond")
		var k := koerper[0]
		var ab := himmel.sonne.rotated(Vector3.UP, deg_to_rad(-24.0))
		if sonne_: # Fast senkrecht ueber der Stelle, die der Kernschatten trifft, aber nicht dort, wo der Mond steht
			var neben: Vector3 = Himmel.erdschatten(t, _sicht("erde"), himmel.sonne)[0]
			ab = (neben + himmel.sonne * sqrt(maxf(1.0 - neben.length_squared(), 0.0))).normalized()
			if ab.angle_to(himmel.sonne) < deg_to_rad(24.0):
				ab = himmel.sonne.rotated(Vector3.UP, deg_to_rad(-24.0))
		ab *= 3900.0 if sonne_ else float(k["radius"]) + 620.0
		ort = (k["ort"] as Vector3) + ab
		var hin := -ab.normalized()
		_versetzen(ort, atan2(-hin.x, -hin.z) + 0.10, clampf(asin(hin.y) - 0.10, -1.2, 1.2))
		_mit = -1)
	print("FINSTERNIS %s %s" % ["Sonne" if sonne_ else "Mond", datum(t)])


## Stellt die Uhr auf den Tag, an dem dieser Komet der Sonne am naechsten ist.
func _zur_sonnennaehe() -> void:
	if _wechsel >= 0.0:
		return
	zeit_normal()
	_wechseln(func() -> void:
		_uhr = Sonnensystem.sonnennaehe(platz, _uhr + 0.5)
		_tag = _uhr
		system.stellen(_tag)
		_himmel_stellen(himmel, platz)
		_ankommen(platz))
	print("SONNENNAEHE %s" % platz)


## Alle Planeten stehen dort, wo sie an diesem Tag stehen. Das Schiff bleibt bei seinem Planeten. Die Sonne bleibt im Bild stehen, darum
## wandern die Sterne langsam an ihr vorbei.
func _planeten_stellen(delta: float) -> void:
	var alt := _sternort(platz)
	system.stellen(_tag)
	var neu := _sternort(platz)
	var dreh := system.lage(platz, himmel.sonne)
	if not dreh.is_equal_approx(_dreh) or neu != alt:
		if fern:
			var zu := dreh.transposed() * (_dreh * Vector3(_p[0] - alt[0], _p[1] - alt[1], _p[2] - alt[2]))
			_p = PackedFloat64Array([neu[0] + zu.x, neu[1] + zu.y, neu[2] + zu.z])
		_dreh = dreh
		himmel.festmachen(dreh * Sonnensystem.sterne())
	if Sonnensystem.KOMETEN.has(platz):
		_komet_stellen(himmel, platz)
	if not fern: # Im Fernflug macht das _fern_bild in jedem Bild.
		var richtungen := {}
		for id: String in wegweiser.richtungen:
			richtungen[id] = himmel.sonne if id == system.stern else (dreh * system.richtung(platz, id)).normalized()
		wegweiser.nachfuehren(richtungen, himmel.sonne, delta)
		wegweiser.kometen_stellen(dreh, PackedFloat64Array())


# ---------------------------------------------------------------- Fernflug

## Wo das Schiff im Bild dieses Orts steht. Im Fernflug kann das sehr weit draussen sein.
func wo() -> Vector3:
	return _hauptkoerper() - _nach(_sternort(platz)) / _massstab() if fern else ort


## Kilometer je Spielmeter an diesem Ort.
func _massstab() -> float:
	var k := _haupt()
	return float(k["km"]) / float(k["radius"])


func _sternort(id: String) -> PackedFloat64Array:
	return system.orte[id]


## Vom Schiff zu diesem Punkt des Sonnensystems, in Kilometern, aber im Raum des Spiels.
func _nach(q: PackedFloat64Array) -> Vector3:
	return _dreh * Vector3(q[0] - _p[0], q[1] - _p[1], q[2] - _p[2])


static func _strecke(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	return sqrt(pow(a[0] - b[0], 2) + pow(a[1] - b[1], 2) + pow(a[2] - b[2], 2))


## km: Verschiebung in Kilometern, aber im Raum des Spiels.
func _ruecken(km: Vector3) -> void:
	var v := _dreh.transposed() * km
	_p[0] += v.x
	_p[1] += v.y
	_p[2] += v.z


## Verschiebung in Spielmetern, nur im Fernflug.
func _fern_schieben(weg: Vector3) -> void:
	if fern and not _fern_halt:
		var m := _massstab()
		if phase == SPRUNG and system.orte.has(ziel_id):
			m = minf(m, _strecke(_p, _sternort(ziel_id)) / 9e4) # Sonst schoesse der Sprung bei kleinen Systemen am Ziel vorbei.
		_ruecken(weg * m)


func _radius_km(id: String) -> float:
	return orts_werte(id)["koerper"][0][2]


## Halber Winkel, unter dem der Planet dieses Orts im Fernflug erscheint.
func _scheinbar() -> float:
	return asin(clampf(_radius_km(platz) / maxf(_strecke(_p, _sternort(platz)), 1.0), 0.0, 1.0))


## Wie weit es vom Schiff bis zur Oberflaeche eines Ziels ist, in echten Kilometern.
func entfernung(id: String) -> float:
	if fern:
		return maxf(_strecke(_p, _sternort(id)) - float(orts_werte(id).get("rand", _radius_km(id))), 0.0)
	var nr := _koerper_nr(id)
	if nr >= 0:
		return _km_bis(nr)
	_p = _sternort(platz).duplicate()
	if ebene < 0:
		_ruecken((ort - _hauptkoerper()) * _massstab())
	return maxf(_strecke(_p, _sternort(id)) - _radius_km(id), 0.0)


## Kilometer bis zur Oberflaeche eines Koerpers an diesem Ort. Im Bild stehen die Monde viel zu nah an ihrem Planeten. Darum gilt
## dicht ueber dem Mond sein eigener Massstab, und bis zum Planeten waechst die Zahl auf die echte Entfernung an.
func _km_bis(i: int) -> float:
	var k := koerper[i]
	var h := maxf(_ueber(k, wo()), 0.0)
	var km := h * float(k["km"]) / float(k["radius"])
	var g := _haupt()
	if k == g and Sonnensystem.MONDE.has(platz):
		# Wer bei einem Mond ist, sieht die echte Entfernung zum Planeten. Auf dem Weg dorthin geht sie in die des Bilds ueber.
		var m := koerper[0]
		var da := 1.0 - smoothstep(2.0 * float(m["radius"]) + 190.0, (m["ort"] as Vector3).distance_to(k["ort"]) * 0.8, _ueber(m, wo()))
		return lerpf(km, float(ABSTAND[m["name"]]) - float(k["km"]), da)
	if k == g or not ABSTAND.has(k["name"]):
		return km
	var ganz := (k["ort"] as Vector3).distance_to(g["ort"]) - float(k["radius"])
	var faktor: float = ABSTAND[k["name"]] / (ganz * float(k["km"]) / float(k["radius"]))
	return km * (1.0 + (faktor - 1.0) * pow(minf(h / ganz, 1.0), 2.0))


func _fern_beginnen() -> void:
	if Sonnensystem.MONDE.has(platz):
		platz = Sonnensystem.MONDE[platz][0]
		koerper = _koerper_lesen(platz)
	_dreh = system.lage(platz, himmel.sonne)
	_p = _sternort(platz).duplicate()
	_ruecken((ort - _hauptkoerper()) * _massstab())
	fern = true
	himmel.ferne_zeigen(true, true) # Auch wer seinen Flug bei einem Stern begonnen hat, sieht ihn von weitem.
	_fern_von = _p.duplicate()
	_fern_start = platz
	_fern_weit = 0.0
	_koerper_an = true
	am_stern = Sterne.ist_stern(platz)
	_sternblende = 1.0
	felder.visible = false
	felder.hoechstens = 0
	wegweiser.fern_an(platz)
	print("FERN von %s" % platz)


## Himmel wieder so, wie er am Ort selbst aussieht.
func _fern_aus() -> void:
	if not fern:
		return
	fern = false
	if _sternblende < 1.0:
		himmel.warp(-lage.z, 0.0, 0.0, 1.0, 1.0)
	himmel.transform = Transform3D.IDENTITY
	himmel.sonne_setzen(Vector3.ZERO)
	himmel.koerper_zeigen(true)


func _fern_schritt(delta: float) -> void:
	var bahn := -lage.z
	if schwung > 0.0:
		# Wer auf einen Namen zeigt, kommt dort auch genau an.
		if _anvisiert != "" and not (am_stern and _anvisiert == platz):
			bahn = _nach(_sternort(_anvisiert)).normalized()
		elif _stern_an != "" and (-lage.z).angle_to(_sternrichtung(_stern_an)) < deg_to_rad(5.0):
			bahn = _sternrichtung(_stern_an)
	_fern_weit = maxf(_fern_weit, _strecke(_p, _fern_von))
	tempo_echt = schwung * _hoechst_fern(schwung >= 0.0)
	_ruecken(bahn * tempo_echt * delta)
	_wo_draussen()
	if _stern_an != "" and schwung > 0.0:
		if _lj_bis(_stern_an) / maxf(tempo_echt / Sterne.LJ_KM, 1e-9) < 5.0:
			_stern_vorladen(_stern_an)
		if _lj_bis(_stern_an) < _sternrand(_stern_an):
			_stern_wechseln(_stern_an)
	if system.stern == "aussen":
		_abstand_halten(system.stern, 0.0, system.rand)
	if Sterne.ist_stern(platz):
		_heiss_rest -= delta
		var wunder := Sterne.wunder(platz)
		if _abstand_halten(platz, _radius_km(platz) * (1.35 if not wunder in ["nebel", "galaxie"] else 0.0), 1e30):
			tempo_echt = 0.0 # Weiter geht es nicht, dann steht oben links auch kein Tempo.
			if _heiss_rest <= 0.0:
				_heiss_rest = 25.0
				meldung.emit("Näher geht es nicht", "warnung")
	var gross := _fern_wo()
	if gross != platz:
		_fern_umsteigen(gross)
	if ort.length() > 12000.0:
		ort = Vector3.ZERO
		_schuesse.clear()
	var nah := _strecke(_p, _sternort(platz)) / (LEINE * _massstab())
	if not Sterne.ist_stern(platz):
		if nah < 0.98:
			_fern_ankommen()
	elif am_stern:
		am_stern = nah < 1.3
	elif nah < 1.0:
		am_stern = true
		if platz != _fern_start or _fern_weit > 3e6:
			_da_sein()


## Wo das Schiff zwischen den Sternen steht.
func _wo_draussen() -> void:
	_draussen = Sonnensystem.sterne().transposed() * Vector3(_p[0] / Sterne.LJ_KM, _p[1] / Sterne.LJ_KM, _p[2] / Sterne.LJ_KM)
	var o := _draussen + Sterne.mitte(system.stern)
	_unbekannt = ""
	if system.stern != "aussen" and _draussen.length() > 1.0 and o.length() > 1500.0:
		var b := Milchstrasse.in_bild(o)
		var s := Milchstrasse.stern_bei(Vector2(b.x, b.y))
		if s != system.stern:
			_unbekannt = s


## Unterwegs von einem Stern zum anderen, mit dem eigenen Antrieb
func zwischen_sternen() -> bool:
	return fern and system.stern != "aussen" and _draussen.length() > maxf(DRAUSSEN, _sternrand(system.stern))


## Ab diesem Abstand (Lichtjahre) gehoert das Schiff zu diesem Stern.
func _sternrand(s: String) -> float:
	return float(Sterne.zeile(s)[6]) * 50.0 if s != "sonne" and Sterne.wunder(s) == "nebel" else 0.06


func _stern_vorladen(s: String) -> void:
	_ort_vorladen(s)
	for id: String in _system_fuer(s).orte:
		_anfragen(_bilder(orts_werte(id)["himmel"]))


## Das Schiff kommt mit eigenem Antrieb bei einem anderen Stern an. Er bleibt im Bild genau dort, wo er war. Die uebrigen Sterne
## stehen von hier aus etwas anders, darum blenden sie kurz aus und wieder ein.
func _stern_wechseln(s: String) -> void:
	var weg := _sternweg(s)
	_fern_aus()
	_system_setzen(s)
	var v := Sonnensystem.sterne() * weg
	_p = PackedFloat64Array([-v.x * Sterne.LJ_KM, -v.y * Sterne.LJ_KM, -v.z * Sterne.LJ_KM])
	_wo_draussen()
	_fern_start = ""
	_stern_an = ""
	_fern_umsteigen(s)
	_sternblende = 0.0
	_aufraeumen()
	print("STERN %s" % s)


## Schiebt das Schiff zurueck, wenn es einem Stern zu nah oder von ihm zu weit weg ist. true: zu nah.
func _abstand_halten(id: String, innen: float, aussen: float) -> bool:
	var q := _sternort(id)
	var d := _strecke(_p, q)
	var soll := clampf(d, innen, aussen)
	if soll == d or d <= 0.0:
		return false
	for i in 3:
		_p[i] = q[i] + (_p[i] - q[i]) * soll / d
	return soll > d


## Wessen Himmel im Fernflug zu sehen ist. Gewechselt wird erst, wenn der neue Planet gleich zu sehen ist. Sonst drehte sich der
## Himmel unterwegs unnoetig oft. Der Stern in der Mitte ist von ueberall zu sehen, darum zaehlt er erst in seiner Naehe.
func _fern_wo() -> String:
	var s := system.stern
	if _strecke(_p, _sternort(s)) < _sternnaehe() * (1.0 if platz == s else 0.9):
		return s
	var best := platz
	var w := _radius_km(platz) / _strecke(_p, _sternort(platz)) if platz != s else 0.0
	for id: String in system.orte:
		if id == s or Sonnensystem.MONDE.has(id):
			continue
		var neu := _radius_km(id) / _strecke(_p, _sternort(id))
		if neu > 0.0006 and neu > 1.2 * w:
			best = id
			w = neu
	return best


func _sternnaehe() -> float:
	var weit := 3.0 * LEINE * _radius_km(system.stern) / _radius_spiel(system.stern)
	for id: String in system.orte:
		if id != system.stern:
			weit = minf(weit, _strecke(_sternort(id), _sternort(system.stern)) * 0.5)
	return weit


## Radius des Hauptkoerpers in Spielmetern, auch fuer Orte, deren Himmel es noch nicht gibt.
func _radius_spiel(id: String) -> float:
	if not _radien.has(id):
		_radien[id] = _koerper_lesen(id)[0]["radius"]
	return _radien[id]


## Irgendwo zwischen den Planeten wechselt unbemerkt der Himmel. Beide Planeten sind dann nur Punkte. Der neue Raum liegt anders,
## darum dreht sich das Schiff mit. Sterne, Sonne und Planeten bleiben im Bild genau dort, wo sie waren.
func _fern_umsteigen(id: String) -> void:
	_fern_aus()
	var neu := _himmel_fuer(id)
	var dreh := system.lage(id, neu.sonne)
	var r := dreh * _dreh.transposed()
	platz = id
	am_stern = false
	koerper = _koerper_lesen(id)
	_himmel_tauschen(neu)
	himmel.ferne_zeigen(true, true) # Bei einem Stern gehoert sein Schein dazu. Den schaltete sonst nur der Warp ein.
	_dreh = dreh
	lage = (r * lage).orthonormalized()
	_kamera_lage = (r * _kamera_lage).orthonormalized()
	_nick = asin(clampf(-lage.z.y, -1.0, 1.0))
	_gier = _gier_aus(lage)
	schraeg = lage.get_euler().z
	fern = true
	_koerper_an = true
	wegweiser.aufstellen(id, system, himmel, koerper)
	wegweiser.fern_an(id)
	_fern_bild(1.0)
	_ziel_suchen()
	print("FERN bei %s" % id)


func _fern_ankommen() -> void:
	var da := _hauptkoerper() + (wo() - _hauptkoerper())
	var neu := platz != _fern_start or _fern_weit > 3e6
	_fern_aus()
	ort = da
	wegweiser.aufstellen(platz, system, himmel, koerper)
	_felder_tauschen(_felder_fuer(platz))
	_im_ring = true
	_brocken_im_ring()
	if orts_werte(platz)["himmel"] == "guertel":
		felder.frei_ort = koerper[0]["ort"]
		felder.frei_radius = float(koerper[0]["radius"]) + 90.0
		felder.hoechstens = 0
		felder.neu_aufstellen(Vector3(1e6, 1e6, 1e6))
	else:
		felder.frei_ort = ort
		felder.frei_radius = 60.0
	if neu:
		_da_sein()


func _da_sein() -> void:
	_ort_vorladen(platz)
	_seit_ankunft = 0.0
	if not platz in besucht:
		besucht.append(platz)
	if not automatik:
		Spielstand.daten()["frei_ort"] = platz
		Spielstand.sichern()
	Klang.musik(orts_werte(platz)["musik"])
	print("ANGEKOMMEN %s" % platz)
	angekommen.emit(platz)


## Abstand zum naechsten Planeten. 1 = dort beginnt und endet der Fernflug.
func weg_vom_planeten() -> float:
	return _strecke(_p, _sternort(platz)) / (LEINE * _massstab())


## Zeigt den Planeten dieses Orts in seiner echten Groesse und alle anderen Punkte dort, wo sie von hier aus stehen.
func _fern_bild(delta: float) -> void:
	var zu := wo()
	var d := zu.distance_to(_hauptkoerper())
	himmel.ziehen(ort, zu, minf(1.0, 6000.0 / d))
	if _sternblende < 1.0 and phase == FLUG:
		_sternblende = minf(_sternblende + delta * 1.6, 1.0)
		himmel.warp(-lage.z, 0.0, 0.0, _sternblende, _sternblende)
	if phase == FLUG:
		# Zwischen den Sternen zoege sonst nichts vorbei, und man saehe nicht, dass das Schiff fliegt.
		var lj := absf(tempo_echt) / Sterne.LJ_KM
		var eile := clampf((log(maxf(lj, 1e-6)) / log(10.0) + 2.5) / 3.5, 0.0, 1.0) if system.stern != "aussen" else 0.0
		_striche.visible = eile > 0.0
		if eile > 0.0:
			_fahrt = lage
			_lauf += delta * lerpf(60.0, 420.0, eile) * signf(tempo_echt)
			_striche_zeigen(lerpf(2.0, 26.0, eile), 0.6 * eile)
		wegweiser.nur(system.stern if zwischen_sternen() else "")
	var w := _scheinbar()
	var sonne := _nach(_sternort(system.stern))
	var kern := _sonnenkern(sonne.length())
	# Im Orbit steht die Sonne so, wie man sie von der Mitte des Planeten aus sieht. Dicht am Stern ist das bis zu 1 Grad anders, darum sanft hinueber.
	var frei := 1.0 if Sterne.ist_stern(platz) else smoothstep(1.0, 2.0, weg_vom_planeten())
	himmel.sonne_setzen(himmel.sonne.lerp(sonne.normalized(), frei).normalized(), kern)
	himmel.stern_nah(w)
	wegweiser.sonne_w = atan(kern * 0.2)
	# Ein Stern in der Mitte ist von weitem nur sein Lichtschein.
	var ab := 0.0012 if platz != system.stern else maxf(wegweiser.sonne_w * 0.97, 0.02)
	if platz == system.stern and Sterne.wunder(platz) != "":
		ab = 0.0003 # Nebel und Schwarzes Loch haben keinen Schein, der fuer sie einspringt. Sie werden kleiner, bis sie nur noch ein Punkt sind.
	if phase in [FLUG, WENDE, SPRUNG] and _koerper_an != (w > ab):
		_koerper_an = w > ab
		himmel.koerper_zeigen(_koerper_an)
	if phase == FLUG:
		var richtungen := {}
		for id: String in system.orte:
			if id == platz or id == system.stern or system.fern.has(id):
				richtungen[id] = _nach(_sternort(id)).normalized()
		wegweiser.unterwegs(richtungen, sonne.normalized(), 1.0 - smoothstep(0.004, 0.010, w) if platz != system.stern else 0.0, delta)
		wegweiser.kometen_stellen(_dreh, _p)


## So gross ist die Sonne an den bekannten Orten gezeichnet, dazwischen gleitend. Ganz nah zaehlt ihre echte Groesse.
func _sonnenkern(km: float) -> float:
	var r := _radius_km(system.stern)
	if Sterne.wunder(system.stern) != "":
		return 0.0121 # Mitten im Nebel steht nur ein kleiner Stern.
	var echt := r / sqrt(maxf(km * km - r * r, r * r * 0.1)) / 0.2
	return maxf(echt, _sonnenkern_gemalt(km / Sonnensystem.AE) if system.stern == "sonne" else 0.012)


func _sonnenkern_gemalt(ae: float) -> float:
	var vor := 0.0
	var kern := 0.17
	for id: String in Sonnensystem.BAHNEN:
		var a := _strecke(_sternort(id), PackedFloat64Array([0.0, 0.0, 0.0])) / Sonnensystem.AE
		var k := Himmel.kern(orts_werte(id)["himmel"])
		if ae <= a:
			return k if vor <= 0.0 else lerpf(kern, k, log(ae / vor) / log(a / vor))
		vor = a
		kern = k
	return kern


# ---------------------------------------------------------------- Warp

## Wie lange der ganze Warp dauert, in Sekunden. Die Wurzel sorgt dafuer, dass auch nahe Ziele sich deutlich unterscheiden.
func warpdauer(a: String, b: String) -> float:
	return _dauer_fuer(system.km(a, b))


## So lange dauert der Warp von hier aus.
func warp_sekunden(id: String) -> float:
	if _woanders(id):
		return sternwarpdauer(_lj_bis(Sterne.stern_von(id)))
	return warpdauer(platz, id) if not fern else _dauer_fuer(entfernung(id))


## Entfernung eines Ziels fuer die Zielliste
func weite_worte(id: String) -> String:
	if _woanders(id):
		return _lichtjahre(_lj_bis(Sterne.stern_von(id)))
	return system.weit(platz, id) if not fern and id != system.stern else Sonnensystem.worte(entfernung(id))


## Zu anderen Sternen: der naechste 10 Sekunden, der fernste 15.
static func sternwarpdauer(lj: float) -> float:
	return clampf(lerpf(10.0, WARP_LANG, log(maxf(lj, 0.1) / 4.0) / log(26700.0 / 4.0)), 10.0, WARP_LANG)


func _dauer_fuer(km: float) -> float:
	return lerpf(WARP_KURZ, WARP_LANG, minf(sqrt(km / WARP_WEIT), 1.0))


func _warp_beginnen() -> void:
	zeit_normal()
	phase = WENDE
	_t = 0.0
	_lage_von = lage
	_tempo_von = clampf(tempo, -60.0, 150.0)
	anhalten()
	_striche.visible = false
	_ort_vorladen(ziel_id)
	var liste := _koerper_lesen(ziel_id)
	_ende = _ankunftslage(ziel_id, liste)
	var hier := _koerper_nr(ziel_id)
	_fern_halt = fern and (hier >= 0 or ziel_id == platz)
	if fern:
		hier = -1
	var huepfen: bool = _ist_huepfer()
	var woanders := _woanders(ziel_id)
	if woanders:
		var s := Sterne.stern_von(ziel_id)
		wegweiser.anderer_stern(s, _sternrichtung(s))
		_stern_vorladen(s)
	_bogen = _bogen_suchen(hier, huepfen)
	_hin = _bogen["hin"]
	_dauer_wende = DAUER_WENDE + 1.6 * minf(float(_bogen["laenge"]) / 1800.0, 1.0)
	_klang_in = _dauer_wende - DAUER_WENDE
	var ganz := warp_sekunden(ziel_id)
	if huepfen:
		_dauer_reise = maxf(ganz - _dauer_wende, 2.6)
	else:
		_dauer_reise = maxf(ganz - _dauer_wende - DAUER_SPRUNG - DAUER_ANKUNFT, 0.5)
	_ziel_knoten = null
	_winkel = wegweiser.winkel(_schild_von(ziel_id))
	if hier >= 0 and not huepfen:
		_ziel_knoten = himmel.knoten_bei(koerper[hier]["ort"])
		_ziel_abstand = (_bogen["ort"] as Vector3).distance_to(koerper[hier]["ort"])
		_winkel = asin(clampf(float(koerper[hier]["radius"]) / _ziel_abstand, 0.0, 1.0))
	if _fern_halt:
		_winkel = maxf(_winkel, _scheinbar())
	wegweiser.markieren(_schild_von(ziel_id))
	_warp_weit = Sonnensystem.worte(entfernung(ziel_id)) if not woanders else _lichtjahre(_lj_bis(Sterne.stern_von(ziel_id)))
	_warp_km = entfernung(ziel_id) if not woanders else _lj_bis(Sterne.stern_von(ziel_id)) * Sterne.LJ_KM
	_rest_km = _warp_km
	print("WARP %s  %s  %.1f s" % [ziel_id, _warp_weit, ganz])


## Erde und Mond, Saturn und Enceladus stehen am selben Himmel, dorthin geht es ohne Himmelswechsel.
func _ist_huepfer() -> bool:
	return not fern and orts_werte(ziel_id)["himmel"] == orts_werte(platz)["himmel"]


## Mond und Enceladus haben von weitem keinen eigenen Punkt, sie stehen dort, wo ihr Planet steht.
func _schild_von(id: String) -> String:
	if id != "" and _woanders(id):
		return Sterne.stern_von(id)
	return Sonnensystem.MONDE[id][0] if Sonnensystem.MONDE.has(id) else id


## Nummer des Warpziels, falls es an diesem Ort schon als Koerper am Himmel steht, sonst -1.
func _koerper_nr(id: String) -> int:
	for i in koerper.size():
		if (koerper[i]["name"] as String).to_lower() == id:
			return i
	return -1


## Steht ein Planet im Weg, fliegt das Schiff erst im Bogen um ihn herum, bis das Ziel frei vor ihm liegt.
func _bogen_suchen(hier: int, huepfen: bool) -> Dictionary:
	var ziel_von := func(p: Vector3) -> Vector3:
		if huepfen:
			return (_ende["ort"] as Vector3) - p
		return (koerper[hier]["ort"] as Vector3) - p if hier >= 0 else _richtung_zu(ziel_id) * 1e6
	var zu: Vector3 = ziel_von.call(wo())
	var nr := _im_weg(wo(), zu.normalized(), zu.length(), -1 if huepfen else hier, 1.12)
	var erg := {"laenge": 0.0, "ort": wo(), "hin": zu.normalized()}
	if nr < 0 or _fern_halt:
		return erg
	var mitte: Vector3 = koerper[nr]["ort"]
	var r: float = koerper[nr]["radius"]
	var p := wo() - mitte
	var achse := p.cross(zu)
	achse = achse.normalized() if achse.length() > 1.0 else p.cross(Vector3.UP if absf(p.normalized().y) < 0.9 else Vector3.RIGHT).normalized()
	var weit := maxf(p.length(), r * 1.3)
	for i in range(1, 60):
		var w := PI * i / 60.0
		var dort := mitte + p.normalized().rotated(achse, w) * weit
		zu = ziel_von.call(dort)
		erg = {"laenge": w * weit, "ort": dort, "hin": zu.normalized(), "mitte": mitte, "achse": achse, "winkel": w, "von": p, "weit": weit}
		if _im_weg(dort, zu.normalized(), zu.length(), -1 if huepfen else hier, 1.12) < 0:
			break
	return erg


func _wende_schritt(delta: float) -> void:
	var a := clampf(_t / _dauer_wende, 0.0, 1.0)
	_fahrt = _kurs_auf(_lage_von, _hin)
	var zu := _fahrt.get_rotation_quaternion()
	if _bogen["laenge"] > 0.0:
		var e := smoothstep(0.0, 1.0, a)
		var von: Vector3 = _bogen["von"]
		var p := von.normalized().rotated(_bogen["achse"], (_bogen["winkel"] as float) * e)
		var dort := (_bogen["mitte"] as Vector3) + p * lerpf(von.length(), _bogen["weit"], smoothstep(0.0, 0.5, a))
		if fern:
			_fern_schieben(dort - wo())
		else:
			ort = dort
		var laengs := _kurs_auf(_lage_von, (_bogen["achse"] as Vector3).cross(p).normalized()).get_rotation_quaternion()
		zu = laengs.slerp(zu, smoothstep(0.45, 0.95, a))
	else:
		# Das Schiff fliegt weiter und wird vor dem Sprung etwas langsamer.
		var schub_ := -lage.z * lerpf(_tempo_von, 14.0, smoothstep(0.0, 1.0, a)) * delta
		ort += schub_
		_fern_schieben(schub_)
	lage = Basis(_lage_von.get_rotation_quaternion().slerp(zu, smoothstep(0.0, 0.5 if _bogen["laenge"] > 0.0 else 0.85, a)))
	if a >= 1.0:
		_von = ort
		_t = 0.0
		lage = _fahrt
		phase = HUEPFER if _ist_huepfer() else SPRUNG
		Klang.triebwerk(2.6)


## Dreht die Nase auf dem kuerzesten Weg in diese Richtung. Wie schraeg das Schiff dabei liegt, bleibt so.
static func _kurs_auf(von: Basis, hin: Vector3) -> Basis:
	if (-von.z).dot(hin) < -0.9995:
		return Basis(von.y.normalized(), PI) * von
	return (Basis(Quaternion((-von.z).normalized(), hin)) * von).orthonormalized()


static func _blick(hin: Vector3) -> Basis:
	return Basis.looking_at(hin, Vector3.UP if absf(hin.normalized().y) < 0.97 else Vector3.RIGHT)


## Das Bild vor dem Schiff wird zum Warpbild: Dieselben Sterne ziehen sich zu Strichen, die Planeten daneben fliegen vorbei,
## nur das Ziel bleibt genau in der Mitte stehen.
func _sprung_schritt(delta: float) -> void:
	var a := clampf(_t / DAUER_SPRUNG, 0.0, 1.0)
	var davor := ort
	ort = _von + _hin * 40.0 * (exp(6.5 * a) - 1.0)
	_fern_schieben(ort - davor)
	if _ziel_knoten != null:
		_ziel_knoten.position = ort + _hin * _ziel_abstand
	himmel.warp(_hin, 0.75 * a * a, 0.45 * a * a * a, 1.0, 1.0 - 0.75 * smoothstep(0.2, 1.0, a))
	_lauf += delta * 1500.0 * a
	_striche_zeigen(4.0 + 92.0 * a * a, smoothstep(0.3, 1.0, a))
	wegweiser.ferne(1.0)
	if a > 0.12:
		wegweiser.nur(_schild_von(ziel_id))
	_blitz_zeigen(ort + _hin * 6000.0, 2600.0 * sin(PI * clampf(a / 0.45, 0.0, 1.0)))
	_streckung = 1.0 + 2.0 * sin(PI * a)
	_kamera_weit = 11.0 + 7.0 * sin(PI * smoothstep(0.0, 1.0, a))
	if a >= 1.0:
		phase = REISE
		_t = 0.0
		_streckung = 1.0
		_blitz_schein.visible = false
		himmel.koerper_zeigen(false, _ziel_knoten if not _fern_halt or not _koerper_an else himmel.knoten_bei(_hauptkoerper()))
		felder.visible = false
		_staub_knoten.visible = false
		_von = Vector3.ZERO
		ort = Vector3.ZERO
		_reise_schritt(0.0) # Sonst stuenden Ziel und Striche ein Bild lang noch am alten Platz.


func _reise_schritt(delta: float) -> void:
	_lauf += delta * 1500.0
	_striche_zeigen(96.0, 1.0)
	# Die echten Sterne sind bald alle vorbeigezogen, dann bleiben nur die Striche.
	var weg := clampf(_t / 0.7, 0.0, 1.0)
	himmel.warp(_hin, 0.75, 0.45 + 0.8 * weg, 1.0 - weg, 0.25 * (1.0 - weg))
	himmel.ferne_zeigen(weg < 1.0, weg < 0.5 or ziel_id == system.stern)
	if _ziel_knoten != null:
		_ziel_knoten.position = ort + _hin * _ziel_abstand
	wegweiser.wachsen(_schild_von(ziel_id), 1.0 + 0.5 * clampf(_t / _dauer_reise, 0.0, 1.0))
	# Das Schiff schwebt ganz leicht, die Kamera folgt.
	lage = _fahrt * Basis.from_euler(Vector3(0.012 * sin(_t * 1.3), 0.016 * sin(_t * 0.9), 0.05 * sin(_t * 0.7)))
	var neu := _himmel_fuer(ziel_id) if weg >= 1.0 or _dauer_reise < 1.0 else null
	if _t >= _dauer_reise and neu != null:
		_umsteigen(neu)


## Mitten in den Strichen wechselt unbemerkt der Himmel. Das Ziel steht dabei in derselben Richtung und ist genauso gross wie vorher.
func _umsteigen(neu: Himmel) -> void:
	# Den alten Himmel wieder in Ordnung bringen, vielleicht kommt das Schiff zurueck.
	himmel.koerper_zeigen(true)
	himmel.ferne_zeigen(true, true)
	himmel.warp(_hin, 0.0, 0.0, 1.0, 1.0)
	if _ziel_knoten != null:
		_ziel_knoten.position = koerper[_koerper_nr(ziel_id)]["ort"]
		_ziel_knoten = null
	var alt := _fahrt.transposed() * himmel.sonne_hier()
	_fern_aus()
	var woanders := _woanders(ziel_id)
	_himmel_tauschen(neu)
	_felder_tauschen(_felder_fuer(ziel_id))
	_ankommen(ziel_id)
	if woanders:
		_aufraeumen()
	# Zuerst steht die Sonne genauso zum Schiff wie eben noch. So bleiben Licht und Mondsichel gleich, erst danach fliegt das
	# Schiff auf die schoene Seite herum.
	_fahrt_bis = _blick(_ende["hin"]).get_rotation_quaternion()
	var dort := Basis(_fahrt_bis) * alt if not woanders else neu.sonne # Ein anderer Stern scheint von anderswo.
	_fahrt_von = (Quaternion(dort, neu.sonne) if dort.dot(neu.sonne) > -0.999 else Quaternion(Vector3.UP, PI)) * _fahrt_bis
	var dreh := Basis(_fahrt_von) * _fahrt.transposed()
	_fahrt = Basis(_fahrt_von)
	lage = dreh * lage
	_kamera_lage = dreh * _kamera_lage
	_abstand_von = float(koerper[0]["radius"]) / tan(_winkel)
	wegweiser.ferne(0.0)
	Klang.musik(orts_werte(ziel_id)["musik"])
	Klang.effekt("ankunft")
	phase = ANKUNFT
	_t = 0.0
	_ankunft_schritt(0.0)
	print("ANGEKOMMEN %s" % ziel_id)
	angekommen.emit(ziel_id)


## Aus dem Punkt wird der Planet. Die Striche werden wieder zu Sternen.
func _ankunft_schritt(delta: float) -> void:
	var a := clampf(_t / DAUER_ANKUNFT, 0.0, 1.0)
	var davor := _fahrt
	_fahrt = Basis(_fahrt_von.slerp(_fahrt_bis, smoothstep(0.0, 0.62, a)))
	_kamera_lage = _fahrt * davor.transposed() * _kamera_lage
	_hin = -_fahrt.z
	var mitte: Vector3 = koerper[0]["ort"]
	var nah := mitte.distance_to(_ende["ort"])
	var e := 1.0 - pow(1.0 - a, 2.3)
	var d := exp(lerpf(log(maxf(_abstand_von, nah)), log(nah), e))
	himmel.ziehen(ort, mitte - _hin * d, minf(1.0, 6000.0 / d))
	var beim_stern := platz == system.stern
	himmel.ferne_zeigen(a > 0.34, a > 0.34 or beim_stern)
	himmel.warp(_hin, 0.75 * (1.0 - smoothstep(0.34, 0.80, a)), 0.0, smoothstep(0.34, 0.65, a), smoothstep(0.40, 0.85, a))
	var w := asin(clampf(float(koerper[0]["radius"]) / d, 0.0, 1.0))
	if beim_stern:
		var klein := Sterne.wunder(platz) != ""
		himmel.sonne_setzen(_hin, tan(w) / 0.2 if not klein else 0.012)
		wegweiser.sonne_w = w if not klein else 0.0024
	else:
		himmel.sonnenfleck.scale = Vector3.ONE * 2600.0 * maxf(smoothstep(0.34, 0.75, a), 0.01) * himmel.sonnenmass
	himmel.stern_nah(w)
	_lauf += delta * lerpf(1500.0, 200.0, smoothstep(0.0, 0.6, a))
	_striche_zeigen(lerpf(96.0, 3.0, smoothstep(0.1, 0.72, a)), 1.0 - smoothstep(0.30, 0.72, a), float(koerper[0]["radius"]) / d * 1.05)
	_striche.visible = a < 0.72
	wegweiser.ferne(smoothstep(0.6, 1.0, a))
	if felder.orte.size() > 0:
		felder.position = _hin * 2200.0 * pow(1.0 - a, 2.0)
	# Zuletzt dreht das Schiff etwas zur Seite, damit es den Planeten nicht verdeckt.
	var ende := Basis.from_euler(Vector3(_ende["nick"], _ende["gier"], 0))
	lage = Basis(_fahrt.get_rotation_quaternion().slerp(ende.get_rotation_quaternion(), smoothstep(0.35, 1.0, a)))
	# Der Antrieb laeuft nach und nach aus, statt am Ziel abzureissen.
	Klang.triebwerk(lerpf(2.6, ton(), smoothstep(0.0, 1.0, a)))
	if a >= 1.0:
		_warp_fertig()


func _warp_fertig() -> void:
	himmel.transform = Transform3D.IDENTITY
	himmel.ferne_zeigen(true, true)
	himmel.warp(_hin, 0.0, 0.0, 1.0, 1.0)
	himmel.sonnenfleck.scale = Vector3.ONE * 2600.0 * himmel.sonnenmass
	felder.position = Vector3.ZERO
	_striche.visible = false
	_staub_knoten.visible = true
	wegweiser.ferne(1.0)
	_gier = _ende["gier"]
	_nick = _ende["nick"]
	_kreis = 0.0
	phase = FLUG
	anhalten()
	_seit_ankunft = 0.0
	Klang.triebwerk(ton())
	if Sterne.ist_stern(platz):
		_fern_beginnen()


## Himmel und Boeden des Sterns, den das Schiff verlassen hat, werden nicht mehr gebraucht. Die der Sonne bleiben da.
func _aufraeumen() -> void:
	for art: String in _himmel_lager.keys():
		if Himmel.werte(art).get("system", system.stern) != system.stern and _himmel_lager[art] != himmel:
			(_himmel_lager[art] as Node).queue_free()
			_aufwaermen_boden.erase(_himmel_lager[art])
			_himmel_lager.erase(art)
	for id: String in _boden_lager.keys():
		if Sterne.stern_von(id) not in ["sonne", system.stern]:
			(_boden_lager[id]["gelaende"] as Node).queue_free()
			_aufwaermen_boden.erase(_boden_lager[id]["gelaende"])
			_boden_lager.erase(id)
	_zu_bauen = _zu_bauen.filter(func(id: String) -> bool: return Sterne.stern_von(id) in ["sonne", system.stern])
	for p: String in _vorrat.keys():
		if p.contains("sterne_") and not p.ends_with("sterne_%s.res" % Sterne.sternbild(system.stern)) or p.contains("nebel_") and not p.contains("nebel_" + system.stern):
			_vorrat.erase(p)


## Erde und Mond stehen am selben Himmel, auch Saturn und Enceladus. Dort fliegt das Schiff wirklich hinueber, nur sehr schnell.
func _huepfer_schritt(delta: float) -> void:
	var a := clampf(_t / _dauer_reise, 0.0, 1.0)
	var nach: Vector3 = _ende["ort"]
	ort = _von.lerp(nach, a * a * a * (a * (a * 6.0 - 15.0) + 10.0))
	var schwung := sin(PI * a)
	_lauf += delta * 1500.0 * schwung
	_striche_zeigen(4.0 + 50.0 * schwung, 0.8 * smoothstep(0.1, 0.5, schwung))
	himmel.warp(_hin, 0.25 * schwung * schwung, 0.0, 1.0, 1.0)
	wegweiser.ferne(1.0 - smoothstep(0.1, 0.4, schwung))
	var ende := Basis.from_euler(Vector3(_ende["nick"], _ende["gier"], 0))
	lage = Basis(_fahrt.get_rotation_quaternion().slerp(ende.get_rotation_quaternion(), smoothstep(0.6, 1.0, a)))
	Klang.triebwerk(lerpf(2.6, ton(), smoothstep(0.55, 1.0, a)))
	if a >= 1.0:
		_ankommen(ziel_id)
		_felder_tauschen(felder)
		_im_ring = true
		_brocken_im_ring()
		_warp_fertig()
		Klang.musik(orts_werte(ziel_id)["musik"])
		print("ANGEKOMMEN %s" % ziel_id)
		angekommen.emit(ziel_id)


static func _gier_aus(b: Basis) -> float:
	return atan2(b.z.x, b.z.z)


func _striche_zeigen(lang: float, staerke: float, scheibe := 0.0) -> void:
	_lauf = fposmod(_lauf, 900.0)
	_striche.visible = true
	_striche.global_transform = Transform3D(_fahrt, ort)
	_strich.set_shader_parameter("lauf", _lauf)
	_strich.set_shader_parameter("laenge", lang)
	_strich.set_shader_parameter("staerke", staerke)
	_strich.set_shader_parameter("scheibe", tan(_winkel) * 1.05 if phase in [SPRUNG, REISE] else scheibe)


func _blitz_zeigen(wo: Vector3, gross: float) -> void:
	_blitz_schein.visible = gross > 1.0
	_blitz_schein.position = wo
	_blitz_schein.scale = Vector3.ONE * maxf(gross, 0.1)


# ---------------------------------------------------------------- Landen und Starten

func _wasser(x: float, z: float) -> bool:
	return Gelaende.werte_fuer(boden_werte(boden_id()).get("gelaende", boden_id())).get("netz", boden_id()) == "erde" and gelaende.hoehe(x, z) < -59.6


## Wie uneben es rund um diese Stelle ist, in Metern.
func _uneben(x: float, z: float) -> float:
	var h := gelaende.hoehe(x, z)
	var u := 0.0
	for i in 8:
		var r := Vector2.from_angle(TAU * i / 8.0)
		u = maxf(u, absf(gelaende.hoehe(x + r.x * 6.0, z + r.y * 6.0) - h))
		u = maxf(u, absf(gelaende.hoehe(x + r.x * 14.0, z + r.y * 14.0) - h) * 0.4)
	return u


func _landung_beginnen() -> void:
	var b := _kurs_jetzt()
	var best := 1e9
	for weit: float in [90.0, 120.0, 150.0, 180.0, 215.0, 250.0, 300.0]:
		for quer: float in [0.0, -30.0, 30.0, -65.0, 65.0, -110.0, 110.0]:
			var p := ort + b * Vector3(quer, 0, -weit)
			if _wasser(p.x, p.z) or _wasser(p.x + 9.0, p.z) or _wasser(p.x - 9.0, p.z) or _wasser(p.x, p.z + 9.0) or _wasser(p.x, p.z - 9.0):
				continue
			var kosten := _uneben(p.x, p.z) + absf(quer) * 0.012 + absf(weit - 150.0) * 0.004
			if gelaende.im_schatten(p.x, p.z, himmel.sonne):
				kosten += 5.0
			for f in _funde:
				if (f[0] as Node3D).position.distance_to(Vector3(p.x, (f[0] as Node3D).position.y, p.z)) < 30.0:
					kosten += 50.0 # Nicht auf dem Rover landen.
			if kosten < best:
				best = kosten
				_lande_ort = p
	if best > 40.0:
		meldung.emit("Kein Platz zum Landen", "warnung")
		Klang.effekt("klick", 0.6)
		return
	var x := _lande_ort.x
	var z := _lande_ort.z
	var h := gelaende.hoehe(x, z)
	for i in 6:
		var r := Vector2.from_angle(TAU * i / 6.0) * 2.2
		h = maxf(h, gelaende.hoehe(x + r.x, z + r.y))
	_lande_ort.y = h + _fuss
	# Am Boden steht das Schiff so schraeg wie der Hang.
	var oben := gelaende.normale(x, z)
	var hin := (_lande_ort - ort)
	hin = (hin - oben * hin.dot(oben)).normalized()
	_lande_lage = Basis.looking_at(hin, oben)
	# Zuletzt steht die Kamera seitlich zur Sonne, dann ist das Schiff gut beleuchtet.
	_schau = Vector2(wrapf(atan2(himmel.sonne.x, himmel.sonne.z) + 0.7 - _gier_aus(_lande_lage), -PI, PI), 0.22)
	_von = ort
	_lage_von = lage
	_lande_dauer = clampf(ort.distance_to(_lande_ort) / 26.0, 6.5, 11.0)
	phase = LANDUNG
	_t = 0.0
	_gehoert_landung = false
	print("LANDUNG")


func _landung_schritt() -> void:
	var a := clampf(_t / _lande_dauer, 0.0, 1.0)
	var weg := 1.0 - pow(1.0 - clampf(a / 0.86, 0.0, 1.0), 2.4)
	var p := _von.lerp(_lande_ort, weg)
	# Erst bis dicht ueber den Platz gleiten, dann senkrecht aufsetzen.
	var schweben := _lande_ort.y + 15.0
	p.y = lerpf(_von.y, schweben, smoothstep(0.0, 0.74, a))
	p.y = maxf(p.y, gelaende.gipfel(p.x, p.z, 10.0) + 7.0 * (1.0 - smoothstep(0.70, 0.8, a)))
	p.y = lerpf(p.y, _lande_ort.y, smoothstep(0.76, 1.0, a))
	ort = p
	var hin := _lande_ort - _von
	var eben := Basis.from_euler(Vector3(0.10 * sin(PI * clampf(a / 0.8, 0.0, 1.0)), atan2(-hin.x, -hin.z), 0))
	var q := _lage_von.get_rotation_quaternion().slerp(eben.get_rotation_quaternion(), smoothstep(0.0, 0.30, a))
	lage = Basis(q.slerp(_lande_lage.get_rotation_quaternion(), smoothstep(0.80, 1.0, a)))
	_gier = _gier_aus(lage)
	if not _gehoert_landung and _lande_dauer - _t < 1.25:
		_gehoert_landung = true
		Klang.effekt("landung")
	if a > 0.80 and a < 0.99 and boden_id() != "europa" and fmod(_t, 0.12) < 0.035:
		_effekte.splittern(Vector3(ort.x, _lande_ort.y - _fuss + 0.3, ort.z) + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)), 0.9, 2, zeit)
	_schau_a = smoothstep(0.45, 1.0, a)
	if a >= 1.0:
		phase = GELANDET
		_t = 0.0
		_ruetteln = 0.35
		_schau_ruht = 9.0
		Klang.triebwerk(0.0)
		print("GELANDET %s" % boden_id())


## Am Boden dreht das Steuerkreuz den Blick rund ums Schiff. Ohne Taste wandert er langsam weiter.
func _gelandet_schritt(delta: float) -> void:
	ort = _lande_ort
	lage = _lande_lage
	_schau_a = 1.0
	if eingabe != Vector2.ZERO:
		_schau_ruht = 0.0
		_schau += Vector2(-eingabe.x * 1.1, eingabe.y * 0.6) * delta
		_schau.y = clampf(_schau.y, -0.12, 1.1)
	else:
		_schau_ruht += delta
		_schau.x += 0.07 * smoothstep(4.0, 7.0, _schau_ruht) * delta


func _start_beginnen() -> void:
	phase = START
	_t = 0.0
	_von = ort
	_lage_von = lage
	_schau.x = wrapf(_schau.x, -PI, PI)
	_start_hoch = maxf(34.0, gelaende.gipfel(ort.x, ort.z, 70.0) + 26.0 - ort.y)
	Klang.triebwerk(ton())
	Klang.effekt("schub", 0.8)
	print("ABGEHOBEN %s" % boden_id())


func _start_schritt(delta: float) -> void:
	var dauer := 3.4
	var a := clampf(_t / dauer, 0.0, 1.0)
	var eben := Basis.from_euler(Vector3(0.10 * a, _gier_aus(_lage_von), 0))
	lage = Basis(_lage_von.get_rotation_quaternion().slerp(eben.get_rotation_quaternion(), smoothstep(0.0, 0.5, a)))
	ort.y = _von.y + _start_hoch * a * a * (3.0 - 2.0 * a)
	var vor := -lage.z * TEMPO * smoothstep(0.55, 1.0, a) * delta
	ort += Vector3(vor.x, 0, vor.z)
	_schau_a = 1.0 - smoothstep(0.35, 1.0, a)
	if a < 0.25 and fmod(_t, 0.12) < 0.035:
		_effekte.splittern(_von + Vector3(randf_range(-2, 2), -_fuss + 0.3, randf_range(-2, 2)), 0.9, 2, zeit)
	if a >= 1.0:
		phase = FLUG
		_schau_a = 0.0
		_nick = 0.10
		_gier = _gier_aus(lage)


# ---------------------------------------------------------------- Bild

func _innen_erlaubt() -> bool:
	return not phase in [LANDUNG, GELANDET, START]


func _kamera_schau(blick: Transform3D) -> Transform3D:
	if _schau_a <= 0.0 or not phase in [LANDUNG, GELANDET, START]:
		return blick
	# Beim Landen und Starten schwenkt der Blick im Bogen um das Schiff herum, nie hindurch.
	var r := Basis.from_euler(Vector3(-_schau.y, _gier + _schau.x * _schau_a, 0))
	var wo := ort + Vector3.UP * 1.2 + r * Vector3(0, 0, 13.5)
	if gelaende != null:
		wo.y = maxf(wo.y, gelaende.hoehe(wo.x, wo.z) + 1.3)
	var schau := Transform3D(Basis.looking_at((ort + Vector3.UP * 1.6 - wo).normalized()), wo)
	return ueberblenden(blick, schau, smoothstep(0.0, 0.4, _schau_a))


func _darstellen(delta: float) -> void:
	if fern:
		_fern_bild(delta)
	super(delta)
	if _streckung != 1.0:
		_schiff.basis = _schiff.basis * Basis.from_scale(Vector3(1.0 - 0.02 * minf(_streckung, 12.0), 1.0 - 0.02 * minf(_streckung, 12.0), _streckung))
	var glut := 1.0
	match phase:
		WENDE: glut = 1.0 + 1.5 * (_t / _dauer_wende)
		SPRUNG, HUEPFER: glut = 2.5
		REISE: glut = 1.8 + 0.15 * sin(zeit * 31.0)
		GELANDET: glut = 0.0
		LANDUNG: glut = 1.0 - 0.6 * smoothstep(0.5, 1.0, _t / _lande_dauer)
		START: glut = 1.4
	if phase == FLUG:
		# Bei wenig Tempo sind auch die Flammen klein.
		for f in _flammen:
			f.scale *= lerpf(0.25, 1.0, clampf(absf(gas) * 3.0, 0.0, 1.0))
	if glut != 1.0:
		for f in _flammen:
			f.scale = Vector3.ONE * maxf(2.4 * glut * float(schiff["flamme"]), 0.001)
		(_rumpf.material_override as ShaderMaterial).set_shader_parameter("glut", 0.25 + glut)


func _marken(delta: float, blick: Transform3D) -> void:
	super(delta, blick)
	wegweiser.folgen(blick.origin, wo() + blick.origin - ort, smoothstep(0.0, 0.6, _seit_ankunft) if phase in [FLUG, WENDE] and ebene < 0 else 0.0, orts_werte(_schild_von(ziel_id) if fern else ziel_id)["name"] if phase == WENDE else (orts_werte(_anvisiert)["name"] if _anvisiert != "" else ""))
	_randpfeile(delta, blick)
	_rahmen.visible = false # Hier wird nichts gejagt.
	if phase != FLUG:
		_kreuz.visible = false


## Die naechsten Ziele, damit man auch weiss, was neben, ueber oder hinter dem Schiff liegt.
func _randpfeile(delta: float, blick: Transform3D) -> void:
	if not Einstellungen.pfeile or phase != FLUG or ebene >= 0 or _wechsel >= 0.0 or wegweiser == null or not wegweiser.visible:
		wegweiser.pfeile.weg()
		return
	_pfeil_rest -= delta
	if _pfeil_rest <= 0.0 or _pfeil_platz != platz:
		_pfeil_rest = 0.5
		_pfeil_platz = platz
		_pfeil_ziele = pfeilziele()
	if not wegweiser.pfeile.mitdrehen(blick.basis, delta):
		return
	var von := wo() + blick.origin - ort
	var liste: Array[Array] = []
	for z in _pfeil_ziele:
		if z[0] == "k": # Koerper gleich hier am Ort
			var k := koerper[z[1]]
			var zu: Vector3 = (k["ort"] as Vector3) - von
			liste.append([k["name"], zu.normalized(), asin(clampf(float(k["radius"]) / zu.length(), 0.0, 1.0)), k["name"] == orts_werte(_anvisiert).get("name", "")])
		elif _woanders(z[1]) or wegweiser.richtungen.has(z[1]):
			liste.append([orts_werte(z[1])["name"], _richtung_zu(z[1]).normalized(), 0.0, z[1] == _anvisiert or z[1] == _stern_an])
	wegweiser.pfeile.zeigen(liste)


## ["k", Nummer des Koerpers] oder ["z", Kennung], die naechsten zuerst. Zwischen den Sternen sind es die Nachbarsterne und immer die Sonne.
func pfeilziele() -> Array[Array]:
	var l: Array[Array] = []
	if zwischen_sternen() or system.stern == "aussen":
		if system.stern != "aussen":
			l.append(["z", system.stern])
		for s: String in _nachbarsterne().slice(0, 4):
			l.append(["z", s])
		if _nachbarn.has("sonne") and not ["z", "sonne"] in l:
			l.append(["z", "sonne"])
		return l
	var weit := {}
	for n: String in wegweiser.richtungen:
		if n != platz and orts_werte(n).has("name"):
			weit[["z", n]] = entfernung(n)
	for i in koerper.size():
		# Monde zeigt nur, wer bei ihnen ist. Von weitem zaehlt der Planet.
		if not fern or i == 0 and not wegweiser.richtungen.has(platz):
			weit[["k", i]] = _km_bis(i)
	l.assign(weit.keys())
	l.sort_custom(func(a: Array, b: Array) -> bool: return weit[a] < weit[b])
	if system.stern != "sonne": # Bei fremden Sternen auch zu den Nachbarn und immer nach Hause
		l = l.slice(0, Randpfeile.ANZAHL - 1)
		for s in _nachbarsterne().slice(0, clampi(Randpfeile.ANZAHL - 1 - l.size(), 0, 3)):
			l.append(["z", s])
		if not ["z", "sonne"] in l:
			l.append(["z", "sonne"])
	return l.slice(0, Randpfeile.ANZAHL)


func _nachbarsterne() -> Array:
	var namen: Array = _nachbarn.keys()
	namen.sort_custom(func(a: String, b: String) -> bool: return _lj_bis(a) < _lj_bis(b))
	return namen


# ---------------------------------------------------------------- Anzeige

func ortsname() -> String:
	if phase in [WENDE, SPRUNG, REISE, HUEPFER]:
		return "Kurs:  %s" % orts_werte(ziel_id)["name"]
	if fern and not am_stern:
		return "Weltraum"
	return koerper[unter]["name"] if ebene >= 0 else orts_werte(platz)["name"]


## Was OK gerade sofort tut: [Kennung, Worte]. Leer = nichts.
func ok_tat() -> Array:
	if _wechsel >= 0.0:
		return []
	if phase == GELANDET:
		return ["abheben", "Abheben"]
	if phase != FLUG:
		return []
	if ebene >= 0:
		if fester_boden():
			return ["landen", "Landen"]
		return ["tiefer", "Tiefer hinab"] if ebene + 1 < (koerper[unter]["ebenen"] as Array).size() else []
	if anvisiert() != "":
		return ["warp:" + anvisiert(), "Warp %s" % zu(anvisiert())]
	var i := _davor() if not fern else -1
	if i < 0 or (koerper[i]["ebenen"] as Array).is_empty():
		return []
	var fest: bool = not boden_werte(koerper[i]["ebenen"][0]).get("weich", false)
	return ["hinab:%d" % i, "Hinab zum Boden" if fest else "Hinab in die Wolken"]


static func zu(id: String) -> String:
	return ZU[id] if ZU.has(id) else Sterne.zu(id)


static func _bis(id: String) -> String:
	return "bis %s" % (orts_werte(id)["name"] if id != "aussen" else "zum Aussichtspunkt")


func anzeige() -> Array[String]:
	if phase in [WENDE, SPRUNG, REISE, HUEPFER]:
		return [_warp_rest(), _bis(ziel_id)]
	if phase == ANKUNFT:
		return [_warp_rest(), _bis(ziel_id)]
	if phase != FLUG or _wechsel >= 0.0:
		return ["", ""]
	if ebene >= 0:
		var h := maxf(ort.y - gelaende.hoehe(ort.x, ort.z), 0.0)
		return ["Höhe  %d m" % (snappedi(roundi(h), 10) if h > 20.0 else snappedi(roundi(h), 5)), ""]
	if _stern_an != "":
		return [_weit_text(_lj_bis(_stern_an) * Sterne.LJ_KM) if fern else _lichtjahre(_lj_bis(_stern_an)), "bis %s" % orts_werte(_stern_an)["name"]]
	if _anvisiert != "" or fern:
		var id := _anvisiert if _anvisiert != "" else platz
		return [_weit_text(entfernung(id)), "bis %s" % orts_werte(id)["name"]]
	var i := _davor()
	if i >= 0:
		return [_weit_text(_km_bis(i)), "bis %s" % koerper[i]["name"]]
	i = naechster()
	return [_weit_text(_km_bis(i)), "über %s" % koerper[i]["name"]]


## Waehrend des Warps zaehlt die Entfernung herunter, vom Sprung an bis zur Ankunft. Beim Ende passt sie zu der Zahl, die danach dort steht.
func _warp_rest() -> String:
	if phase == ANKUNFT:
		# So, wie das Bild waechst, bis zu der Zahl, die gleich nach der Ankunft dort steht.
		var bis := maxf(koerper[0]["ort"].distance_to(_ende["ort"]) * _massstab() - float(orts_werte(platz).get("rand", _radius_km(platz))), 1.0) if platz != "aussen" else Sterne.LJ_KM
		var e := 1.0 - pow(1.0 - clampf(_t / DAUER_ANKUNFT, 0.0, 1.0), 2.3)
		return _rund(minf(exp(lerpf(log(maxf(_rest_km, bis)), log(bis), e)), _rest_km))
	if phase == HUEPFER:
		var a := clampf(_t / _dauer_reise, 0.0, 1.0)
		return _rund(_warp_km * (1.0 - a * a * a * (a * (a * 6.0 - 15.0) + 10.0)))
	var t := 0.0 if phase == WENDE else (_t if phase == SPRUNG else DAUER_SPRUNG + _t)
	var s := clampf(t / (DAUER_SPRUNG + _dauer_reise), 0.0, 1.0)
	_rest_km = maxf(_warp_km * (1.0 - 0.985 * s * s * (3.0 - 2.0 * s)), 0.0)
	return _rund(_rest_km)


## Sinnvoll gerundet: hoechstens drei Ziffern, die etwas sagen.
static func _rund(km: float) -> String:
	if km >= 0.1 * Sterne.LJ_KM:
		var lj := km / Sterne.LJ_KM
		if lj < 1.0:
			return ("%.2f Lichtjahre" % lj).replace(".", ",")
		return Sonnensystem.lichtjahre(snappedf(lj, 0.1) if lj < 100.0 else float(_ziffern(lj)))
	if km >= 1e9:
		return ("%.1f" % (km / 1e9)).replace(".", ",") + " Mrd. km" if km < 1e10 else "%s Mrd. km" % punkte_zahl(_ziffern(km / 1e9))
	if km >= 1e7:
		return "%s Mio. km" % punkte_zahl(_ziffern(km / 1e6))
	if km >= 1e6:
		return ("%.1f" % (km / 1e6)).replace(".", ",") + " Mio. km"
	return "%s km" % punkte_zahl(_ziffern(km))


static func _ziffern(w: float) -> int:
	var stufe := 1
	while w / stufe >= 1000.0:
		stufe *= 10
	return snappedi(roundi(w), stufe)


## Ohne Nachkommastellen, ausser bei wenigen Lichtjahren.
static func _weit_text(km: float) -> String:
	if km >= 0.1 * Sterne.LJ_KM:
		var lj := km / Sterne.LJ_KM
		return ("%.2f Lichtjahre" % lj).replace(".", ",") if lj < 1000.0 else "%s Lichtjahre" % punkte_zahl(roundi(lj))
	if km >= 1e6:
		return "%s Mio. km" % punkte_zahl(roundi(km / 1e6))
	var stufe := 1 if km < 1000.0 else (10 if km < 20000.0 else (100 if km < 200000.0 else 1000))
	return "%s km" % punkte_zahl(snappedi(roundi(km), stufe))


func notiz() -> String:
	return "Freier Flug, zuletzt %s%s, besucht %s" % [platz, "" if ebene < 0 else "/" + boden_id(), "/".join(PackedStringArray(besucht))]
