class_name HUD
extends CanvasLayer

# TODA LA INTERFAZ DE LA PARTIDA VIVE AQUÍ.
# juego.gd NO TOCA LOS LABELS: SOLO LLAMA A ESTOS MÉTODOS.
#
# LA IDEA ES QUE SE VEA EL JUEGO Y NO EL HUD: NADA DE CAJAS, SOLO TEXTO CON SOMBRA SUAVE.
# ARRIBA A LA IZQUIERDA QUÉ NIVEL ES; ARRIBA A LA DERECHA LOS MOVIMIENTOS (LO QUE IMPORTA),
# LAS ESTRELLAS Y EL TIEMPO; ABAJO EL AVISO DEL NIVEL; EN LA ESQUINA DOS ICONOS PARA EL RATÓN.

signal reintentar
signal al_menu
signal pausar

# LOS DOS QUE TIENEN SCRIPT PROPIO SE DEJAN A LA VISTA
@onready var reloj: Reloj = $Tiempo
@onready var victoria: Victoria = $Victoria

@onready var _titulo: Label = $Titulo
@onready var _info: Label = $Info
@onready var _mensaje: Label = $Mensaje
@onready var _ayuda: Label = $Ayuda
@onready var _progreso: Label = $Progreso
@onready var _aviso: Label = $Aviso

const MARGEN := Vector2(34, 26)

var _modo: Label
var _par: Label
var _estrellas: Array[Estrella] = []
var _ganadas := 3
var _marca: Label
var _prismas: Label
var _abajo: VBoxContainer
var _capa_derrota: Control
var _caja_derrota: VBoxContainer
var _sub_aviso: Label
var _derrota: HBoxContainer   # BOTONES QUE SALEN AL PERDER
var _espaciada: FontVariation

func _ready() -> void:
	# LETRA PEQUEÑA EN MAYÚSCULAS CON LAS LETRAS SEPARADAS, PARA LOS RÓTULOS
	_espaciada = FontVariation.new()
	_espaciada.base_font = Estilo.FUERTE
	_espaciada.spacing_glyph = 3
	_crear_izquierda()
	_crear_derecha()
	_crear_abajo()
	_crear_iconos()
	_crear_derrota()

func _vestir(l: Label, tam: int, color: Color, letra: Font = null) -> void:
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 0)
	if letra:
		l.add_theme_font_override("font", letra)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _caja(vertical: bool, separacion: int) -> BoxContainer:
	var c: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	c.add_theme_constant_override("separation", separacion)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

# ---------- ARRIBA A LA IZQUIERDA: QUÉ NIVEL ES ----------

func _crear_izquierda() -> void:
	var v := _caja(true, 0)
	v.position = MARGEN
	v.custom_minimum_size = Vector2(460, 0)   # ANCHO FIJO: UN NOMBRE LARGO SE CORTA CON PUNTOS SUSPENSIVOS
	add_child(v)
	move_child(v, 0)
	var fila := _caja(false, 10)
	v.add_child(fila)
	_modo = Estilo.texto("", 13, Estilo.ACENTO, _espaciada)
	fila.add_child(_modo)
	_progreso.reparent(fila, false)
	_vestir(_progreso, 13, Color(Estilo.TENUE, 0.8), _espaciada)
	_titulo.reparent(v, false)
	_vestir(_titulo, 26, Estilo.BLANCO)
	_titulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_titulo.clip_text = true

# ---------- ARRIBA A LA DERECHA: MOVIMIENTOS, ESTRELLAS Y TIEMPO ----------

func _crear_derecha() -> void:
	var v := _caja(true, 2)
	v.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	v.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	v.offset_right = -MARGEN.x
	v.offset_top = MARGEN.y - 6
	add_child(v)
	move_child(v, 0)
	var cuenta := _caja(false, 6)
	cuenta.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(cuenta)
	_info.reparent(cuenta, false)
	_vestir(_info, 44, Estilo.BLANCO, Estilo.TITULO)
	_par = Estilo.texto("", 18, Estilo.TENUE)
	_par.size_flags_vertical = Control.SIZE_SHRINK_END
	cuenta.add_child(_par)
	var astros := _caja(false, 6)
	astros.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(astros)
	for i in 3:
		var e := Estrella.new(16.0)
		astros.add_child(e)
		_estrellas.append(e)
	var aire := Control.new()
	aire.custom_minimum_size = Vector2(0, 6)
	v.add_child(aire)
	reloj.reparent(v, false)
	_vestir(reloj, 16, Estilo.TENUE, Estilo.FUERTE)
	reloj.color_normal = Estilo.TENUE
	reloj.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_marca = Estilo.texto("", 13, Color(Estilo.TENUE, 0.65))
	_marca.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_marca)
	# PRISMAS RECOGIDOS (SOLO EN LOS NIVELES QUE TIENEN)
	_prismas = Estilo.texto("", 18, Color(1.0, 0.6, 0.85), Estilo.FUERTE)
	_prismas.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_prismas.visible = false
	v.add_child(_prismas)

