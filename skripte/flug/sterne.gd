class_name Sterne
extends RefCounted
## Andere Sterne mit ihren Planeten. Orte, Entfernungen und Helligkeiten: HYG-Katalog (Hipparcos, Gliese), Umlaufbahnen: Open Exoplanet
## Catalogue und die Entdeckerarbeiten (CREDITS.md). Wie die Planeten aussehen, weiss niemand: Karten, Farben und Landschaften sind
## erfunden, und das sagt der Bordcomputer auch. Wo auf ihrer Bahn die Planeten gerade stehen, ist nur geschaetzt.

const LJ := 9.4607304725808e12
const SONNE_KM := 695700.0
const ERDE_KM := 6371.0
## Radius eines Sterns im Raum des Spiels
const GROSS := 1100.0

## Kennung: [Name, Rektaszension, Deklination (Grad), Lichtjahre, scheinbare Helligkeit, Temperatur, Radius in Sonnen, Art, Satz des Bordcomputers]
const STERNE := {
	"proxima": ["Proxima Centauri", 217.4289, -62.6795, 4.25, 11.13, 2990.0, 0.154, "Roter Zwerg", "Unser nächster Nachbarstern. Er ist so schwach, dass man ihn von der Erde aus nicht mit bloßem Auge sieht."],
	"alphacen": ["Alpha Centauri A", 219.9021, -60.8340, 4.34, 0.01, 5790.0, 1.22, "Gelber Stern, Doppelstern", "Dieser Stern ähnelt unserer Sonne sehr. Mit Alpha Centauri B umkreist er einen gemeinsamen Mittelpunkt."],
	"barnard": ["Barnards Stern", 269.4521, 4.6934, 5.96, 9.54, 3195.0, 0.187, "Roter Zwerg", "Kein anderer Stern zieht so schnell über unseren Himmel. Vier kleine Planeten umkreisen ihn."],
	"sirius": ["Sirius", 101.2872, -16.7161, 8.60, -1.44, 9900.0, 1.71, "Weißer Stern mit Weißem Zwerg", "Der hellste Stern an unserem Nachthimmel. Neben ihm steht ein winziger Begleiter, ein ausgebrannter Stern."],
	"epseri": ["Epsilon Eridani", 53.2327, -9.4583, 10.49, 3.72, 5080.0, 0.74, "Orangefarbener Stern", "Ein junger Nachbar der Sonne. Um ihn kreisen ein Riesenplanet und viel Staub."],
	"ross128": ["Ross 128", 176.9350, 0.8046, 11.01, 11.12, 3190.0, 0.197, "Roter Zwerg", "Ein ruhiger Roter Zwerg. Solche ruhigen Sterne sind gute Nachbarn für einen Planeten."],
	"kygni": ["61 Cygni A", 316.7219, 38.7494, 11.40, 5.20, 4450.0, 0.67, "Orangefarbener Doppelstern", "An diesem Stern hat Friedrich Bessel 1838 als Erster die Entfernung zu einem Stern gemessen."],
	"prokyon": ["Prokyon", 114.8255, 5.2250, 11.46, 0.40, 6530.0, 2.05, "Heller Stern mit Weißem Zwerg", "Auch Prokyon hat einen Weißen Zwerg als Begleiter, so wie Sirius."],
	"tauceti": ["Tau Ceti", 26.0172, -15.9375, 11.91, 3.49, 5340.0, 0.79, "Gelber Stern", "Ein sonnenähnlicher Stern ganz in der Nähe. Ob er Planeten hat, ist noch umstritten."],
	"luyten": ["Luytens Stern", 111.8521, 5.2258, 12.35, 9.84, 3380.0, 0.293, "Roter Zwerg", "Im Jahr 2017 haben Menschen von Norwegen aus Musik zu diesem Stern gefunkt."],
	"teegarden": ["Teegardens Stern", 43.2537, 16.8813, 12.50, 15.08, 2900.0, 0.107, "Roter Zwerg", "Dieser schwache Zwerg wurde erst 2003 entdeckt, obwohl er so nah ist."],
	"gliese876": ["Gliese 876", 343.3197, -14.2637, 15.24, 10.16, 3130.0, 0.376, "Roter Zwerg", "Vier Planeten ziehen hier ihre Bahn. Drei davon laufen im gleichen Takt."],
	"altair": ["Altair", 297.6958, 8.8683, 16.73, 0.76, 7650.0, 1.80, "Weißer Stern", "Altair dreht sich in nur rund neun Stunden einmal um sich selbst. Davon ist er an den Polen plattgedrückt."],
	"wega": ["Wega", 279.2347, 38.7837, 25.04, 0.03, 9600.0, 2.50, "Weißer Stern", "In etwa 12000 Jahren wird Wega unser neuer Nordstern sein."],
	"fomalhaut": ["Fomalhaut", 344.4127, -29.6222, 25.13, 1.17, 8590.0, 1.84, "Weißer Stern", "Um Fomalhaut liegt ein riesiger Ring aus Staub. Dort könnten einmal Planeten entstehen."],
	"pollux": ["Pollux", 116.3290, 28.0262, 33.78, 1.16, 4770.0, 9.1, "Oranger Riese", "Pollux ist ein alter Stern und schon zum Riesen aufgebläht. Er hat einen großen Planeten."],
	"arktur": ["Arktur", 213.9154, 19.1824, 36.72, -0.05, 4290.0, 25.4, "Oranger Riese", "So ähnlich wird unsere Sonne aussehen, wenn sie in Milliarden Jahren alt wird."],
	"trappist": ["TRAPPIST-1", 346.6223, -5.0413, 40.5, 18.80, 2570.0, 0.119, "Roter Zwerg", "Sieben Planeten, alle ungefähr so groß wie die Erde. Der Stern selbst ist kaum größer als Jupiter."],
	"capella": ["Capella", 79.1723, 45.9980, 42.80, 0.08, 4970.0, 12.0, "Zwei gelbe Riesen", "Was wie ein Stern aussieht, sind zwei Riesen, die sich dicht umkreisen."],
	"pegasi": ["51 Pegasi", 344.3666, 20.7688, 50.6, 5.45, 5790.0, 1.24, "Gelber Stern", "Hier wurde 1995 der erste Planet bei einem sonnenähnlichen Stern gefunden. Dafür gab es den Nobelpreis."],
	"aldebaran": ["Aldebaran", 68.9802, 16.5093, 66.6, 0.87, 3900.0, 45.0, "Roter Riese", "Aldebaran ist das Auge des Stiers. In ihn würde unsere Sonne rund 90000-mal hineinpassen."],
	"polaris": ["Polarstern", 37.9546, 89.2641, 433.0, 1.97, 6000.0, 46.0, "Gelber Überriese", "Der Polarstern steht fast genau über dem Nordpol der Erde. Darum zeigt er immer nach Norden."],
	"beteigeuze": ["Beteigeuze", 88.7929, 7.4071, 550.0, 0.45, 3600.0, 700.0, "Roter Überriese", "Stünde dieser Riese an der Stelle unserer Sonne, läge die Erde in seinem Inneren. Eines Tages explodiert er."],
	"rigel": ["Rigel", 78.6345, -8.2016, 863.0, 0.18, 12100.0, 78.0, "Blauer Überriese", "Rigel leuchtet viele Zehntausend Mal heller als die Sonne. Darum sehen wir ihn trotz der großen Entfernung."],
}
## Nebel und das Schwarze Loch in der Mitte der Milchstrasse. Spalten wie bei STERNE, statt des Radius die halbe Breite des Bilds in Lichtjahren
## (beim Loch der Radius in Kilometern). Die Helligkeit ist die der ganzen Wolke und wird nicht gebraucht.
const WUNDER := {
	"helix": ["Helixnebel", 337.4108, -20.8372, 655.0, 7.6, 25000.0, 2.7, "Nebel um einen sterbenden Stern", "Ein Stern wie unsere Sonne hat hier seine Hülle abgeworfen. In der Mitte glüht noch sein kleiner Rest."],
	"orion": ["Orionnebel", 83.8221, -5.3911, 1344.0, 4.0, 25000.0, 6.0, "Geburtsort von Sternen", "Hier entstehen gerade neue Sterne. Den Nebel sieht man von der Erde aus sogar mit bloßem Auge."],
	"ring": ["Ringnebel", 283.3962, 33.0292, 2500.0, 8.8, 25000.0, 1.0, "Nebel um einen sterbenden Stern", "Die abgeworfene Hülle eines alten Sterns. In etwa fünf Milliarden Jahren wird unsere Sonne so ähnlich enden."],
	"krebs": ["Krebsnebel", 83.6331, 22.0145, 6500.0, 8.4, 25000.0, 5.5, "Überrest einer Sternexplosion", "Im Jahr 1054 sahen Menschen in China diesen Stern explodieren. Sein Rest dreht sich 30-mal in der Sekunde."],
	"saeulen": ["Säulen der Schöpfung", 274.7000, -13.8408, 6500.0, 6.0, 7000.0, 3.0, "Staubsäulen im Adlernebel", "Türme aus Gas und Staub, mehrere Lichtjahre hoch. In ihrem Inneren entstehen neue Sterne."],
	"carina": ["Carinanebel", 159.2458, -58.6167, 7600.0, 6.5, 9000.0, 8.0, "Kosmische Klippen aus Staub", "Was wie ein Gebirge aussieht, ist Staub. Die höchsten Gipfel sind rund sieben Lichtjahre hoch."],
	"sgra": ["Sagittarius A*", 266.4168, -29.0078, 26700.0, 99.0, 5000.0, 12700000.0, "Schwarzes Loch, Mitte der Milchstraße", "Vier Millionen Mal so schwer wie die Sonne. Aus dem schwarzen Kreis kommt nicht einmal Licht heraus."],
}
## Hier kommt der zweite Satz des Bordcomputers: was echt ist und was nicht.
const WUNDER_EHRLICH := {
	"nebel": "Das Bild ist ein echtes Teleskopfoto. Wie tief die Wolke in den Raum reicht, ist nur geschätzt.",
	"loch": "So biegt die Schwerkraft das Licht wirklich. Die Gasscheibe ist hier viel heller gezeichnet, als sie ist.",
}
const LJ_KM := 9.4607304725808e12
## Halbe Breite eines Nebels und Radius des Lochs im Raum des Spiels. Beim Loch haelt das Schiff Abstand von LOCH_NAH Metern.
const NEBEL_GROSS := 2200.0
const LOCH_GROSS := 190.0
const LOCH_NAH := 1100.0
## Kennung: [Stern, Name, Abstand in AE, Umlauf in Tagen, Temperatur, Radius in Sonnen, Art, Satz]
const BEGLEITER := {
	"alphacen_b": ["alphacen", "Alpha Centauri B", 23.4, 29200.0, 5260.0, 0.86, "Orangefarbener Stern", "Der kleinere der beiden Sterne. Für einen Umlauf brauchen sie zusammen 80 Jahre."],
	"sirius_b": ["sirius", "Sirius B", 19.8, 18300.0, 25000.0, 0.0084, "Weißer Zwerg", "So groß wie die Erde, aber so schwer wie die Sonne. Ein Teelöffel davon würde Tonnen wiegen."],
	"kygni_b": ["kygni", "61 Cygni B", 84.0, 246000.0, 4080.0, 0.60, "Orangefarbener Stern", "Die beiden Sterne von 61 Cygni brauchen fast 700 Jahre für einen Umlauf."],
	"prokyon_b": ["prokyon", "Prokyon B", 15.0, 14900.0, 7700.0, 0.0123, "Weißer Zwerg", "Der Rest eines Sterns, der einmal größer war als Prokyon selbst."],
	"s2": ["sgra", "S2", 970.0, 5850.0, 25000.0, 7.0, "Blauer Stern am Schwarzen Loch", "In nur 16 Jahren umrundet S2 das Schwarze Loch. So hat man es gewogen. Dafür gab es 2020 den Nobelpreis."],
	"capella_b": ["capella", "Capella B", 0.74, 104.0, 5730.0, 8.8, "Gelber Riese", "Der zweite Riese von Capella. Ein Umlauf dauert nur 104 Tage."],
}
## Kennung: [Stern, Name, Abstand in AE, Umlauf in Tagen, Radius in km, Karte, Farbe, Luftsaum (schwarz = keine Luft), Boden (Rezept), Farbe des Bodens, Art, Satz im Weltraum, Satz am Boden]
const PLANETEN := {
	"proxima_d": ["proxima", "Proxima d", 0.0289, 5.12, 5100.0, "fremd_fels", Vector3(1.0, 0.86, 0.76), Color.BLACK, "fels", Vector3(0.95, 0.78, 0.68), "Kleiner heißer Planet", "Nur ein Viertel so schwer wie die Erde. Ein Jahr dauert hier fünf Tage.", ""],
	"proxima_b": ["proxima", "Proxima b", 0.0486, 11.18, 6800.0, "fremd_wueste", Vector3(0.92, 0.86, 0.88), Color(0.75, 0.42, 0.34), "wueste", Vector3(0.80, 0.66, 0.66), "Etwa so schwer wie die Erde", "Der nächste Planet außerhalb unseres Sonnensystems. Hier könnte es flüssiges Wasser geben, sicher ist das nicht.", "Der Stern steht hier wohl immer an derselben Stelle: ewiger Tag auf der einen Seite, ewige Nacht auf der anderen."],
	"barnard_d": ["barnard", "Barnard d", 0.0188, 2.34, 4300.0, "fremd_wueste", Vector3(0.86, 0.66, 0.60), Color.BLACK, "fels", Vector3(0.92, 0.62, 0.50), "Kleiner heißer Planet", "Der innerste der vier Planeten. Ein Jahr dauert hier nur gut zwei Tage.", ""],
	"barnard_b": ["barnard", "Barnard b", 0.0229, 3.15, 4500.0, "fremd_fels", Vector3(1.12, 0.92, 0.78), Color.BLACK, "fels", Vector3(1.05, 0.82, 0.66), "Kleiner heißer Planet", "Ungefähr 125 Grad heiß, obwohl sein Stern so schwach leuchtet. Er steht ihm sehr nah.", ""],
	"barnard_c": ["barnard", "Barnard c", 0.0274, 4.12, 4700.0, "fremd_wueste", Vector3(0.78, 0.74, 0.76), Color.BLACK, "mond", Vector3(0.88, 0.72, 0.62), "Kleiner Gesteinsplanet", "Leichter als die Erde, schwerer als der Mars.", ""],
	"barnard_e": ["barnard", "Barnard e", 0.0381, 6.74, 4000.0, "fremd_fels", Vector3(0.82, 0.84, 0.92), Color.BLACK, "mond", Vector3(0.74, 0.76, 0.82), "Kleiner Gesteinsplanet", "Nur knapp ein Fünftel so schwer wie die Erde. So kleine Planeten findet man selten.", ""],
	"epseri_b": ["epseri", "Epsilon Eridani b", 3.53, 2670.0, 71000.0, "fremd_gas", Vector3(1.0, 0.86, 0.72), Color(0.62, 0.48, 0.34), "gas", Vector3(1.0, 0.92, 0.82), "Gasriese ohne Boden", "Etwa so schwer wie Jupiter. Er heißt auch Ägir, nach einem Riesen aus der nordischen Sage.", "Unter dir liegt nur Gas, das immer dichter wird."],
	"ross128_b": ["ross128", "Ross 128 b", 0.0496, 9.87, 7000.0, "fremd_meer", Vector3(1.05, 0.90, 0.80), Color(0.52, 0.56, 0.78), "meer", Vector3(1.05, 0.86, 0.72), "Etwas schwerer als die Erde", "Ein milder Planet, vielleicht um die 20 Grad. Ob es Meere gibt, weiß noch niemand.", "Rotes Licht statt gelbem: So könnte ein Tag unter einem Roten Zwerg aussehen."],
	"luyten_c": ["luyten", "Luyten c", 0.0365, 4.72, 6900.0, "fremd_wueste", Vector3(1.10, 0.74, 0.52), Color.BLACK, "fels", Vector3(1.20, 0.80, 0.56), "Heißer Gesteinsplanet", "Seinem Stern so nah, dass es dort kochend heiß ist.", ""],
	"luyten_b": ["luyten", "Luyten b", 0.0911, 18.65, 9000.0, "fremd_meer", Vector3(0.86, 1.0, 1.02), Color(0.36, 0.62, 0.82), "meer", Vector3(0.82, 0.92, 0.92), "Knapp dreimal so schwer wie die Erde", "An diesen Planeten war die Musik aus Norwegen gerichtet. Sie kommt um das Jahr 2030 dort an.", "Alles wiegt hier vermutlich mehr als zu Hause."],
	"teegarden_b": ["teegarden", "Teegarden b", 0.0259, 4.91, 6700.0, "fremd_meer", Vector3(1.10, 1.0, 0.82), Color(0.72, 0.58, 0.42), "meer", Vector3(1.12, 0.92, 0.66), "Fast so schwer wie die Erde", "Er gehört zu den erdähnlichsten Planeten, die bisher gefunden wurden.", "So nah am Stern dauert ein Jahr nur fünf Tage."],
	"teegarden_c": ["teegarden", "Teegarden c", 0.0455, 11.42, 6500.0, "fremd_eis", Vector3(1.0, 0.92, 0.86), Color(0.44, 0.50, 0.62), "schnee", Vector3(1.0, 0.90, 0.84), "Kühler Gesteinsplanet", "Etwa so schwer wie die Erde, aber viel kälter, vielleicht minus 50 Grad.", ""],
	"teegarden_d": ["teegarden", "Teegarden d", 0.0791, 26.13, 6000.0, "fremd_eis", Vector3(0.80, 0.88, 1.0), Color.BLACK, "eis", Vector3(0.80, 0.86, 0.98), "Eiskalter kleiner Planet", "Erst 2024 entdeckt. Sein Stern ist zu schwach, um ihn zu wärmen.", ""],
	"gliese876_d": ["gliese876", "Gliese 876 d", 0.0218, 1.94, 11500.0, "fremd_glut", Vector3(1.25, 1.0, 0.9), Color(0.62, 0.24, 0.10), "glut", Vector3(1.35, 0.60, 0.34), "Große heiße Gesteinswelt", "Eine Supererde: fast siebenmal so schwer wie unsere Erde.", "Mehrere Hundert Grad. Vielleicht fließt hier flüssiges Gestein."],
	"gliese876_c": ["gliese876", "Gliese 876 c", 0.136, 30.1, 74000.0, "fremd_gas", Vector3(1.0, 0.94, 0.90), Color(0.55, 0.50, 0.52), "gas", Vector3(0.96, 0.92, 0.98), "Gasriese ohne Boden", "Er braucht 30 Tage für einen Umlauf, sein Nachbar genau doppelt so lange.", "Wolken bis zum Horizont."],
	"gliese876_b": ["gliese876", "Gliese 876 b", 0.2186, 61.1, 78000.0, "fremd_gas", Vector3(0.56, 0.84, 1.24), Color(0.40, 0.56, 0.74), "gas", Vector3(0.72, 0.92, 1.12), "Gasriese ohne Boden", "Mehr als doppelt so schwer wie Jupiter. Falls er Monde hat, könnte es dort Wasser geben.", "Wolken bis zum Horizont."],
	"gliese876_e": ["gliese876", "Gliese 876 e", 0.334, 124.7, 25000.0, "fremd_gas", Vector3(0.56, 0.88, 0.98), Color(0.42, 0.74, 0.86), "gas", Vector3(0.52, 0.90, 1.10), "Eisriese ohne festen Boden", "Ähnlich groß wie der Uranus.", "Wolken bis zum Horizont."],
	"pollux_b": ["pollux", "Pollux b", 1.64, 589.6, 78000.0, "fremd_gas", Vector3(1.10, 0.80, 0.60), Color(0.72, 0.42, 0.24), "gas", Vector3(1.12, 0.80, 0.56), "Gasriese ohne Boden", "Mindestens doppelt so schwer wie Jupiter. Er heißt auch Thestias.", "Warme Wolken unter einem riesigen orangen Stern."],
	"trappist_b": ["trappist", "TRAPPIST-1 b", 0.01155, 1.51, 7110.0, "fremd_fels", Vector3(0.62, 0.50, 0.46), Color.BLACK, "fels", Vector3(0.62, 0.50, 0.46), "Heißer dunkler Fels", "Messungen mit dem James-Webb-Teleskop sprechen für dunklen Fels ohne Luft. Rund 230 Grad auf der Tagseite.", ""],
	"trappist_c": ["trappist", "TRAPPIST-1 c", 0.0158, 2.42, 6990.0, "fremd_fels", Vector3(1.05, 0.88, 0.78), Color.BLACK, "fels", Vector3(1.0, 0.82, 0.72), "Heißer Gesteinsplanet", "Fast so groß wie die Erde und rund 100 Grad heiß. Dichte Luft hat er wohl nicht.", ""],
	"trappist_d": ["trappist", "TRAPPIST-1 d", 0.02228, 4.05, 5020.0, "fremd_wueste", Vector3(1.0, 0.92, 0.80), Color(0.60, 0.42, 0.30), "wueste", Vector3(1.05, 0.90, 0.74), "Kleiner als die Erde", "Zwischen Erde und Mars in der Größe. Bekommt etwas mehr Licht als die Erde.", "Von hier aus sind die Nachbarplaneten kleine Scheiben am Himmel."],
	"trappist_e": ["trappist", "TRAPPIST-1 e", 0.02928, 6.10, 5860.0, "fremd_meer", Vector3(1.0, 0.94, 0.94), Color(0.46, 0.58, 0.82), "meer", Vector3(1.0, 0.86, 0.80), "Fast so groß wie die Erde", "Von allen sieben könnte er der Erde am ähnlichsten sein. Ob er Luft und Wasser hat, wird gerade untersucht.", "Vielleicht sieht es hier so aus, vielleicht ganz anders."],
	"trappist_f": ["trappist", "TRAPPIST-1 f", 0.03853, 9.21, 6660.0, "fremd_meer", Vector3(0.80, 0.96, 1.12), Color(0.42, 0.62, 0.86), "schnee", Vector3(0.86, 0.94, 1.06), "Kühl, vielleicht mit viel Wasser", "Etwas größer als die Erde, aber leichter gebaut. Ein Teil davon könnte Wasser oder Eis sein.", ""],
	"trappist_g": ["trappist", "TRAPPIST-1 g", 0.04688, 12.35, 7190.0, "fremd_eis", Vector3(0.94, 0.92, 0.96), Color(0.44, 0.50, 0.66), "eis", Vector3(0.92, 0.90, 0.96), "Der größte der sieben", "Er ist der größte der sieben und wahrscheinlich gefroren.", ""],
	"trappist_h": ["trappist", "TRAPPIST-1 h", 0.06193, 18.77, 4810.0, "fremd_eis", Vector3(0.74, 0.82, 0.98), Color.BLACK, "eis", Vector3(0.70, 0.78, 0.94), "Klein und eiskalt", "Der äußerste der sieben. Hier sind es ungefähr minus 100 Grad.", ""],
	"pegasi_b": ["pegasi", "51 Pegasi b", 0.052, 4.23, 85000.0, "fremd_gas", Vector3(1.0, 0.66, 0.48), Color(0.86, 0.42, 0.20), "gas", Vector3(1.15, 0.66, 0.44), "Glühend heißer Gasriese", "Ein heißer Jupiter: halb so schwer wie Jupiter, aber dicht am Stern und rund 1000 Grad heiß.", "Glühende Wolken. Ein echtes Schiff würde hier schmelzen."],
}
## Boeden: Landschaft, Sonne (steckt fertig in der Landschaftskarte), Himmel [Horizont, Zenit, unten, Schein] oder leer = schwarzer Himmel, Steinfarbe
const REZEPTE := {
	"fels": ["merkur", Vector3(0.86, 0.34, -0.38), [], 0.00005, {"kornkraft": 0.8, "kornmass": 51.0}],
	"mond": ["mond", Vector3(-0.62, 0.36, -0.45), [], 0.00005, {"kornkraft": 0.7, "kornmass": 53.0}],
	"glut": ["venusboden", Vector3(-0.45, 0.80, -0.40), [Color(0.34, 0.12, 0.06), Color(0.05, 0.03, 0.04), Color(0.26, 0.09, 0.04), Color(0.60, 0.30, 0.14)], 0.00002, {"kornkraft": 0.5, "kornmass": 47.0, "dunst": Vector2(200, 1200), "rand": Vector2(1400, 1600)}],
	"wueste": ["mars", Vector3(0.55, 0.62, 0.45), [Color(0.66, 0.40, 0.32), Color(0.22, 0.14, 0.18), Color(0.60, 0.36, 0.28), Color(0.85, 0.50, 0.34)], 0.00001, {"kornkraft": 0.45, "kornmass": 47.0, "dunst": Vector2(150, 1500), "rand": Vector2(1400, 1600)}],
	"meer": ["erde", Vector3(-0.62, 0.42, -0.45), [Color(0.80, 0.62, 0.56), Color(0.26, 0.26, 0.46), Color(0.72, 0.56, 0.52), Color(1.0, 0.62, 0.42)], 0.00001, {"kornkraft": 0.35, "kornmass": 43.0, "dunst": Vector2(250, 1550), "rand": Vector2(1400, 1600)}],
	"eis": ["enceladus", Vector3(-0.60, 0.40, 0.52), [], 0.00006, {"kornkraft": 0.35, "kornmass": 39.0}],
	"schnee": ["pluto", Vector3(-0.62, 0.36, 0.42), [Color(0.42, 0.42, 0.52), Color(0.08, 0.09, 0.17), Color(0.38, 0.38, 0.48), Color(0.62, 0.42, 0.34)], 0.00001, {"kornkraft": 0.35, "kornmass": 43.0, "dunst": Vector2(250, 1550), "rand": Vector2(1400, 1600)}],
	"gas": ["jupiter", Vector3(-0.70, 0.42, -0.30), [Color(0.84, 0.70, 0.60), Color(0.24, 0.22, 0.32), Color(0.78, 0.64, 0.54), Color(1.0, 0.72, 0.50)], 0.00003, {"kornkraft": 0.0, "dunst": Vector2(100, 1150)}],
}
const ZU := {"polaris": "zum Polarstern", "barnard": "zu Barnards Stern", "luyten": "zu Luytens Stern", "teegarden": "zu Teegardens Stern", "sonne": "zur Sonne", "helix": "zum Helixnebel", "orion": "zum Orionnebel", "ring": "zum Ringnebel", "krebs": "zum Krebsnebel", "carina": "zum Carinanebel", "saeulen": "zu den Säulen", "sgra": "zu Sagittarius A*", "aussen": "nach draußen"}
const SONNENORT := ["Sonne", "Gelber Stern", "Unsere Sonne. Über eine Million Erden würden hineinpassen. Näher heran als hier wäre es viel zu heiß."]

