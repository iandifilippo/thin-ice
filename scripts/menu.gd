extends Control

# MENÚ DE THIN ICE: PANTALLA PRINCIPAL, MODOS (familias.gd), SUS PAQUETES, SELECCIÓN DE NIVEL, TIENDA Y AJUSTES.
# TODO SE ARMA AQUÍ CON CÓDIGO, CON LOS MISMOS BOTONES DE HIELO DEL JUEGO (estilo.gd)

# EL JUEGO SE CARGA AL ABRIR EL MENÚ Y NO AL HACER CLIC
const JUEGO := preload("res://escenas/juego.tscn")
# LOS MODOS SON LOS PAQUETES DE niveles.gd MÁS "mios" (LOS DEL JUGADOR)
static var MODOS: Array = Niveles.paquetes() + ["mios"]
const TITULO := "THIN ICE"
const BARRA_ABAJO := 44.0   # FRANJA LIBRE ABAJO: AHÍ VIVE EL TEXTO DEL VOLUMEN (musica.gd)

static var _niveles_desde := "paquetes"   # A QUÉ PANTALLA VUELVE LA LISTA DE NIVELES (MIS NIVELES SE ABRE DESDE LA PRINCIPAL)
static var _abrir_ajustes := false   # AL CAMBIAR DE IDIOMA EL MENÚ SE RECARGA Y VUELVE A AJUSTES

var fundido: Fundido
var _pantallas := {}          # NOMBRE -> PANTALLA
var _foco := {}               # NOMBRE -> EL BOTÓN QUE TOMA EL FOCO AL ABRIRLA
var _actual := ""
var _rejilla_niveles: GridContainer
var _titulo_niveles: Label
var _nombre_nivel: Label
var _miniatura: Miniatura        # EL DIBUJO CHIQUITO DEL NIVEL SEÑALADO
var _pagina := 0                 # LOS NIVELES VAN DE A 30 POR PÁGINA
var _fila_paginas: HBoxContainer
var _texto_pagina: Label
var _desc_modo: Label            # DE QUÉ VA EL MODO SEÑALADO (DEBAJO DE LAS TARJETAS)
var _vitrina: Vitrina
var _vol_musica: Label
var _vol_efectos: Label
var _caja: VBoxContainer
var _fila_mios: HBoxContainer   # BOTONES QUE SOLO SALEN EN "MIS NIVELES"
var _elegido := -1              # EL NIVEL SOBRE EL QUE ESTÁ EL MOUSE O EL FOCO
var _boton_pantalla: Button
var _titulo: Label
var _lema: Control
var _botones_opcion := {}       # NOMBRE DE LA OPCIÓN -> SU BOTÓN EN AJUSTES
var _boton_borrar: Button
var _borrar_armado := false     # BORRAR EL PROGRESO PIDE DOS CLICS

var _titulo_paquetes: Label
var _rejilla_paquetes: GridContainer
var _desc_paquete: Label
var _familia: Dictionary
var _tienda: PantallaTienda
var _actual_antes := ""
var _boton_libre: Button
var _sombra_izq: Control      # OSCURECE LA IZQUIERDA EN LA PANTALLA PRINCIPAL (AHÍ VA EL MENÚ)
var _sombra_toda: Control     # OSCURECE TODO EN LAS DEMÁS PANTALLAS

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_crear_fondo()
	Opciones.aplicar(get_viewport())
	get_viewport().size_changed.connect(_ajustar)
	_armar()
	# VA DE ÚLTIMO PARA QUEDAR ENCIMA DE TODO
	fundido = Fundido.new()
	add_child(fundido)
	await _precalentar_juego()
	fundido.aclarar()

# ARMA (O VUELVE A ARMAR) TODAS LAS PANTALLAS. AL CAMBIAR EL IDIOMA O BORRAR EL PROGRESO SE LLAMA OTRA VEZ:
# SOLO SE REHACEN LOS TEXTOS, EL FONDO 3D SIGUE IGUAL (ANTES SE RECARGABA LA ESCENA ENTERA Y SE TRABABA)
func _armar() -> void:
	if _caja:
		_caja.queue_free()
	_pantallas.clear()
	_foco.clear()
	_botones_opcion.clear()
	# LA CAJA VA SUELTA (NO DENTRO DE UN CONTENEDOR): ASÍ _ajustar PUEDE ACHICARLA Y CENTRARLA.
	# UN CONTENEDOR LE DEVOLVERÍA EL TAMAÑO NORMAL Y EL MENÚ SE SALDRÍA DE LA PANTALLA
	var caja := VBoxContainer.new()
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.add_theme_constant_override("separation", 10)
	add_child(caja)
	if fundido:
		move_child(caja, fundido.get_index())
	_caja = caja
	# CUANDO CAMBIA LO QUE HAY ADENTRO (OTRA PANTALLA, MÁS NIVELES) SE VUELVE A MEDIR
	caja.minimum_size_changed.connect(_ajustar)

	_titulo = _crear_titulo()
	caja.add_child(_titulo)
	_lema = _crear_lema()
	caja.add_child(_lema)

	_pantallas["principal"] = _pantalla_principal()
	_pantallas["modos"] = _pantalla_modos()
	_pantallas["paquetes"] = _pantalla_paquetes()
	_tienda = PantallaTienda.new(self)
	_pantallas["tienda"] = _tienda
	_foco["tienda"] = _tienda.primero
	_pantallas["niveles"] = _pantalla_niveles()
	_pantallas["ajustes"] = _pantalla_ajustes()
	for p in _pantallas.values():
		p.visible = false
		caja.add_child(p)

	# AL SALIR DE UN NIVEL SE VUELVE A SU LISTA. AL CAMBIAR EL IDIOMA, A AJUSTES
	if Niveles.volver_a_niveles:
		Niveles.volver_a_niveles = false
		# SE VUELVE A LA LISTA SIN OLVIDAR DESDE DÓNDE SE HABÍA ABIERTO (Y CON SU MODO LISTO PARA VOLVER)
		var fam := Familias.de(Niveles.pack)
		if not fam.is_empty():
			_llenar_paquetes(fam)
		_llenar_niveles()
		_mostrar("niveles")
	elif _abrir_ajustes:
		_abrir_ajustes = false
		_mostrar("ajustes")
	else:
		_mostrar("principal")

