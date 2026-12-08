class_name PantallaTienda
extends VBoxContainer

# PANTALLA DE LA TIENDA. VA A LA IZQUIERDA: A LA DERECHA QUEDA LA ISLA DEL FONDO, QUE MUESTRA EN VIVO LO QUE SE MIRA
# (EL METAL EN EL BLOQUE, LA ESTELA CON EL BLOQUE RODANDO, EL CIELO EN LA AURORA).
# ARRIBA LOS CRISTALES; LUEGO TRES PESTAÑAS (BLOQUE, ESTELA, CIELO), UNA REJILLA DE TARJETAS CON MUESTRA DE COLOR,
# NOMBRE Y PRECIO O ESTADO, Y ABAJO EL DETALLE DE LA ELEGIDA CON SU DESCRIPCIÓN Y EL BOTÓN DE COMPRAR O USAR

const CLASES := ["metal", "estela", "cielo"]

var menu: Control
var primero: Button
var _cristales: Label
var _pestanas := {}        # CLASE -> Button
var _rejilla: GridContainer
var _nombre: Label
var _desc: Label
var _accion: Button
var _falta: Label
var _clase := "metal"
var _vista := 0            # LA TARJETA ELEGIDA DE LA CLASE ACTUAL

func _init(m: Control) -> void:
	menu = m
	add_theme_constant_override("separation", 14)
	alignment = BoxContainer.ALIGNMENT_CENTER
	_cristales = menu._texto("", 26)
	_cristales.add_theme_color_override("font_color", Color(0.72, 0.92, 1.0))
	add_child(_cristales)
	var ayuda: Label = menu._texto(Idioma.t("tienda_ayuda"), 15)
	ayuda.add_theme_color_override("font_color", Estilo.TENUE)
	add_child(ayuda)
	# PESTAÑAS
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 8)
	for clase in CLASES:
		var b: Button = menu._boton(Idioma.t("clase_" + clase), _elegir_clase.bind(clase), Vector2(150, 48), 20)
		fila.add_child(b)
		_pestanas[clase] = b
		if primero == null:
			primero = b
	add_child(fila)
	# TARJETAS
	_rejilla = GridContainer.new()
	_rejilla.columns = 3
	_rejilla.add_theme_constant_override("h_separation", 10)
	_rejilla.add_theme_constant_override("v_separation", 10)
	add_child(menu._centrado(_rejilla))
	# DETALLE
	_nombre = menu._texto("", 26)
	_nombre.add_theme_font_override("font", Estilo.FUERTE)
	add_child(_nombre)
	_desc = menu._texto("", 17)
	_desc.add_theme_color_override("font_color", Color(0.78, 0.86, 0.96))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(520, 48)
	add_child(_desc)
	_accion = menu._boton("", _al_accion, Vector2(280, 56), 22)
	add_child(menu._centrado(_accion))
	_falta = menu._texto("", 15)
	_falta.add_theme_color_override("font_color", Color(1.0, 0.7, 0.55))
	add_child(_falta)
	add_child(menu._centrado(menu._boton(Idioma.t("volver"), _salir, Vector2(220, 52))))

# AL ENTRAR: LA PESTAÑA DEL BLOQUE CON EL METAL QUE YA SE USA
func abrir() -> void:
	_elegir_clase("metal")

func _elegir_clase(clase: String) -> void:
	_clase = clase
	_vista = Tienda.puesta(clase)
	for c in CLASES:
		menu._tenir(_pestanas[c], Color(0.6, 0.9, 1.0) if c == clase else Color(0.35, 0.42, 0.55))
	_llenar()
	_mostrar_vista()

func _llenar() -> void:
	for hijo in _rejilla.get_children():
		_rejilla.remove_child(hijo)
		hijo.queue_free()
	var lista := Tienda.lista(_clase)
	for i in lista.size():
		_rejilla.add_child(_tarjeta(i))
	_pintar()

# TARJETA: MUESTRA DE COLOR ARRIBA, NOMBRE Y DEBAJO EL PRECIO, "TUYO" O "EN USO"
func _tarjeta(i: int) -> Button:
	var cosa: Dictionary = Tienda.lista(_clase)[i]
	var t: Button = menu._boton("", _elegir.bind(i), Vector2(176, 118), 18)
	var dentro := VBoxContainer.new()
	dentro.alignment = BoxContainer.ALIGNMENT_CENTER
	dentro.add_theme_constant_override("separation", 4)
	dentro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dentro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var muestra := _muestra(i)
	dentro.add_child(menu._centrado(muestra))
	var nombre: Label = menu._texto(Idioma.t(cosa["id"]), 17)
	dentro.add_child(nombre)
	var estado: Label = menu._texto("", 14)
	estado.name = "Estado"
	dentro.add_child(estado)
	t.add_child(dentro)
	t.set_meta("i", i)
	return t