static var _orte := {}
static var _himmel := {}
static var _boeden := {}
static var _gelaende := {}
## Ausgedachte Sterne der Milchstrasse (milchstrasse.gd), sobald jemand nach ihnen fragt: Stern -> Zeile, Stern -> Planeten
static var _zeilen := {}
static var _planeten := {}
## Der Blick von aussen auf die ganze Milchstrasse
const AUSSEN := ["Milchstraße von außen", 0.0, 0.0, 0.0, 99.0, 5500.0, Milchstrasse.HALB, "Blick auf unsere ganze Galaxie", "Das ist unsere Heimat: über 100 Milliarden Sterne. Selbst das Licht braucht 100.000 Jahre von einem Rand zum anderen."]
const AUSSEN_EHRLICH := "So weit draußen war noch niemand. Das Bild haben Forscher aus Messungen zusammengesetzt."


## Alle Tabellen in der Form, die erkundung.gd, himmel.gd und gelaende.gd fuer die Planeten der Sonne benutzen.
static func _bauen() -> void:
	if not _orte.is_empty():
		return
	_stern_ort("sonne", SONNENORT[0], "sonne", 5772.0, 1.0, 0.0, SONNENORT[1], SONNENORT[2])
	for id: String in STERNE:
		var s: Array = STERNE[id]
		_stern_ort(id, s[0], id, s[5], s[6], 0.0, s[7], s[8])
	for id: String in WUNDER:
		_wunder_ort(id, WUNDER[id])
	for id: String in BEGLEITER:
		var b: Array = BEGLEITER[id]
		_stern_ort(id, b[1], b[0], b[4], b[5], b[2], b[6], b[7])
	for id: String in PLANETEN:
		_planet_ort(id, PLANETEN[id])
	_wunder_ort("aussen", AUSSEN)