# ---------- PANTALLAS ----------

# LA PANTALLA PRINCIPAL ES UNA LISTA DE TEXTO A LA IZQUIERDA, DEBAJO DEL TÍTULO. A LA DERECHA SE VE LA ISLA
func _pantalla_principal() -> Control:
	var v := _columna(2)
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	v.add_child(_espacio(26))
	var jugar := _entrada(Idioma.t("jugar"), _mostrar.bind("modos"), 34)
	v.add_child(jugar)
	v.add_child(_entrada(Idioma.t("tutorial"), _elegir_familia.bind(Familias.TUTORIAL), 24))
	v.add_child(_entrada(Idioma.t("tienda"), _abrir_tienda, 24))
	v.add_child(_entrada(Idioma.t("creativo"), _abrir_mios, 24))
	v.add_child(_entrada(Idioma.t("ajustes"), _mostrar.bind("ajustes"), 24))
	# SOLO PARA PRUEBAS Y PRESENTACIONES: ABRE TODOS LOS PAQUETES Y DA TODO LO DE LA TIENDA (OTRO CLIC LO QUITA)
	_boton_libre = _entrada("", _alternar_libre, 20)
	_pintar_libre()
	v.add_child(_boton_libre)
	v.add_child(_entrada(Idioma.t("salir"), get_tree().quit, 24))
	_foco["principal"] = jugar
	return v

# UNA LÍNEA DE LA LISTA PRINCIPAL: TEXTO ALINEADO A LA IZQUIERDA
func _entrada(t: String, accion: Callable, letra: int) -> Button:
	var b := _boton(t, accion, Vector2(380, letra * 1.9), letra)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if letra > 30:
		b.add_theme_font_override("font", Estilo.TITULO)
		b.add_theme_color_override("font_color", Estilo.BLANCO)
	return b

# TARJETA: FONDO OSCURO TRANSLÚCIDO Y UNA RAYA FINA DEL COLOR DEL MODO ABAJO. AL PASAR POR ENCIMA
# EL FONDO SE ACLARA Y LA RAYA SE ENGRUESA
func _tenir(b: Button, color: Color) -> void:
	var normal := Estilo.caja(Color(0.02, 0.05, 0.1, 0.62), Color(0, 0, 0, 0))
	normal.border_width_bottom = 2
	normal.border_color = Color(color, 0.7)
	var encima := Estilo.caja(Color(0.08, 0.13, 0.2, 0.8), Color(0, 0, 0, 0))
	encima.border_width_bottom = 4
	encima.border_color = color.lerp(Color.WHITE, 0.3)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", encima)
	b.add_theme_stylebox_override("focus", encima)
	b.add_theme_stylebox_override("pressed", encima)

# UNA TARJETA POR MODO (COMO LOS GRUPOS DE FLOW FREE): NOMBRE, ESTRELLAS DE TODOS SUS PAQUETES Y BARRA.
# AL ENTRAR SE VEN SUS PAQUETES (EL NORMAL Y SUS MANÍAS)
func _pantalla_modos() -> Control:
	var v := _columna(14)
	v.add_child(_texto(Idioma.t("elige_modo"), 30))
	var rejilla := GridContainer.new()
	rejilla.columns = 5
	rejilla.add_theme_constant_override("h_separation", 12)
	rejilla.add_theme_constant_override("v_separation", 12)
	v.add_child(rejilla)
	for f in Familias.familias():
		var paquetes := Familias.paquetes(f)
		var color: Color = Estilo.COLOR_MODO.get(paquetes[0], Color.WHITE)
		var ganadas := 0
		var todas := 0
		var niveles := 0
		for p in paquetes:
			var n := _lista_de(p).size()
			ganadas += Progreso.total(p, n)
			todas += n * 3
			niveles += n
		var tarjeta := _tarjeta(Idioma.t(f["id"]), "★ %s / %s" % [Idioma.num(ganadas), Idioma.num(todas)], ganadas / float(maxi(todas, 1)), color, _elegir_familia.bind(f))
		var desc := "%s   ·   %d %s   ·   %s %s" % [Idioma.t("desc_" + f["id"]), paquetes.size(), Idioma.t("paquetes_palabra"), Idioma.num(niveles), Idioma.t("niveles_palabra")]
		tarjeta.mouse_entered.connect(_al_senalar_modo.bind(desc))
		tarjeta.focus_entered.connect(_al_senalar_modo.bind(desc))
		rejilla.add_child(tarjeta)
		if not _foco.has("modos"):
			_foco["modos"] = tarjeta
	_desc_modo = _texto(" ", 20)
	_desc_modo.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	v.add_child(_desc_modo)
	v.add_child(_centrado(_boton(Idioma.t("volver"), _mostrar.bind("principal"), Vector2(220, 52))))
	return v

