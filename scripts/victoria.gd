class_name Victoria
extends Control

# PANTALLA DE VICTORIA: EL JUEGO SE OSCURECE ABAJO, SALE EL TÍTULO EN GRANDE Y LAS ESTRELLAS UNA POR UNA

signal estrella_mostrada(numero: int)
signal siguiente
signal reintentar
signal menu

var _caja: VBoxContainer
var _estrellas: Array[Estrella] = []
var _detalle: Label     # MOVIMIENTOS Y TIEMPO DE ESTA PARTIDA
var _marca: Label       # LA MEJOR MARCA DEL NIVEL, O EL AVISO DE RÉCORD
var _botones: HBoxContainer
var _seguir: Button
var _rango: Label       # LA LETRA DEL RANGO (COMO EN EDGE): S+, S, A, B O C
var _rango_texto: Label

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_child(Estilo.velo(0.78))
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)
	_caja = VBoxContainer.new()
	_caja.add_theme_constant_override("separation", 8)
	centro.add_child(_caja)

	var titulo := Estilo.texto(Idioma.t("lo_lograste").to_upper(), 50, Estilo.BLANCO, Estilo.TITULO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caja.add_child(titulo)

	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 18)
	_caja.add_child(fila)
	for i in 3:
		var e := Estrella.new(54.0)
		fila.add_child(e)
		_estrellas.append(e)
	# EL RANGO AL LADO DE LAS ESTRELLAS: UNA LETRA GRANDE
	var aire_rango := Control.new()
	aire_rango.custom_minimum_size = Vector2(16, 0)
	fila.add_child(aire_rango)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", -8)
	fila.add_child(col)
	_rango = Estilo.texto("", 64, Estilo.BLANCO, Estilo.TITULO)
	_rango.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_rango)
	_rango_texto = Estilo.texto("", 11, Estilo.TENUE, Estilo.FUERTE)
	_rango_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_rango_texto)

	_detalle = Estilo.texto("", 20, Estilo.BLANCO)
	_detalle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caja.add_child(_detalle)
	_marca = Estilo.texto("", 15, Estilo.TENUE)
	_marca.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caja.add_child(_marca)
	var aire := Control.new()
	aire.custom_minimum_size = Vector2(0, 16)
	_caja.add_child(aire)
	# SIGUIENTE, REPETIR O SALIR: CON EL MOUSE O CON EL TECLADO (ESPACIO SIGUE SIENDO SIGUIENTE)
	_botones = HBoxContainer.new()
	_botones.alignment = BoxContainer.ALIGNMENT_CENTER
	_botones.add_theme_constant_override("separation", 8)
	_caja.add_child(_botones)
	_seguir = _boton(Idioma.t("siguiente"), siguiente, 210)
	_boton(Idioma.t("reintentar"), reintentar, 150)
	_boton(Idioma.t("menu"), menu, 120)

func _boton(texto: String, aviso: Signal, ancho: int) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(ancho, 48)
	Estilo.boton(b, 20)
	b.pressed.connect(aviso.emit)
	_botones.add_child(b)
	return b

func ocultar() -> void:
	visible = false

# marca ES LA MEJOR MARCA GUARDADA DEL NIVEL ({} SI NO HAY); record, SI ESTA PARTIDA LA MEJORÓ
# EL RANGO, COMO EN EDGE: CUENTA LOS MOVIMIENTOS Y EL TIEMPO. S+ ES EL PAR EXACTO A TODA VELOCIDAD
# COMO EN EDGE: CUENTAN LOS MOVIMIENTOS, EL TIEMPO Y LAS CAÍDAS. esperas = PASOS DE PLATAFORMA QUE LA SOLUCIÓN
# TIENE QUE ESPERAR (NO SE CASTIGAN). EL TIEMPO COLGADO YA VIENE DESCONTADO (EL "EDGE TIME")
static func rango_de(estrellas: int, volteos: int, par: int, tiempo: float, caidas := 0, esperas := 0) -> String:
	var meta := par * 0.45 + esperas * 0.6 + 1.0
	if estrellas >= 3 and caidas == 0 and volteos <= par and tiempo <= meta:
		return "S+"
	if estrellas >= 3 and caidas == 0 and tiempo <= meta * 2.0 + 1.0:
		return "S"
	if estrellas >= 3:
		return "A"
	if estrellas == 2:
		return "B"
	return "C"

const COLOR_RANGO := {"S+": Color(1.0, 0.85, 0.3), "S": Color(1.0, 0.75, 0.4), "A": Color(0.55, 0.95, 0.85), "B": Color(0.5, 0.75, 1.0), "C": Color(0.7, 0.75, 0.85)}

func mostrar(cuantas: int, volteos := 0, tiempo := 0.0, marca := {}, record := false, par := 0, caidas := 0, esperas := 0, colgado := 0.0) -> void:
	visible = true
	_botones.modulate.a = 0.0
	_rango.text = ""
	_rango_texto.text = ""
	var letra := rango_de(cuantas, volteos, maxi(par, 1), maxf(tiempo - colgado, 0.0), caidas, esperas)
	_detalle.text = Idioma.t("resumen") % [volteos, int(tiempo) / 60, int(tiempo) % 60]
	_marca.text = ""
	if record:
		_marca.text = Idioma.t("nuevo_record")
		_marca.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	elif not marca.is_empty():
		var seg := int(marca["tiempo"])
		_marca.text = Idioma.t("mejor") % [int(marca["volteos"]), seg / 60, seg % 60]
		_marca.add_theme_color_override("font_color", Estilo.TENUE)
	for e in _estrellas:
		e.llena = false
		e.scale = Vector2.ONE
	# TODO APARECE DESPACIO Y EL TÍTULO BAJA UN POCO HASTA SU SITIO
	modulate.a = 0.0
	await get_tree().process_frame
	var y := _caja.position.y
	_caja.position.y = y - 24.0
	var entra := create_tween().set_parallel()
	entra.tween_property(self, "modulate:a", 1.0, 0.3)
	entra.tween_property(_caja, "position:y", y, 0.5).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	# CADA ESTRELLA GANADA SALTA CON UN PEQUEÑO REBOTE
	for i in cuantas:
		await get_tree().create_timer(0.35).timeout
		if not visible:
			return
		var e := _estrellas[i]
		e.llena = true
		e.scale = Vector2(0.3, 0.3)
		var tw := create_tween()
		tw.tween_property(e, "scale", Vector2(1.25, 1.25), 0.15)
		tw.tween_property(e, "scale", Vector2.ONE, 0.12)
		estrella_mostrada.emit(i)
	# DESPUÉS DE LAS ESTRELLAS, EL RANGO ENTRA DE GOLPE Y SE ASIENTA
	await get_tree().create_timer(0.3).timeout
	if not visible:
		return
	_rango.text = letra
	_rango.add_theme_color_override("font_color", COLOR_RANGO.get(letra, Estilo.BLANCO))
	_rango_texto.text = Idioma.t("rango").to_upper()
	_rango.pivot_offset = _rango.size / 2.0
	_rango.scale = Vector2(2.2, 2.2)
	_rango.modulate.a = 0.0
	var pop := create_tween().set_parallel()
	pop.tween_property(_rango, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(_rango, "modulate:a", 1.0, 0.12)
	estrella_mostrada.emit(3 if letra.begins_with("S") else 2)
	await get_tree().create_timer(0.25).timeout
	if visible:
		create_tween().tween_property(_botones, "modulate:a", 1.0, 0.25)
		_seguir.grab_focus()