## Rechnet einen ausgedachten Stern aus, sobald ihn jemand braucht. Unmoegliche Kennungen bleiben unbekannt.
static func _besorgen(id: String) -> void:
	_bauen()
	if not Milchstrasse.ist(id):
		return
	var stern := Milchstrasse.sternteil(id)
	if _zeilen.has(stern) or not Milchstrasse.gueltig(stern):
		return
	var s := Milchstrasse.zeile(stern)
	_zeilen[stern] = s
	_planeten[stern] = Milchstrasse.planeten(stern, s)
	_stern_ort(stern, s[0], stern, s[5], s[6], 0.0, s[7], s[8])
	_orte[stern]["ehrlich"] = Milchstrasse.EHRLICH
	for p: String in _planeten[stern]:
		_planet_ort(p, _planeten[stern][p])
		_orte[p]["ehrlich"] = Milchstrasse.EHRLICH_PLANET


## Die Planeten eines Sterns: Kennung -> Zeile
static func planeten(stern: String) -> Dictionary:
	_besorgen(stern)
	if _planeten.has(stern):
		return _planeten[stern]
	var erg := {}
	for id: String in PLANETEN:
		if PLANETEN[id][0] == stern:
			erg[id] = PLANETEN[id]
	return erg


static func _stern_ort(id: String, name_: String, stern: String, temp: float, radius: float, ae: float, art: String, satz: String) -> void:
	var f := farbe(temp)
	_orte[id] = {"name": name_, "himmel": "s_" + id, "musik": "saturn" if temp < 4500.0 else ("orbit" if temp < 7000.0 else "eis"), "art": art, "fakt": satz, "system": stern,
		"koerper": [[name_, "haupt", radius * SONNE_KM, []]]}
	var licht := Vector3(f.r, f.g, f.b)
	var h := {"stern": temp, "radius": clampf(GROSS * pow(radius, 0.12), 1010.0, 1700.0), "hin": Vector3(0.40, -0.17, -0.90), "sonne": Vector3(0.40, -0.17, -0.90), "licht": f, "system": stern,
		"schein": licht * 0.20, "stein_a": Vector3(0.44, 0.42, 0.40), "stein_b": Vector3(0.36, 0.36, 0.37)}
	if ae <= 0.0:
		h["ohne_sonne"] = true
	else: # Ein Begleiter: Der Hauptstern steht als Sonne am Himmel.
		var s := zeile(stern)
		h.merge({"sonne": Vector3(-0.70, 0.30, -0.52), "licht": farbe(s[5]), "kern": kern(s[6], ae) if not WUNDER.has(stern) else 0.012, "dunkel": stern == "sgra"}, true)
	_himmel["s_" + id] = h