# TARJETA DE MODO O DE PAQUETE: NOMBRE, UNA LÍNEA DEBAJO Y LA BARRA DE AVANCE
func _tarjeta(nombre: String, linea: String, parte: float, color: Color, accion: Callable, cerrada := false) -> Button:
	var tarjeta := _boton("", accion, Vector2(214, 112))
	_tenir(tarjeta, color if not cerrada else Color(0.4, 0.45, 0.55))
	var dentro := _columna(3)
	dentro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dentro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := _texto(nombre, 21)
	t.add_theme_font_override("font", Estilo.FUERTE)
	if cerrada:
		t.add_theme_color_override("font_color", Color(0.55, 0.6, 0.7))
	dentro.add_child(t)
	var est := _texto(linea, 15)
	est.add_theme_color_override("font_color", Color(0.55, 0.62, 0.75) if cerrada else (Color(1.0, 0.85, 0.3) if parte < 1.0 else Color(0.6, 1.0, 0.8)))
	dentro.add_child(est)
	if not cerrada:
		dentro.add_child(_barra(parte, color, 160))
	tarjeta.add_child(dentro)
	return tarjeta

# LOS PAQUETES DE UN MODO. LOS CERRADOS DICEN QUÉ HAY QUE TERMINAR ANTES
func _pantalla_paquetes() -> Control:
	var v := _columna(14)
	_titulo_paquetes = _texto("", 30)
	v.add_child(_titulo_paquetes)
	_rejilla_paquetes = GridContainer.new()
	_rejilla_paquetes.columns = 5
	_rejilla_paquetes.add_theme_constant_override("h_separation", 12)
	_rejilla_paquetes.add_theme_constant_override("v_separation", 12)
	v.add_child(_centrado(_rejilla_paquetes))
	_desc_paquete = _texto(" ", 20)
	_desc_paquete.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	v.add_child(_desc_paquete)
	v.add_child(_centrado(_boton(Idioma.t("volver"), func() -> void:
		_mostrar("principal" if _familia.get("id", "") == "fam_tutorial" else "modos"), Vector2(220, 52))))
	return v

func _llenar_paquetes(f: Dictionary) -> void:
	_familia = f
	for hijo in _rejilla_paquetes.get_children():
		_rejilla_paquetes.remove_child(hijo)
		hijo.queue_free()
	_titulo_paquetes.text = Idioma.t(f["id"])
	_desc_paquete.text = " "
	_foco.erase("paquetes")
	var paquetes := Familias.paquetes(f)
	_rejilla_paquetes.columns = mini(paquetes.size(), 5)
	for p in paquetes:
		var lista := _lista_de(p)
		var color: Color = Estilo.COLOR_MODO.get(p, Color.WHITE)
		var abierto := Familias.abierto(p)
		var ganadas := Progreso.total(p, lista.size())
		var linea := "★ %s / %s" % [Idioma.num(ganadas), Idioma.num(lista.size() * 3)] if abierto else "🔒  " + Idioma.t("cerrado")
		var tarjeta := _tarjeta(Idioma.t(p), linea, ganadas / float(maxi(lista.size() * 3, 1)), color, _elegir_modo.bind(p), not abierto)
		var desc := "%s   ·   %d %s" % [Idioma.t("desc_" + p), lista.size(), Idioma.t("niveles_palabra")]
		if not abierto:
			desc = Idioma.t("termina_antes") % Idioma.t(Familias.requisito(p))
		tarjeta.mouse_entered.connect(_al_senalar_paquete.bind(desc))
		tarjeta.focus_entered.connect(_al_senalar_paquete.bind(desc))
		_rejilla_paquetes.add_child(tarjeta)
		if not _foco.has("paquetes"):
			_foco["paquetes"] = tarjeta

func _al_senalar_paquete(desc: String) -> void:
	_desc_paquete.text = desc

func _elegir_familia(f: Dictionary) -> void:
	_llenar_paquetes(f)
	_mostrar("paquetes")

func _al_senalar_modo(desc: String) -> void:
	_desc_modo.text = desc