# LA MUESTRA: METAL = DOS TONOS DEL METAL; ESTELA = PUNTOS DE SU COLOR; CIELO = DEGRADADO DE SU AURORA
func _muestra(i: int) -> Control:
	var caja := TextureRect.new()
	caja.custom_minimum_size = Vector2(96, 40)
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	caja.stretch_mode = TextureRect.STRETCH_SCALE
	var g := Gradient.new()
	match _clase:
		"metal":
			var p: Dictionary = Pieles.LISTA[i]
			g.set_color(0, p["claro"])
			g.set_color(1, p["oscuro"])
		"estela":
			var e: Dictionary = Tienda.ESTELAS[i]
			if not e.has("color"):
				g.set_color(0, Color(0.15, 0.18, 0.25))
				g.set_color(1, Color(0.15, 0.18, 0.25))
			elif e["id"] == "estela_arcoiris":
				g.set_color(0, Color.from_hsv(0.0, 0.7, 1.0))
				g.set_color(1, Color.from_hsv(0.8, 0.7, 1.0))
				for k in 4:
					g.add_point((k + 1) / 5.0, Color.from_hsv((k + 1) / 5.0 * 0.8, 0.7, 1.0))
			else:
				g.set_color(0, Color(e["color"], 0.2))
				g.set_color(1, e["color"])
		"cielo":
			var c: Dictionary = Tienda.CIELOS[i]
			var a: Array = Ambiente.AURORA_MENU if not c.has("a") else [c["a"], c["b"]]
			g.set_color(0, Color(0.02, 0.04, 0.1))
			g.set_color(1, a[1])
			g.add_point(0.5, a[0])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 96
	tex.height = 8
	caja.texture = tex
	return caja

func _elegir(i: int) -> void:
	_vista = i
	_pintar()
	_mostrar_vista()

# CÓMO SE VE CADA TARJETA Y EL DETALLE DE LA ELEGIDA
func _pintar() -> void:
	_cristales.text = "❄  %s   (★ + ◆)" % Idioma.num(Tienda.cristales()) + ("   ·   " + Idioma.t("todo_libre_si") if Tienda.todo_libre() else "")
	var lista := Tienda.lista(_clase)
	for t: Button in _rejilla.get_children():
		var i: int = t.get_meta("i")
		var estado: Label = t.find_child("Estado", true, false)
		var precio := int(lista[i]["precio"])
		if Tienda.puesta(_clase) == i:
			estado.text = "✓ " + Idioma.t("puesto")
			estado.add_theme_color_override("font_color", Color(0.55, 1.0, 0.75))
		elif Tienda.tiene(_clase, i):
			estado.text = Idioma.t("tuyo")
			estado.add_theme_color_override("font_color", Color(0.65, 0.85, 1.0))
		else:
			estado.text = "❄ %d" % precio
			estado.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4) if Tienda.cristales() >= precio else Color(0.6, 0.62, 0.7))
		var color := Color(1.0, 1.0, 1.0) if i == _vista else Color(0.3, 0.36, 0.48)
		menu._tenir(t, color)
	var cosa: Dictionary = lista[_vista]
	_nombre.text = Idioma.t(cosa["id"])
	_desc.text = Idioma.t("desc_" + cosa["id"])
	_falta.text = ""
	var precio_v := int(cosa["precio"])
	if Tienda.puesta(_clase) == _vista:
		_accion.text = "✓ " + Idioma.t("puesto")
		menu._tenir(_accion, Color(0.5, 1.0, 0.75))
	elif Tienda.tiene(_clase, _vista):
		_accion.text = Idioma.t("poner")
		menu._tenir(_accion, Color(0.6, 0.85, 1.0))
	else:
		_accion.text = "%s   ❄ %d" % [Idioma.t("comprar"), precio_v]
		var alcanza := Tienda.cristales() >= precio_v
		menu._tenir(_accion, Color(1.0, 0.85, 0.35) if alcanza else Color(0.45, 0.5, 0.6))
		if not alcanza:
			_falta.text = Idioma.t("te_faltan") % (precio_v - Tienda.cristales())

func _al_accion() -> void:
	if not Tienda.tiene(_clase, _vista):
		if not Tienda.comprar(_clase, _vista):
			return
	Tienda.poner(_clase, _vista)
	_pintar()
	_mostrar_vista()

# LA ISLA DEL FONDO MUESTRA LO QUE SE ESTÁ MIRANDO (AUNQUE NO SEA TUYO)
func _mostrar_vista() -> void:
	var v: Vitrina = menu._vitrina
	if v == null:
		return
	v.poner_metal(_vista if _clase == "metal" else Pieles.elegida())
	v.mostrar_estela(_vista if _clase == "estela" else -1)
	var a: Array = []
	if _clase == "cielo":
		var c: Dictionary = Tienda.CIELOS[_vista]
		if c.has("a"):
			a = [c["a"], c["b"]]
	if v.ambiente:
		v.ambiente.mostrar_cielo(a if _clase == "cielo" else Tienda.colores_cielo())

# AL SALIR TODO VUELVE A LO QUE DE VERDAD ESTÁ PUESTO
func cerrar() -> void:
	var v: Vitrina = menu._vitrina
	if v:
		v.poner_metal(Pieles.elegida())
		v.mostrar_estela(-1)
	if v and v.ambiente:
		v.ambiente.mostrar_cielo(Tienda.colores_cielo())

func _salir() -> void:
	cerrar()
	menu._mostrar("principal")