static func _wunder_ort(id: String, s: Array) -> void:
	var loch := id == "sgra"
	var art := "loch" if loch else ("nebel" if id != "aussen" else "galaxie")
	var gross := LOCH_NAH if loch else (NEBEL_GROSS if id != "aussen" else Milchstrasse.HALB * Milchstrasse.MASS)
	var km: float = float(s[6]) * (LOCH_NAH / LOCH_GROSS if loch else LJ_KM)
	_orte[id] = {"name": s[0], "himmel": "s_" + id, "musik": "pluto" if loch else ("eis" if id in ["ring", "helix"] else "orbit"), "art": s[7], "fakt": s[8], "ehrlich": WUNDER_EHRLICH[art] if id != "aussen" else AUSSEN_EHRLICH, "system": id,
		"koerper": [[s[0] if id != "aussen" else "Milchstraße", "haupt", km, []]], "rand": float(s[6]) if loch else 0.0}
	var f := farbe(s[5])
	var licht: Vector3 = {"orion": Vector3(0.9, 0.5, 0.6), "ring": Vector3(0.6, 0.6, 0.7), "helix": Vector3(0.8, 0.5, 0.4), "krebs": Vector3(0.5, 0.75, 0.7), "carina": Vector3(0.9, 0.6, 0.4), "saeulen": Vector3(0.7, 0.6, 0.6), "sgra": Vector3(0.9, 0.6, 0.35), "aussen": Vector3(0.7, 0.75, 1.0)}[id]
	_himmel["s_" + id] = {"stern": s[5], "wunder": art, "bild": id, "radius": gross, "hin": Vector3(0.40, -0.17, -0.90), "sonne": Vector3(0.40, -0.17, -0.90), "ohne_sonne": true, "licht": f, "system": id,
		"dunkel": true, "schein": licht * 0.30, "stein_a": Vector3(0.44, 0.42, 0.40), "stein_b": Vector3(0.36, 0.36, 0.37)}