# BARRITA DE AVANCE: QUÉ TANTO DEL MODO ESTÁ COMPLETO
func _barra(parte: float, color: Color, ancho := 200.0) -> Control:
	var centro := CenterContainer.new()
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fondo := Panel.new()
	fondo.custom_minimum_size = Vector2(ancho, 8)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var riel := Estilo.caja(Color(0, 0, 0, 0.35), Color(0, 0, 0, 0))
	riel.set_corner_radius_all(4)
	fondo.add_theme_stylebox_override("panel", riel)
	var lleno := Panel.new()
	lleno.size = Vector2(ancho * clampf(parte, 0.0, 1.0), 8)
	lleno.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var relleno := Estilo.caja(color, color)
	relleno.set_corner_radius_all(4)
	relleno.set_border_width_all(0)
	lleno.add_theme_stylebox_override("panel", relleno)
	lleno.visible = parte > 0.0
	fondo.add_child(lleno)
	centro.add_child(fondo)
	return centro

func _pantalla_niveles() -> Control:
	var v := _columna(12)
	_titulo_niveles = _texto("", 34)
	v.add_child(_titulo_niveles)
	# 30 NIVELES POR PÁGINA (10 POR FILA, 3 FILAS). SI HAY MÁS, FLECHAS PARA PASAR DE PÁGINA: NADA DE SCROLL
	_rejilla_niveles = GridContainer.new()
	_rejilla_niveles.columns = 10
	_rejilla_niveles.add_theme_constant_override("h_separation", 10)
	_rejilla_niveles.add_theme_constant_override("v_separation", 10)
	v.add_child(_centrado(_rejilla_niveles))
	_fila_paginas = HBoxContainer.new()
	_fila_paginas.alignment = BoxContainer.ALIGNMENT_CENTER
	_fila_paginas.add_theme_constant_override("separation", 18)
	_fila_paginas.add_child(_boton("‹", _cambiar_pagina.bind(-1), Vector2(56, 44), 26))
	_texto_pagina = _texto("", 16)
	_texto_pagina.add_theme_color_override("font_color", Estilo.TENUE)
	_fila_paginas.add_child(_texto_pagina)
	_fila_paginas.add_child(_boton("›", _cambiar_pagina.bind(1), Vector2(56, 44), 26))
	v.add_child(_fila_paginas)
	# DEBAJO: UN DIBUJO CHIQUITO DEL NIVEL SEÑALADO Y SU NOMBRE, PAR Y MEJOR MARCA
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 18)
	_miniatura = Miniatura.new()
	fila.add_child(_miniatura)
	_nombre_nivel = _texto(" ", 22)
	_nombre_nivel.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	_nombre_nivel.custom_minimum_size = Vector2(520, 0)
	_nombre_nivel.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	fila.add_child(_nombre_nivel)
	v.add_child(fila)
	# SOLO EN "MIS NIVELES": CREAR UNO NUEVO O BORRAR EL ELEGIDO
	_fila_mios = HBoxContainer.new()
	_fila_mios.alignment = BoxContainer.ALIGNMENT_CENTER
	_fila_mios.add_theme_constant_override("separation", 12)
	_fila_mios.add_child(_boton(Idioma.t("crear_nivel"), _abrir_editor, Vector2(220, 52), 22))
	_fila_mios.add_child(_boton(Idioma.t("borrar_nivel"), _borrar_elegido, Vector2(160, 52), 22))
	# COMPARTIR: EL NIVEL ELEGIDO SE COPIA COMO CÓDIGO, Y UN CÓDIGO COPIADO SE CONVIERTE EN NIVEL
	_fila_mios.add_child(_boton(Idioma.t("copiar_codigo"), _copiar_codigo, Vector2(200, 52), 22))
	_fila_mios.add_child(_boton(Idioma.t("importar_codigo"), _importar_codigo, Vector2(220, 52), 22))
	v.add_child(_fila_mios)
	v.add_child(_centrado(_boton(Idioma.t("volver"), _volver_de_niveles, Vector2(220, 56))))
	return v

const POR_PAGINA := 30

func _cambiar_pagina(cuanto: int) -> void:
	var paginas := ceili(_lista_de(Niveles.pack).size() / float(POR_PAGINA))
	_pagina = clampi(_pagina + cuanto, 0, maxi(paginas - 1, 0))
	_llenar_niveles(false)
	_ajustar.call_deferred()
	if _foco.has("niveles"):
		(_foco["niveles"] as Control).grab_focus.call_deferred()

