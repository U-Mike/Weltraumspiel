extends Seite
## Modell, Android, CPU, Grafikchip.

var _blatt := 0


func start() -> void:
	_zeichnen()


func aktion(n: String) -> void:
	if n == "links" or n == "rechts" or n == "ok":
		_blatt = 1 - _blatt
		_zeichnen()
	else:
		super(n)


func _zeichnen() -> void:
	leeren()
	kopf("Geräte-Infos  %d / 2" % (_blatt + 1), "Links / Rechts: Blatt wechseln     Zurück: Menü")
	var g := Geraet.geraet()
	if _blatt == 0:
		zeile(0, "Hersteller", "%s (%s)" % [g.get("hersteller", "?"), g.get("marke", "?")])
		zeile(1, "Modell", str(g.get("modell", "?")), AKZENT)
		zeile(2, "Gerät / Produkt", "%s / %s" % [g.get("geraet", "?"), g.get("produkt", "?")])
		zeile(3, "Android", "%s  (API %d)" % [g.get("android", "?"), int(g.get("api", 0))], AKZENT)
		zeile(4, "Sicherheitsstand", str(g.get("patch", "?")))
		zeile(5, "Build", str(g.get("build", "?")))
		zeile(6, "Android TV", "%s   Leanback %s" % [ja(bool(g.get("tv", false))), ja(bool(g.get("leanback", false)))])
		zeile(7, "RAM", "%d MB, davon frei %d MB" % [int(g.get("ram_mb", 0)), int(g.get("ram_frei_mb", 0))])
		zeile(8, "Speicher", "%d MB, davon frei %d MB" % [int(g.get("speicher_mb", 0)), int(g.get("speicher_frei_mb", 0))])
		zeile(9, "Sparsames Gerät", ja(bool(g.get("wenig_ram", false))))
		zeile(10, "App-Version", str(g.get("version", "?")))
	else:
		var c := Geraet.grafikchip()
		zeile(0, "Prozessor", ("%s  %s" % [g.get("soc", ""), g.get("plattform", "")]).strip_edges() + "  (%s)" % g.get("hardware", "?"), AKZENT)
		zeile(1, "Kerne", "%d   %s   %d MHz" % [int(g.get("kerne", 0)), g.get("cpu_teile", ""), int(g.get("mhz", 0))])
		zeile(2, "CPU-Typen", ", ".join(PackedStringArray(g.get("abis", []))), AKZENT)
		zeile(3, "App läuft in", "64 Bit" if bool(g.get("prozess64", false)) else "32 Bit", AKZENT)
		zeile(4, "Kernel", str(g.get("kernel", "?")))
		zeile(5, "Grafikchip", "%s  %s" % [c.get("hersteller", ""), c.get("chip", c.get("fehler_gl", "?"))], AKZENT)
		zeile(6, "OpenGL", str(c.get("version", "?")))
		zeile(7, "Größte Textur", str(int(c.get("max_textur", 0))))
		zeile(8, "ASTC-Texturen", ja(bool(c.get("astc", false))), jafarbe(bool(c.get("astc", false))))
		zeile(9, "Multiview (3D-Hilfe)", ja(bool(c.get("multiview", false))), jafarbe(bool(c.get("multiview", false))))
		zeile(10, "Vulkan", ja(bool(g.get("vulkan", false))))
	haupt.stereo.ui_neu()