# ---------- ABAJO: AVISOS DEL NIVEL ----------

func _crear_abajo() -> void:
	_abajo = _caja(true, 6)
	_abajo.alignment = BoxContainer.ALIGNMENT_END
	_abajo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_abajo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_abajo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_abajo.offset_bottom = -MARGEN.y - 6
	_abajo.custom_minimum_size = Vector2(860, 0)   # LOS AVISOS LARGOS SE PARTEN EN DOS LÍNEAS
	add_child(_abajo)
	move_child(_abajo, 0)
	_mensaje.reparent(_abajo, false)
	_vestir(_mensaje, 20, Estilo.BLANCO)
	_ayuda.reparent(_abajo, false)
	_vestir(_ayuda, 16, Estilo.ACENTO, Estilo.FUERTE)
	for l in [_mensaje, _ayuda]:
		(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		(l as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

# ---------- ABAJO A LA DERECHA: REINICIAR Y PAUSA CON EL RATÓN ----------

func _crear_iconos() -> void:
	var fila := _caja(false, 10)
	fila.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	fila.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	fila.grow_vertical = Control.GROW_DIRECTION_BEGIN
	fila.offset_right = -MARGEN.x + 6
	fila.offset_bottom = -MARGEN.y + 8
	fila.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(fila)
	move_child(fila, 0)
	fila.add_child(Icono.new("reiniciar", "R", reintentar))
	fila.add_child(Icono.new("pausa", "Esc", pausar))

# ---------- DERROTA ----------

# AL PERDER EL JUEGO SE OSCURECE ABAJO Y SALE EL AVISO EN GRANDE, SIN CAJA, CON DOS BOTONES
func _crear_derrota() -> void:
	_capa_derrota = Control.new()
	_capa_derrota.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_capa_derrota.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa_derrota.visible = false
	add_child(_capa_derrota)
	move_child(_capa_derrota, victoria.get_index())   # DEBAJO DE LA VICTORIA Y LA PAUSA
	_capa_derrota.add_child(Estilo.velo(0.7))
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa_derrota.add_child(centro)
	_caja_derrota = _caja(true, 6)
	centro.add_child(_caja_derrota)
	_aviso.reparent(_caja_derrota, false)
	_vestir(_aviso, 54, Estilo.BLANCO, Estilo.TITULO)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_aviso = Estilo.texto("", 17, Estilo.TENUE)
	_sub_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caja_derrota.add_child(_sub_aviso)
	var aire := Control.new()
	aire.custom_minimum_size = Vector2(0, 18)
	_caja_derrota.add_child(aire)
	_derrota = HBoxContainer.new()
	_derrota.alignment = BoxContainer.ALIGNMENT_CENTER
	_derrota.add_theme_constant_override("separation", 8)
	_caja_derrota.add_child(_derrota)
	for par in [["reintentar", reintentar], ["menu", al_menu]]:
		var b := Button.new()
		b.text = Idioma.t(par[0])
		b.custom_minimum_size = Vector2(170, 48)
		Estilo.boton(b, 20)
		b.pressed.connect((par[1] as Signal).emit)
		_derrota.add_child(b)

func derrota() -> void:
	_derrota.modulate.a = 0.0
	var tw := _derrota.create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(_derrota, "modulate:a", 1.0, 0.3)
	(_derrota.get_child(0) as Button).grab_focus()

# ---------- LO QUE LLAMA juego.gd ----------

# ARRIBA A LA IZQUIERDA: EL MODO (CON SU COLOR) Y EL NOMBRE DEL NIVEL
func titulo(pack: String, numero: int, nombre: String) -> void:
	var color: Color = Estilo.COLOR_MODO.get(Niveles.pack, Estilo.ACENTO)
	_modo.text = pack.to_upper()
	_modo.add_theme_color_override("font_color", color.lerp(Color.WHITE, 0.2))
	_titulo.text = nombre
	_progreso.text = "%d" % numero
	_titulo.modulate.a = 0.0
	_titulo.create_tween().tween_property(_titulo, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)

func progreso(actual: int, total: int) -> void:
	_progreso.text = "%d / %d" % [actual, total]

# EL NÚMERO GRANDE ES LO QUE LLEVA; AL LADO, EL PAR. SI SE PASA DEL PAR EL NÚMERO SE PONE ÁMBAR
func info(volteos: int, par: int) -> void:
	_info.text = str(volteos)
	_par.text = "/ %d" % par if par < 99 else ""
	_info.add_theme_color_override("font_color", Color(1.0, 0.72, 0.4) if volteos > par else Estilo.BLANCO)
	var ganadas := 3
	if volteos > par:
		ganadas = 2 if volteos <= par * 1.5 else 1
	for i in 3:
		_estrellas[i].llena = i < ganadas
		if i >= ganadas and i < _ganadas:
			# ESTA ESTRELLA SE ACABA DE PERDER: SE INFLA Y VUELVE VACÍA
			_estrellas[i].scale = Vector2(1.8, 1.8)
			_estrellas[i].create_tween().tween_property(_estrellas[i], "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_ganadas = ganadas
	# CADA VOLTEO EL NÚMERO DA UN GOLPECITO, COMO EL BLOQUE AL CAER
	if volteos > 0:
		_info.pivot_offset = _info.size
		_info.scale = Vector2(1.06, 1.06)
		_info.create_tween().tween_property(_info, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD)

# DEBAJO DEL RELOJ: LA MEJOR MARCA DEL NIVEL ({} SI NUNCA SE HA GANADO)
func marca(m: Dictionary) -> void:
	_marca.visible = not m.is_empty()
	if m.is_empty():
		return
	var seg := int(m["tiempo"])
	_marca.text = Idioma.t("h_mejor") % [int(m["volteos"]), seg / 60, seg % 60]

# PRISMAS: "◆ 2 / 5". CUANDO ESTÁN TODOS SE PONE BLANCO Y DA UN GOLPECITO
func prismas(n: int, total: int) -> void:
	_prismas.visible = total > 0
	if total == 0:
		return
	_prismas.text = "◆ %d / %d" % [n, total]
	_prismas.add_theme_color_override("font_color", Color.WHITE if n == total else Color(1.0, 0.6, 0.85))
	if n > 0:
		_prismas.pivot_offset = Vector2(_prismas.size.x, _prismas.size.y / 2.0)
		_prismas.scale = Vector2(1.25, 1.25)
		_prismas.create_tween().tween_property(_prismas, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# AVISO DEL NIVEL AL EMPEZAR: APARECE DESPACIO
# EL MENSAJE DE ABAJO: APARECE AL INICIO Y SE VA SOLO A LOS dura SEGUNDOS (0 = SE QUEDA, PARA LOS TUTORIALES)
var _mensaje_tw: Tween
func mensaje(texto: String, dura := 4.5) -> void:
	if _mensaje_tw and _mensaje_tw.is_valid():
		_mensaje_tw.kill()
	_mensaje.text = texto
	_mensaje.visible = texto != ""
	if texto != "":
		_mensaje.modulate.a = 0.0
		_mensaje_tw = _mensaje.create_tween()
		_mensaje_tw.tween_interval(0.6)
		_mensaje_tw.tween_property(_mensaje, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
		if dura > 0.0:
			_mensaje_tw.tween_interval(dura)
			_mensaje_tw.tween_property(_mensaje, "modulate:a", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
			_mensaje_tw.tween_callback(_mensaje.hide)

func ayuda(texto: String) -> void:
	_ayuda.text = texto
	_ayuda.visible = texto != ""

# TE CAÍSTE, ATASCADO, SE ACABÓ EL TIEMPO: LA PRIMERA LÍNEA EN GRANDE, LA SEGUNDA PEQUEÑA
func aviso(texto: String) -> void:
	if texto == "":
		_capa_derrota.visible = false
		_abajo.visible = true
		return
	var partes := texto.split("\n", false, 1)
	_aviso.text = partes[0].to_upper()
	_sub_aviso.text = partes[1] if partes.size() > 1 else ""
	_sub_aviso.visible = _sub_aviso.text != ""
	_capa_derrota.visible = true
	_abajo.visible = false
	_capa_derrota.modulate.a = 0.0
	_aviso.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_capa_derrota, "modulate:a", 1.0, 0.3).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_aviso, "modulate:a", 1.0, 0.25)

# ARRIBA, AL CENTRO DEL HUD: "¡MANTÉN D!" CUANDO VIENE UN PASILLO QUE HAY QUE CORRER (NO TAPA EL JUEGO)
var _grande: Label
var _grande_tw: Tween
func grande(texto: String) -> void:
	if _grande == null:
		_grande = Label.new()
		_vestir(_grande, 32, Color(1.0, 0.9, 0.55), Estilo.FUERTE)
		_grande.add_theme_constant_override("outline_size", 8)
		_grande.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.1, 0.75))
		_grande.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_grande.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		_grande.offset_top = 30
		_grande.offset_bottom = 80
		add_child(_grande)
	if _grande.text == texto and (texto == "" or _grande.visible):
		return
	_grande.text = texto
	if _grande_tw and _grande_tw.is_valid():
		_grande_tw.kill()
	if texto == "":
		_grande_tw = _grande.create_tween()
		_grande_tw.tween_property(_grande, "modulate:a", 0.0, 0.2)
		_grande_tw.tween_callback(_grande.hide)
		return
	_grande.show()
	_grande.modulate.a = 0.0
	_grande.pivot_offset = Vector2(get_viewport().get_visible_rect().size.x / 2.0, 30)
	_grande.scale = Vector2(0.85, 0.85)
	_grande_tw = _grande.create_tween().set_parallel()
	_grande_tw.tween_property(_grande, "modulate:a", 1.0, 0.18)
	_grande_tw.tween_property(_grande, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# LATE PARA QUE SE NOTE
	_grande_tw.chain().set_loops()
	_grande_tw.tween_property(_grande, "modulate:a", 0.65, 0.45).set_trans(Tween.TRANS_SINE)
	_grande_tw.tween_property(_grande, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)

# DEJA LA PANTALLA LIMPIA PARA EMPEZAR UN NIVEL
func limpiar() -> void:
	grande("")
	mensaje("")
	ayuda("")
	aviso("")
	_ganadas = 3
	victoria.ocultar()

# ICONO REDONDO PARA EL RATÓN: UN ARO FINO CON EL DIBUJO ADENTRO Y LA TECLA DEBAJO
class Icono extends Control:
	var _que: String
	var _tecla: String
	var _aviso: Signal
	var _encima := false

	func _init(que: String, tecla: String, aviso: Signal) -> void:
		_que = que
		_tecla = tecla
		_aviso = aviso
		custom_minimum_size = Vector2(46, 60)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(_poner.bind(true))
		mouse_exited.connect(_poner.bind(false))

	func _poner(valor: bool) -> void:
		_encima = valor
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_aviso.emit()
			accept_event()

	func _draw() -> void:
		var c := Vector2(size.x / 2.0, 22)
		var col := Color(Estilo.BLANCO, 0.95 if _encima else 0.6)
		if _encima:
			draw_circle(c, 21, Color(1, 1, 1, 0.08))
		draw_arc(c, 21, 0, TAU, 48, Color(col, col.a * 0.6), 1.5, true)
		if _que == "pausa":
			draw_rect(Rect2(c + Vector2(-6, -7), Vector2(4, 14)), col)
			draw_rect(Rect2(c + Vector2(2, -7), Vector2(4, 14)), col)
		else:
			draw_arc(c, 8, deg_to_rad(-60), deg_to_rad(230), 24, col, 2.2, true)
			var punta := c + Vector2(cos(deg_to_rad(-60)), sin(deg_to_rad(-60))) * 8.0
			draw_colored_polygon(PackedVector2Array([punta + Vector2(-1, -5), punta + Vector2(5, 1), punta + Vector2(-3, 3)]), col)
		var letra: Font = Estilo.FUERTE
		var ancho := letra.get_string_size(_tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(letra, Vector2(c.x - ancho / 2.0, 58), _tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(Estilo.TENUE, 0.6))