# UN BLOQUE DE HIELO POR NIVEL, CON SU NÚMERO Y SUS ESTRELLAS. AL PASAR POR ENCIMA SALE EL NOMBRE Y EL DIBUJO
func _llenar_niveles(desde_cero := true) -> void:
	if desde_cero:
		_pagina = 0
	# SE SACAN YA DE LA REJILLA PARA QUE EL TAMAÑO DEL MENÚ SE CALCULE SIN ELLOS
	for hijo in _rejilla_niveles.get_children():
		_rejilla_niveles.remove_child(hijo)
		hijo.queue_free()
	var color: Color = Estilo.COLOR_MODO.get(Niveles.pack, Color.WHITE)
	_titulo_niveles.text = Idioma.t(Niveles.pack)
	_titulo_niveles.add_theme_color_override("font_color", color.lerp(Color.WHITE, 0.3))
	_nombre_nivel.text = " "
	_miniatura.poner({}, color)
	var lista := _lista_de(Niveles.pack)
	_elegido = -1
	_fila_mios.visible = Niveles.pack == "mios"
	if Niveles.pack == "mios" and lista.is_empty():
		_nombre_nivel.text = Idioma.t("sin_niveles")
		_foco["niveles"] = _fila_mios.get_child(0)
	var paginas := maxi(ceili(lista.size() / float(POR_PAGINA)), 1)
	_fila_paginas.visible = paginas > 1
	_texto_pagina.text = "%d / %d" % [_pagina + 1, paginas]
	_rejilla_niveles.columns = 10 if lista.size() > 18 else 6
	var desde := _pagina * POR_PAGINA
	for i in range(desde, mini(desde + POR_PAGINA, lista.size())):
		var datos: Dictionary = lista[i]
		var b := _boton("", _jugar_nivel.bind(i), Vector2(84, 84))
		_tenir(b, color)
		var dentro := _columna(0)
		dentro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dentro.alignment = BoxContainer.ALIGNMENT_CENTER
		dentro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dentro.add_child(_texto(str(i + 1), 30))
		var fila := HBoxContainer.new()
		fila.alignment = BoxContainer.ALIGNMENT_CENTER
		fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ganadas := Progreso.estrellas(Niveles.pack, i)
		for e in 3:
			var est := _texto("★", 14)
			est.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25) if e < ganadas else Color(0.3, 0.4, 0.6))
			fila.add_child(est)
		dentro.add_child(fila)
		b.add_child(dentro)
		var nombre := "%s   ·   par %d" % [Idioma.nivel(datos["nombre"]), int(datos["par"])]
		if datos.has("tiempo"):
			nombre += "   ·   ⏱ %d:%02d" % [int(datos["tiempo"]) / 60, int(datos["tiempo"]) % 60]
		# SI YA SE GANÓ, TAMBIÉN SALE LA MEJOR MARCA
		var marca := Progreso.marca(Niveles.pack, i)
		if not marca.is_empty():
			var seg := int(marca["tiempo"])
			nombre += "\n" + Idioma.t("mejor") % [int(marca["volteos"]), seg / 60, seg % 60]
		b.mouse_entered.connect(_al_senalar.bind(i, nombre))
		b.focus_entered.connect(_al_senalar.bind(i, nombre))
		_rejilla_niveles.add_child(b)
		if i == desde:
			_foco["niveles"] = b

func _al_senalar(i: int, nombre: String) -> void:
	_elegido = i
	_nombre_nivel.text = nombre
	var lista := _lista_de(Niveles.pack)
	if i < lista.size():
		_miniatura.poner(lista[i], Estilo.COLOR_MODO.get(Niveles.pack, Color.WHITE))

func _abrir_editor() -> void:
	await fundido.oscurecer()
	get_tree().change_scene_to_file("res://escenas/editor.tscn")

func _borrar_elegido() -> void:
	if Niveles.pack != "mios" or _elegido < 0:
		return
	MisNiveles.borrar(_elegido)
	_llenar_niveles()
	_ajustar.call_deferred()

func _copiar_codigo() -> void:
	if Niveles.pack != "mios" or _elegido < 0:
		return
	DisplayServer.clipboard_set(MisNiveles.codigo(_elegido))
	_nombre_nivel.text = Idioma.t("codigo_copiado")

func _importar_codigo() -> void:
	if not MisNiveles.importar(DisplayServer.clipboard_get()):
		_nombre_nivel.text = Idioma.t("codigo_malo")
		return
	_llenar_niveles()
	_nombre_nivel.text = Idioma.t("codigo_listo")
	_ajustar.call_deferred()

func _pantalla_ajustes() -> Control:
	var v := _columna(12)
	v.add_child(_texto(Idioma.t("ajustes"), 30))
	var rejilla := GridContainer.new()
	rejilla.columns = 2
	rejilla.add_theme_constant_override("h_separation", 14)
	rejilla.add_theme_constant_override("v_separation", 10)
	v.add_child(rejilla)
	var idioma := _boton("%s:  %s" % [Idioma.t("idioma"), Idioma.t("nombre_idioma")], _cambiar_idioma, Vector2(330, 52), 22)
	rejilla.add_child(idioma)
	_boton_pantalla = _boton("", _cambiar_pantalla, Vector2(330, 52), 22)
	rejilla.add_child(_boton_pantalla)
	_pintar_pantalla()
	# OPCIONES DE SÍ O NO (opciones.gd) Y LA CALIDAD GRÁFICA
	for nombre in ["sacudida", "camara_lenta", "nieve"]:
		var b := _boton("", _cambiar_opcion.bind(nombre), Vector2(330, 52), 22)
		_botones_opcion[nombre] = b
		rejilla.add_child(b)
	_boton_calidad = _boton("", _cambiar_calidad, Vector2(330, 52), 22)
	rejilla.add_child(_boton_calidad)
	_pintar_opciones()
	_vol_musica = _texto("", 24)
	v.add_child(_fila_volumen(Idioma.t("musica"), _vol_musica, _mover_musica))
	_vol_efectos = _texto("", 24)
	v.add_child(_fila_volumen(Idioma.t("efectos"), _vol_efectos, _mover_efectos))
	_pintar_volumen()
	var teclas := _texto(Idioma.t("teclas_ayuda"), 15)
	teclas.add_theme_color_override("font_color", Estilo.TENUE)
	v.add_child(teclas)
	_boton_borrar = _boton(Idioma.t("borrar_progreso"), _borrar_progreso, Vector2(330, 46), 20)
	_tenir(_boton_borrar, Color(1.0, 0.45, 0.4))
	v.add_child(_centrado(_boton_borrar))
	v.add_child(_centrado(_boton(Idioma.t("volver"), _mostrar.bind("principal"), Vector2(220, 52))))
	_foco["ajustes"] = idioma
	return v