## Wer seinem Stern so nah ist, den haelt die Schwerkraft fest: Er zeigt ihm immer dieselbe Seite. Wie schnell sich die anderen drehen,
## weiss niemand. Erfunden: Riesen wie der Jupiter, der Rest wie die Erde.
static func stunden(p: Array) -> float:
	return 0.0 if float(p[3]) < 60.0 else (10.0 if p[8] == "gas" else 24.0)


static func _planet_ort(id: String, p: Array) -> void:
	var s := zeile(p[0])
	var f := farbe(s[5])
	var gas: bool = p[8] == "gas"
	var rezept: Array = REZEPTE[p[8]]
	var licht := Vector3.ONE.lerp(Vector3(f.r, f.g, f.b), 0.45) # Unter einem roten Stern ist alles roetlich.
	var ton: Vector3 = p[6] * licht
	var luft: Color = p[7]
	var satz: String = p[11]
	_orte[id] = {"name": p[1], "himmel": "x_" + id, "musik": {"glut": "glut", "wueste": "mars", "meer": "orbit", "eis": "eis", "schnee": "pluto", "gas": "jupiter", "mond": "mond", "fels": "glut"}[p[8]],
		"art": p[10] + ("" if gas else ", Landen möglich"), "fakt": satz, "system": p[0], "koerper": [[p[1], "haupt", p[4], [id]]]}
	var zufall := hash(id)
	var grund := (ton * 0.5).lerp(Vector3(0.4, 0.38, 0.36), 0.4)
	var h := {"karte": p[5], "ton": ton, "radius": 1650.0 if gas and p[4] > 40000.0 else 1180.0, "hin": Vector3(0.40, -0.17, -0.90), "dreh": float(zufall % 360), "hell": 1.05,
		"sonne": Vector3(-0.70, 0.25 + 0.03 * (zufall / 360 % 8), 0.10 + 0.05 * (zufall / 3600 % 7)), "licht": f, "kern": kern(s[6], p[2]), "system": p[0],
		"schein": Vector3(0.10, 0.10, 0.11) + Vector3(luft.r, luft.g, luft.b) * 0.22, "stein_a": grund, "stein_b": grund * 0.82}
	h["stunden"] = stunden(p)
	if luft != Color.BLACK:
		h["dunst"] = luft
	if gas:
		h["flach"] = 0.95
	_himmel["x_" + id] = h
	var bh := {"sonne": rezept[1], "licht": f, "kern": h["kern"], "system": p[0], "stein_a": h["stein_a"], "stein_b": h["stein_b"], "schein": Vector3(0.11, 0.10, 0.11)}
	var g := {"netz": rezept[0], "bild": rezept[0], "ton": p[9] * licht, "kruemmung": rezept[3]}
	g.merge(rezept[4])
	if not (rezept[2] as Array).is_empty():
		var dom := []
		for c: Color in rezept[2]:
			var mischung := c.lerp(Color(luft.r, luft.g, luft.b) * 0.9, 0.35 if luft != Color.BLACK else 0.0)
			dom.append(Color(mischung.r, mischung.g, mischung.b))
		if gas:
			for i in 3:
				dom[i] = Color(minf(dom[i].r * g["ton"].x, 1.0), minf(dom[i].g * g["ton"].y, 1.0), minf(dom[i].b * g["ton"].z, 1.0))
		bh["dom"] = dom
		bh["schein"] = Vector3(dom[0].r, dom[0].g, dom[0].b) * 0.5
		if g.has("dunst"):
			g["dunstfarbe"] = dom[0]
	_himmel["x_%s_boden" % id] = bh
	_gelaende[id] = g
	_boeden[id] = {"himmel": "x_%s_boden" % id, "weich": gas, "fakt": p[12], "erfunden": true}