var _boton_calidad: Button

func _cambiar_calidad() -> void:
	Opciones.siguiente_calidad()
	_pintar_opciones()
	if Ambiente.actual:
		Ambiente.actual.refrescar_opciones()

func _abrir_tienda() -> void:
	_mostrar("tienda")
	_tienda.abrir()

func _alternar_libre() -> void:
	Tienda.alternar_todo_libre()
	_pintar_libre()

func _pintar_libre() -> void:
	_boton_libre.text = "%s:  %s" % [Idioma.t("desbloquear"), "ON" if Tienda.todo_libre() else "OFF"]
	_boton_libre.add_theme_color_override("font_color", Color(0.6, 1.0, 0.75) if Tienda.todo_libre() else Estilo.TENUE)

func _centrado(c: Control) -> Control:
	var centro := CenterContainer.new()
	centro.add_child(c)
	return centro

func _cambiar_opcion(nombre: String) -> void:
	Opciones.alternar(nombre)
	_pintar_opciones()
	if Ambiente.actual:
		Ambiente.actual.refrescar_opciones()

func _pintar_opciones() -> void:
	for nombre in _botones_opcion:
		(_botones_opcion[nombre] as Button).text = "%s:  %s" % [Idioma.t("op_" + nombre), Idioma.t("si" if Opciones.activa(nombre) else "no")]
	if _boton_calidad:
		_boton_calidad.text = "%s:  %s" % [Idioma.t("op_calidad"), Idioma.t("calidad_" + Opciones.calidad())]

# EL PRIMER CLIC PREGUNTA; EL SEGUNDO BORRA ESTRELLAS Y MARCAS
func _borrar_progreso() -> void:
	if not _borrar_armado:
		_borrar_armado = true
		_boton_borrar.text = Idioma.t("borrar_seguro")
		return
	Progreso.borrar_todo()
	Tienda.borrar()
	_abrir_ajustes = true
	_armar()   # EL MENÚ SE VUELVE A ARMAR CON LAS ESTRELLAS EN CERO

func _fila_volumen(nombre: String, valor: Label, mover: Callable) -> Control:
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 14)
	var etiqueta := _texto(nombre, 24)
	etiqueta.custom_minimum_size = Vector2(160, 0)
	fila.add_child(etiqueta)
	fila.add_child(_boton("-", mover.bind(-0.1), Vector2(60, 52)))
	valor.custom_minimum_size = Vector2(90, 0)
	fila.add_child(valor)
	fila.add_child(_boton("+", mover.bind(0.1), Vector2(60, 52)))
	return fila

func _cambiar_pantalla() -> void:
	Pantalla.alternar()
	_pintar_pantalla()

func _pintar_pantalla() -> void:
	_boton_pantalla.text = "%s:  %s" % [Idioma.t("pantalla"), Idioma.t("si" if Pantalla.completa() else "no")]

func _mover_musica(cuanto: float) -> void:
	Musica.poner_volumen_musica(Musica.volumen_musica() + cuanto)
	_pintar_volumen()

func _mover_efectos(cuanto: float) -> void:
	Musica.poner_volumen_efectos(Musica.volumen_efectos() + cuanto)
	_pintar_volumen()

func _pintar_volumen() -> void:
	_vol_musica.text = "%d%%" % roundi(Musica.volumen_musica() * 100.0)
	_vol_efectos.text = "%d%%" % roundi(Musica.volumen_efectos() * 100.0)

# EL IDIOMA CAMBIA Y EL MENÚ SE VUELVE A ARMAR CON LOS TEXTOS NUEVOS
func _cambiar_idioma() -> void:
	Idioma.cambiar()
	Musica.refrescar_texto()
	_abrir_ajustes = true
	_armar()

# ---------- NAVEGACIÓN ----------