static func ort(id: String) -> Dictionary:
	_besorgen(id)
	return _orte.get(id, {})


static func himmel(art: String) -> Dictionary:
	_besorgen(art.substr(2)) # Himmel heissen s_<Stern> oder x_<Planet>
	return _himmel.get(art, {})


static func boden(id: String) -> Dictionary:
	_besorgen(id)
	return _boeden.get(id, {})


static func gelaende(id: String) -> Dictionary:
	_besorgen(id)
	return _gelaende.get(id, {})


## Zu welchem Stern ein Ort gehoert. Alles Unbekannte gehoert zur Sonne.
static func stern_von(id: String) -> String:
	return ort(id).get("system", "sonne")


static func ist_stern(id: String) -> bool:
	return himmel("s_" + id).has("stern")


## "nebel", "loch", "galaxie" oder leer
static func wunder(id: String) -> String:
	return himmel("s_" + id).get("wunder", "")


## Alles, wohin man ausserhalb des eigenen Systems fliegen kann, ohne die Sonne.
static func alle() -> Array[String]:
	var l: Array[String] = []
	l.assign(STERNE.keys() + WUNDER.keys())
	return l


static func zeile(stern: String) -> Array:
	_besorgen(stern)
	if _zeilen.has(stern):
		return _zeilen[stern]
	return STERNE[stern] if STERNE.has(stern) else (WUNDER[stern] if WUNDER.has(stern) else AUSSEN)