# CAMBIA DE PANTALLA CON UN DESLIZ SUAVE DESDE ABAJO
func _mostrar(nombre: String) -> void:
	for n in _pantallas:
		_pantallas[n].visible = n == nombre
	_actual = nombre
	# SOLO LA PANTALLA PRINCIPAL LLEVA EL TÍTULO GRANDE Y EL LEMA; EN LAS DEMÁS SE ACHICA PARA DAR ESPACIO.
	# LA TIENDA TAMBIÉN VA A LA IZQUIERDA: A LA DERECHA SE VE LA ISLA CON LO QUE SE ESTÁ MIRANDO
	var principal := nombre == "principal"
	var izquierda := principal or nombre == "tienda"
	if nombre != "tienda" and _tienda and _actual_antes == "tienda":
		_tienda.cerrar()
	_actual_antes = nombre
	_titulo.add_theme_font_size_override("font_size", 92 if principal else 34)
	_lema.visible = principal
	# EN LA PRINCIPAL TODO VA A LA IZQUIERDA; EN LAS DEMÁS, AL CENTRO SOBRE EL FONDO MÁS OSCURO
	var lado := HORIZONTAL_ALIGNMENT_LEFT if izquierda else HORIZONTAL_ALIGNMENT_CENTER
	_titulo.horizontal_alignment = lado
	for l in _lema.get_children():
		(l as Label).horizontal_alignment = lado
	var sombras := create_tween().set_parallel()
	sombras.tween_property(_sombra_izq, "modulate:a", 1.0 if izquierda else 0.0, 0.4)
	sombras.tween_property(_sombra_toda, "modulate:a", 0.0 if izquierda else 1.0, 0.4)
	if _borrar_armado:
		_borrar_armado = false
		_boton_borrar.text = Idioma.t("borrar_progreso")
	# AL SALIR DE AJUSTES EL BLOQUE DE LA ISLA VUELVE AL METAL ELEGIDO DE VERDAD
	var p: Control = _pantallas[nombre]
	p.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	if _foco.has(nombre):
		(_foco[nombre] as Control).grab_focus.call_deferred()
	_ajustar.call_deferred()

# LA CAJA SE CENTRA EN LA VENTANA. SI NO CABE A LO ALTO O A LO ANCHO, SE ACHICA HASTA QUE QUEPA
func _ajustar() -> void:
	if _caja == null:
		return
	var tam := _caja.get_combined_minimum_size()
	var libre := get_viewport_rect().size - Vector2(0, BARRA_ABAJO)
	var escala := minf(1.0, minf(libre.x * 0.96 / maxf(tam.x, 1.0), libre.y * 0.97 / maxf(tam.y, 1.0)))
	_caja.size = tam
	_caja.pivot_offset = Vector2.ZERO
	_caja.scale = Vector2(escala, escala)
	_caja.position = ((libre - tam * escala) / 2.0).round()
	if _actual == "principal" or _actual == "tienda":
		_caja.position.x = roundf(libre.x * 0.05)

# EL MODO CREATIVO ABRE MIS NIVELES DESDE LA PANTALLA PRINCIPAL: VOLVER DEBE REGRESAR AHÍ
func _abrir_mios() -> void:
	_niveles_desde = "principal"
	Niveles.pack = "mios"
	_llenar_niveles()
	_mostrar("niveles")

func _volver_de_niveles() -> void:
	_mostrar(_niveles_desde)

func _elegir_modo(pack: String) -> void:
	if not Familias.abierto(pack):
		_desc_paquete.text = Idioma.t("termina_antes") % Idioma.t(Familias.requisito(pack))
		return
	_niveles_desde = "paquetes"
	Niveles.pack = pack
	_llenar_niveles()
	_mostrar("niveles")

func _jugar_nivel(i: int) -> void:
	Niveles.actual = i
	await fundido.oscurecer()
	get_tree().change_scene_to_packed(JUEGO)

func _lista_de(pack: String) -> Array:
	var antes := Niveles.pack
	Niveles.pack = pack
	var lista := Niveles.lista()
	Niveles.pack = antes
	return lista

# ESC VUELVE UNA PANTALLA ATRÁS
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	match _actual:
		"niveles":
			_volver_de_niveles()
		"paquetes":
			_mostrar("modos")
		"modos", "ajustes", "tienda":
			_mostrar("principal")
		_:
			return
	get_viewport().set_input_as_handled()

# ---------- TÍTULO, FONDO Y ADORNOS ----------

# EL TÍTULO: UNBOUNDED, BLANCO, CON LAS LETRAS UN POCO SEPARADAS
func _crear_titulo() -> Label:
	var letra := FontVariation.new()
	letra.base_font = Estilo.TITULO
	letra.spacing_glyph = 4
	var titulo := Estilo.texto(TITULO, 92, Estilo.BLANCO, letra)
	titulo.add_theme_constant_override("shadow_outline_size", 12)
	titulo.add_theme_color_override("font_shadow_color", Color(0, 0.02, 0.06, 0.45))
	return titulo

# DEBAJO DEL TÍTULO: EL LEMA Y TODAS LAS ESTRELLAS QUE SE LLEVAN EN EL JUEGO
func _crear_lema() -> Control:
	var v := _columna(2)
	var lema := _texto(Idioma.t("lema"), 19)
	lema.add_theme_color_override("font_color", Estilo.TENUE)
	v.add_child(lema)
	var ganadas := 0
	var todas := 0
	for m in MODOS:
		if m == "mios":
			continue
		var cuantos := _lista_de(m).size()
		ganadas += Progreso.total(m, cuantos)
		todas += cuantos * 3
	var est := _texto("★  %s / %s      ◆  %s" % [Idioma.num(ganadas), Idioma.num(todas), Idioma.num(Progreso.orbes_total())], 16)
	est.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	v.add_child(est)
	return v

# EL FONDO ES LA ESCENA 3D DEL JUEGO (vitrina.gd) MÁS DOS SOMBRAS PARA QUE EL TEXTO SE LEA:
# UNA DESDE LA IZQUIERDA (PANTALLA PRINCIPAL) Y OTRA PAREJA (LAS DEMÁS PANTALLAS)
func _crear_fondo() -> void:
	_vitrina = Vitrina.new()
	add_child(_vitrina)
	var degradado := Gradient.new()
	degradado.set_color(0, Color(0.0, 0.01, 0.04, 0.82))
	degradado.set_color(1, Color(0.0, 0.01, 0.04, 0.0))
	var textura := GradientTexture2D.new()
	textura.gradient = degradado
	textura.width = 256
	textura.height = 4
	textura.fill_from = Vector2(0.0, 0)
	textura.fill_to = Vector2(0.62, 0)
	var izq := TextureRect.new()
	izq.texture = textura
	izq.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	izq.stretch_mode = TextureRect.STRETCH_SCALE
	izq.set_anchors_preset(Control.PRESET_FULL_RECT)
	izq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(izq)
	_sombra_izq = izq
	_sombra_toda = Estilo.velo(0.72)
	_sombra_toda.modulate.a = 0.0
	add_child(_sombra_toda)

# ---------- PIEZAS ----------

func _texto(t: String, tam: int) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tam)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _boton(t: String, accion: Callable, tam: Vector2, letra := 26) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = tam
	Estilo.boton(b, letra)
	b.pressed.connect(accion)
	return b

func _columna(separacion: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", separacion)
	return v

func _espacio(alto: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, alto)
	return c

# LA PRIMERA VEZ QUE GODOT DIBUJA ALGO PREPARA SUS SHADERS Y SE TRABA UN MOMENTO.
# POR ESO, AL ABRIR EL MENÚ SE DIBUJA EL JUEGO UNA VEZ EN UNA VISTA ESCONDIDA (DETRÁS DE LA PANTALLA OSCURA).
# ASÍ AL DARLE A JUGAR YA ESTÁ TODO LISTO
static var _juego_listo := false

func _precalentar_juego() -> void:
	if _juego_listo:
		return
	_juego_listo = true
	var vista := SubViewport.new()
	vista.size = Vector2i(320, 180)
	vista.own_world_3d = true
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vista)
	vista.add_child(JUEGO.instantiate())
	for i in 6:
		await get_tree().process_frame
	vista.queue_free()

# EL DIBUJO CHIQUITO DEL NIVEL: UN CUADRADITO POR CASILLA, CADA TIPO DE SU COLOR
class Miniatura extends Control:
	var _datos := {}
	var _color := Color.WHITE
	const COLORES := {
		"N": Color(0.9, 0.95, 1.0), "I": Color(0.45, 0.95, 0.6), "M": Color(0.1, 0.1, 0.16), "H": Color(0.4, 0.7, 1.0),
		"G": Color(0.3, 0.5, 0.85), "P": Color(0.5, 0.55, 0.65), "F": Color(0.98, 0.6, 0.35), "B": Color(0.35, 0.42, 0.6),
		"A": Color(0.55, 0.65, 0.85), "O": Color(0.3, 0.6, 1.0), "X": Color(1.0, 0.55, 0.25), "T": Color(0.65, 0.5, 0.95),
		"R": Color(0.75, 0.92, 1.0), "W": Color(0.6, 0.35, 1.0), "C": Color(1.0, 0.8, 0.3), "K": Color(0.9, 0.4, 0.5),
		"D": Color(1.0, 0.4, 0.2), "E": Color(0.5, 0.8, 1.0), "Y": Color(1.0, 0.5, 0.8),
	}

	func _init() -> void:
		custom_minimum_size = Vector2(120, 84)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func poner(datos: Dictionary, color: Color) -> void:
		_datos = datos
		_color = color
		queue_redraw()

	func _draw() -> void:
		if _datos.is_empty():
			return
		var filas: Array = _datos["filas"]
		var ancho: int = filas[0].length()
		var alto: int = filas.size()
		var lado := minf(size.x / ancho, size.y / alto)
		var origen := (size - Vector2(ancho, alto) * lado) / 2.0
		var alturas: Array = _datos.get("alturas", [])
		for z in alto:
			var fila: String = filas[z]
			for x in fila.length():
				var letra := fila[x]
				if letra == ".":
					continue
				var c: Color = COLORES.get(letra, Color.WHITE)
				# EN CUMBRES LAS CASILLAS ALTAS SE VEN MÁS CLARAS
				if z < alturas.size() and x < str(alturas[z]).length():
					c = c.lerp(_color, 0.22 * int(str(alturas[z])[x]))
				draw_rect(Rect2(origen + Vector2(x, z) * lado + Vector2(0.5, 0.5), Vector2(lado - 1.0, lado - 1.0)), c)