static func zu(id: String) -> String:
	return ZU.get(id, "zu %s" % ort(id).get("name", ""))


## Wie gross ein Stern aus diesem Abstand als Lichtfleck gemalt wird. Sehr ferne sieht man noch als hellen Punkt.
static func kern(radius: float, ae: float) -> float:
	return maxf(radius * SONNE_KM / (ae * Sonnensystem.AE) / 0.2, 0.012)


static func punktfarbe(id: String) -> Color:
	if BEGLEITER.has(id):
		return farbe(BEGLEITER[id][4])
	const GRUND := {"fremd_fels": Color(0.80, 0.74, 0.68), "fremd_wueste": Color(1.0, 0.70, 0.46), "fremd_glut": Color(1.0, 0.52, 0.32), "fremd_meer": Color(0.52, 0.74, 1.0), "fremd_eis": Color(0.86, 0.94, 1.0), "fremd_gas": Color(1.0, 0.88, 0.72)}
	var p: Array = PLANETEN[id] if PLANETEN.has(id) else planeten(Milchstrasse.sternteil(id))[id]
	var g: Color = GRUND[p[5]]
	var t: Vector3 = p[6]
	return Color(minf(g.r * t.x, 1.0), minf(g.g * t.y, 1.0), minf(g.b * t.z, 1.0))


## Planeten eines Sterns, in Worten
static func planetenzahl(stern: String) -> String:
	return planetenworte(planeten(stern).size())


static func planetenworte(n: int) -> String:
	return "" if n == 0 else (", ein Planet" if n == 1 else ", %d Planeten" % n)


## Farbe eines Sterns nach seiner Temperatur, kraeftiger als in Wirklichkeit.
static func farbe(temp: float) -> Color:
	const STUFEN := [[2500.0, Color(1.0, 0.42, 0.16)], [3300.0, Color(1.0, 0.52, 0.24)], [4300.0, Color(1.0, 0.68, 0.38)], [5300.0, Color(1.0, 0.80, 0.54)], [5800.0, Color(1.0, 0.84, 0.62)],
		[6600.0, Color(1.0, 0.95, 0.86)], [7700.0, Color(0.88, 0.92, 1.0)], [10000.0, Color(0.70, 0.82, 1.0)], [12500.0, Color(0.56, 0.72, 1.0)], [26000.0, Color(0.52, 0.68, 1.0)]]
	for i in range(1, STUFEN.size()):
		if temp <= STUFEN[i][0]:
			return (STUFEN[i - 1][1] as Color).lerp(STUFEN[i][1], clampf((temp - STUFEN[i - 1][0]) / (STUFEN[i][0] - STUFEN[i - 1][0]), 0.0, 1.0))
	return STUFEN[-1][1]


## Ort eines Sterns in Lichtjahren im Himmelsnetz (y = Himmelspol), die Sonne steht in der Mitte.
static func platz(stern: String) -> Vector3:
	if stern == "sonne":
		return Vector3.ZERO
	if Milchstrasse.ist(stern):
		return Milchstrasse.in_himmel(Milchstrasse.stelle(stern))
	if stern == "aussen":
		return Milchstrasse.in_himmel(Milchstrasse.AUSSICHT)
	var s := zeile(stern)
	var a := deg_to_rad(s[1])
	var d := deg_to_rad(s[2])
	return Vector3(cos(d) * cos(a), sin(d), -cos(d) * sin(a)) * float(s[3])


## Die Mitte eines Systems. Beim Blick von aussen ist das die Mitte der Milchstrasse, nicht der Aussichtspunkt.
static func mitte(stern: String) -> Vector3:
	return platz(stern) if stern != "aussen" else Milchstrasse.in_himmel(Vector3.ZERO)


## Welche fertigen Sternbilder am Himmel stehen (netze/sterne_...res). Fuer ausgedachte Orte gibt es drei ausgedachte Himmel.
static func sternbild(stern: String) -> String:
	if not Milchstrasse.ist(stern):
		return stern
	var o := Milchstrasse.stelle(stern)
	var r := Vector2(o.x, o.y).length()
	return "innen" if r < 9000.0 else ("fern" if r < 38000.0 else "rand")


static func lichtjahre(a: String, b: String) -> float:
	return platz(a).distance_to(platz(b))
