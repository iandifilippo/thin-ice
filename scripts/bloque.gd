class_name Bloque
extends Node3D
 
# El bloque de hielo de 1 x 1 x 2. Parado ocupa 1 casilla, acostado ocupa 2.
# o = "S" parado, "X" acostado a lo largo de X, "Z" acostado a lo largo de Z.
# La malla (Malla) está en la escena bloque.tscn.
 
signal termino_volteo
signal aparecio
signal toco_agua(donde: Vector3)
signal se_hundio
signal aterrizo(caida: float)   # TOCÓ UN PISO MÁS BAJO (CUMBRES): EL JUEGO PONE POLVO, SONIDO Y TEMBLOR

const AGUA := Caida.AGUA     # ALTURA DEL AGUA (EL NODO Agua DE juego.tscn LA TOMA AL EMPEZAR)
 
@export var duracion := 0.17   # SEGUNDOS POR VOLTEO (RÁPIDO Y PESADO)

# RUEDA RÁPIDO, COMO EN EDGE (CUMBRES E IMANES UN POCO MÁS)
static func duracion_base(edge: bool) -> float:
	return 0.115 if edge else 0.14
 
var bx := 0
var bz := 0
var o := "S"
var largo := 2           # CUÁNTAS CASILLAS MIDE: 1 (CUBO), 2 (NORMAL) O 3 (LARGO). CAMBIA AL DERRETIRSE O CONGELARSE
var altura := 0.0        # CUMBRES (EDGE): A QUÉ ALTURA ESTÁ EL PISO DONDE SE APOYA
var moviendo := false
var color := ""          # PRUEBAS IAN: EL COLOR CON QUE LO PINTÓ LA ÚLTIMA PINTURA
var _franja: MeshInstance3D
var _hundir: Tween
var _entrada: Tween
var _rebote: Tween
var apareciendo := false   # VA CAYENDO AL EMPEZAR EL NIVEL: LAS FLECHAS NO CUENTAN HASTA QUE TOQUE EL SUELO
var _golpe: Tween

func _ready() -> void:
	# LA PIEZA DE ACERO CON LAS ARISTAS BISELADAS (bisel.gd). EL MATERIAL ES EL DE bloque.tscn
	var malla := $Malla as MeshInstance3D
	var mat := malla.mesh.surface_get_material(0)
	var pieza := Bisel.caja(Vector3(1, 2, 1), 0.075, 4).duplicate() as ArrayMesh
	pieza.surface_set_material(0, mat)
	malla.mesh = pieza
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Casilla.al_tablero(self)
	# EL METAL QUE EL JUGADOR ELIGIÓ EN AJUSTES
	Pieles.aplicar(mat as ShaderMaterial)
 
func colocar(x: int, z: int, ori: String) -> void:
	bx = x
	bz = z
	o = ori
	if _hundir and _hundir.is_valid():
		_hundir.kill()
	for tw in [_entrada, _rebote]:
		if tw and tw.is_valid():
			tw.kill()
	apareciendo = false
	_limpia = false
	_avisado = false
	if _grabado0 >= 0.0:
		_brillar(false)
	soltar_agarre()
	_forma(1.0)
	transform = transform_de(x, z, ori, largo)
	position.y += altura - _bajada_mini()
	visible = true
 
func celdas() -> Array[Vector2i]:
	return celdas_de(bx, bz, o, largo)
 
# n ES EL LARGO DEL BLOQUE (2 SI NO SE DICE). ACOSTADO OCUPA n CASILLAS EN FILA
static func celdas_de(x: int, z: int, ori: String, n := 2) -> Array[Vector2i]:
	var lista: Array[Vector2i] = []
	if ori == "S" or n == 1:
		lista.append(Vector2i(x, z))
		return lista
	for i in n:
		lista.append(Vector2i(x + i, z) if ori == "X" else Vector2i(x, z + i))
	return lista
 
# A dónde queda el bloque si se voltea hacia dir (x a la derecha, y hacia la cámara)
static func siguiente(x: int, z: int, ori: String, dir: Vector2i, n := 2) -> Array:
	# EL CUBO (LARGO 1) SIEMPRE ESTÁ "PARADO" Y AVANZA DE A UNA CASILLA
	if n == 1:
		return [x + dir.x, z + dir.y, "S"]
	if ori == "S":
		if dir.x == 1: return [x + 1, z, "X"]
		if dir.x == -1: return [x - n, z, "X"]
		if dir.y == 1: return [x, z + 1, "Z"]
		return [x, z - n, "Z"]
	if ori == "X":
		if dir.x == 1: return [x + n, z, "S"]
		if dir.x == -1: return [x - 1, z, "S"]
		return [x, z + dir.y, "X"]
	# ori == "Z"
	if dir.y == 1: return [x, z + n, "S"]
	if dir.y == -1: return [x, z - 1, "S"]
	return [x + dir.x, z, "Z"]
 
static func transform_de(x: int, z: int, ori: String, n := 2) -> Transform3D:
	var medio := n / 2.0
	if ori == "S" or n == 1:
		return Transform3D(Basis(), Vector3(x + 0.5, medio, z + 0.5))
	if ori == "X":
		return Transform3D(Basis(Vector3(0, 0, 1), PI / 2), Vector3(x + medio, 0.5, z + 0.5))
	return Transform3D(Basis(Vector3(1, 0, 0), PI / 2), Vector3(x + 0.5, 0.5, z + medio))
 
# nueva_altura: EL PISO DE DONDE LLEGA (CUMBRES). SI ES MÁS ALTO SUBE EL ESCALÓN MIENTRAS RUEDA (COMO EN EDGE);
# SI ES MÁS BAJO RUEDA Y DESPUÉS CAE HASTA ÉL
# SI TODAVÍA ESTÁ EN EL REBOTE DE LA APARICIÓN, LO CORTA Y LO DEJA BIEN PUESTO EN SU CASILLA
func _cortar_entrada() -> void:
	if _entrada and _entrada.is_valid():
		_entrada.kill()
		colocar(bx, bz, o)

# LA ESTELA COMPRADA EN LA TIENDA: SALE DONDE EMPIEZA CADA VOLTEO
func _estela() -> void:
	var i := Tienda.puesta("estela")
	if i == 0 or get_parent() == null:
		return
	var cosa: Dictionary = Tienda.ESTELAS[i]
	Efectos.estela(get_parent(), global_position, cosa["color"], cosa["id"] == "estela_arcoiris")

func voltear(dir: Vector2i, nuevo: Array, nueva_altura := -1.0) -> void:
	_cortar_entrada()
	_estela()
	if nueva_altura < 0.0:
		nueva_altura = altura
	moviendo = true
	if es_mini():
		var cae := altura - nueva_altura
		await _saltar(dir, nuevo, maxf(nueva_altura, altura) if cae > 0.0 else nueva_altura)
		if cae > 0.0:
			altura = nueva_altura
			var abajo := position.y - cae
			await _caer_hasta(abajo, 2.2)
			position.y = abajo
			colocar(nuevo[0], nuevo[1], "S")
			aterrizo.emit(cae)
		moviendo = false
		termino_volteo.emit()
		return
	var d3 := Vector3(dir.x, 0, dir.y)
	# El bloque gira sobre el borde de abajo que está hacia donde se mueve
	var centro := Vector3.ZERO
	for c in celdas():
		centro += Vector3(c.x + 0.5, altura, c.y + 0.5)
	centro /= celdas().size()
	var mitad := 0.5
	if (o == "X" and dir.x != 0) or (o == "Z" and dir.y != 0):
		mitad = largo / 2.0
	var pivote := centro + d3 * mitad
	var eje := Vector3.UP.cross(d3)
	var inicio := transform
	var alza := maxf(nueva_altura - altura, 0.0)
	var baja := altura - nueva_altura
	var tw := create_tween()
	if baja > 0.0:
		# VA A CAER A UN PISO MÁS BAJO: SE VUELCA ACELERANDO SOBRE EL BORDE (SIN FRENAR ARRIBA) Y SIGUE DE LARGO
		tw.tween_method(_rodar.bind(inicio, pivote, eje, 0.0), 0.0, PI / 2, duracion * 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		# ARRANCA Y LLEGA SUAVE, COMO ALGO PESADO QUE SE VOLTEA
		tw.tween_method(_rodar.bind(inicio, pivote, eje, alza), 0.0, PI / 2, duracion * (1.0 + alza * 0.35)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	altura = nueva_altura
	colocar(nuevo[0], nuevo[1], nuevo[2])
	if baja > 0.0:
		# CAÍDA CON GRAVEDAD DE VERDAD: SALE DEL VOLTEO YA BAJANDO Y ACELERA HASTA EL PISO
		var abajo := position.y
		position.y += baja
		await _caer_hasta(abajo, 2.2)
		aterrizo.emit(baja)
	moviendo = false
	termino_volteo.emit()

# BAJA CON GRAVEDAD (Y = Y0 - V0·T - G·T²/2) HASTA LA ALTURA DADA, CUADRO POR CUADRO
func _caer_hasta(destino: float, v0: float) -> void:
	var y0 := position.y
	var t := 0.0
	while true:
		await get_tree().process_frame
		t += get_process_delta_time()
		var g := Caida.GRAVEDAD * (2.2 if modo_edge else 1.0)
		var y := y0 - v0 * t - 0.5 * g * t * t
		if y <= destino:
			position.y = destino
			return
		position.y = y
 
func _rodar(angulo: float, inicio: Transform3D, pivote: Vector3, eje: Vector3, alza := 0.0) -> void:
	var giro := Transform3D(Basis(eje, angulo), Vector3.ZERO)
	transform = Transform3D(Basis(), pivote) * giro * Transform3D(Basis(), -pivote) * inicio
	if alza > 0.0:
		# SUBE EL ESCALÓN: SE ELEVA MÁS AL PRINCIPIO, COMO SI TREPARA EL BORDE
		position.y += alza * sin(angulo)

# ---------- PRUEBAS IAN ----------

# SE DERRITE O SE CONGELA: CAMBIA DE LARGO ESTANDO PARADO. SE VE CRECER O ENCOGERSE CON UN REBOTE
func cambiar_largo(nuevo: int) -> void:
	moviendo = true
	if _golpe and _golpe.is_valid():
		_golpe.kill()
	var antes := largo
	largo = nuevo
	o = "S"
	transform = transform_de(bx, bz, "S", largo)
	var tw := create_tween()
	# CRECE O SE ENCOGE PAREJO Y FRENA SUAVE AL FINAL, SIN PASARSE NI REBOTAR
	tw.tween_method(_forma, float(antes) / float(nuevo), 1.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw.finished
	_forma(1.0)
	moviendo = false

# CONTRA UNA PARED: SE INCLINA UN POQUITO HACIA ELLA Y VUELVE (SE SIENTE EL TOPE)
func topar(dir: Vector2i) -> void:
	_cortar_entrada()
	moviendo = true
	var origen := position
	var tw := create_tween()
	tw.tween_property(self, "position", origen + Vector3(dir.x, 0, dir.y) * 0.1, 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position", origen, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	position = origen
	moviendo = false

# EN HIELO RESBALOSO SE DESLIZA SIN VOLTEARSE, n CASILLAS DE UN SOLO TIRÓN (SIN FRENAR EN CADA UNA).
# al_pasar(i) SE LLAMA CUANDO YA ESTÁ SOBRE LA CASILLA i DEL CAMINO. SI frenar, FRENA DE A POCO AL FINAL;
# SI NO (CHOCA O SE CAE), LLEGA A TODA VELOCIDAD
func deslizar(dir: Vector2i, n := 1, al_pasar := Callable(), frenar := true) -> void:
	moviendo = true
	var desde := position
	var paso := Vector3(dir.x, 0, dir.y)
	var hechos := [0]
	var avanzar := func(p: float) -> void:
		position = desde + paso * p
		while hechos[0] < n and p >= hechos[0] + 0.6:
			hechos[0] += 1
			if al_pasar.is_valid():
				al_pasar.call(hechos[0] - 1)
	var tw := create_tween()
	var t := tw.tween_method(avanzar, 0.0, float(n), 0.05 + 0.065 * n)
	if frenar:
		t.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	avanzar.call(float(n))
	colocar(bx + dir.x * n, bz + dir.y * n, o)
	moviendo = false

# PORTAL: SE ENCOGE, APARECE EN LA OTRA PUNTA Y CRECE OTRA VEZ (SIEMPRE PARADO)
func teletransportar(x: int, z: int) -> void:
	moviendo = true
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(0.05, 0.05, 0.05), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await tw.finished
	colocar(x, z, "S")
	scale = Vector3(0.05, 0.05, 0.05)
	var crece := create_tween()
	crece.tween_property(self, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await crece.finished
	moviendo = false

# UNA FRANJA DEL COLOR ALREDEDOR DEL BLOQUE. "" LA QUITA
func pintar(nombre: String) -> void:
	color = nombre
	if _franja == null:
		_franja = MeshInstance3D.new()
		var caja := BoxMesh.new()
		caja.size = Vector3(1.04, 0.3, 1.04)
		_franja.mesh = caja
		$Malla.add_child(_franja)
	if nombre == "":
		_franja.visible = false
		return
	var c: Color = Casilla.COLORES.get(nombre, Color.WHITE)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = 0.5
	_franja.material_override = mat
	_franja.visible = true
	Casilla.al_tablero(_franja)

# ---------- CAÍDA AL AGUA ----------

var _avisado := false
var solido: Callable   # LO PONE EL JUEGO: QUÉ CASILLAS SIGUEN EN PIE, PARA QUE LA CAÍDA NO LAS ATRAVIESE
var tope: Callable     # LO PONE EL JUEGO: HASTA QUÉ ALTURA LLEGA CADA CASILLA (CUMBRES)
var modo_edge := false # CUMBRES E IMANES: CAÍDA LIMPIA, BAJADAS RÁPIDAS Y SOMBRA DEBAJO DEL CUBO

# MEDIO BLOQUE SIGUE SOBRE EL HIELO: SE VUELCA SOBRE ESE BORDE Y CAE DERECHO (CAÍDA LIMPIA, SIN RESBALAR)
func volcar(pivote: Vector3, hacia: Vector3, _empuje: float) -> void:
	caer_limpio(Vector2i(roundi(hacia.x), roundi(hacia.z)), true, pivote)

# EL CUBO SALE POR UN BORDE AL VACÍO: SE INCLINA SOBRE ESE BORDE Y CAE DERECHO
func caer_del_borde(dir: Vector2i) -> void:
	caer_limpio(dir)

# GIRA ALREDEDOR DE UNA ARISTA (IMANES: DOBLAR UN BORDE, TREPAR UNA PARED, AVANZAR POR ELLA) Y QUEDA EN celda A LA ALTURA h
func girar_sobre(pivote: Vector3, eje: Vector3, angulo: float, celda: Vector2i, h: float, tiempo := 1.0) -> void:
	_cortar_entrada()
	_estela()
	moviendo = true
	var tw := create_tween()
	tw.tween_method(_rodar.bind(transform, pivote, eje.normalized(), 0.0), 0.0, angulo, duracion * tiempo).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	altura = h
	colocar(celda.x, celda.y, "S")
	moviendo = false
	termino_volteo.emit()

# ---------- IMANES: LA CARA QUE TOCA LA PARED BRILLA MORADO MIENTRAS ESTÁ PEGADO ----------

var _contacto: MeshInstance3D
var _pulso: Tween

func pegar(hacia: Vector2i) -> void:
	if _contacto == null:
		_contacto = MeshInstance3D.new()
		var placa := BoxMesh.new()
		placa.size = Vector3(1.08, 1.08, 0.03)   # UN POCO MÁS GRANDE QUE LA CARA: SE VE UN FILO MORADO ALREDEDOR
		_contacto.mesh = placa
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.78, 0.55, 1.0, 0.85)
		_contacto.material_override = mat
		_contacto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_contacto.top_level = true
		add_child(_contacto)
	var n := Vector3(hacia.x, 0, hacia.y)
	_contacto.global_transform = Transform3D(Basis.looking_at(-n, Vector3.UP), Vector3(bx + 0.5, altura + 0.5, bz + 0.5) + n * 0.5)
	_contacto.visible = true
	# AL PEGARSE: UN APRETÓN CONTRA LA PARED Y LA PLACA SE ENCIENDE
	if _pulso and _pulso.is_valid():
		_pulso.kill()
	_contacto.scale = Vector3(1.2, 1.2, 1.0)
	var mat2 := _contacto.material_override as StandardMaterial3D
	mat2.albedo_color.a = 1.0
	_pulso = create_tween().set_parallel()
	_pulso.tween_property(_contacto, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_pulso.tween_property(mat2, "albedo_color:a", 0.75, 0.3)
	var origen := position
	_pulso.tween_property(self, "position", origen + n * 0.04, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_pulso.chain().tween_property(self, "position", origen, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

func despegar() -> void:
	if _pulso and _pulso.is_valid():
		_pulso.kill()
	if _contacto:
		_contacto.visible = false

# NO HAY NADA DEBAJO: CAE DERECHO HACIA ABAJO, SIN GIRAR NI MOVERSE DE LADO (NUNCA ROZA LAS CASILLAS DE AL LADO)
func caer_recto(_hacia: Vector3, _impulso := 1.0) -> void:
	caer_limpio(Vector2i.ZERO, false)

# ---------- CAÍDA LIMPIA (TODOS LOS MODOS, COMO EN EDGE) ----------
# SIN FÍSICA DE CHOQUES: SE INCLINA SOBRE EL BORDE (UN CUARTO DE VUELTA, ACELERANDO, SOLO HACIA EL HUECO)
# Y CAE DERECHO CON GRAVEDAD. SOLO EMPIEZA A GIRAR CUANDO YA BAJÓ DE LAS CASILLAS: NUNCA TOCA NI ATRAVIESA NADA.
# CUMBRES E IMANES REINICIAN CUANDO BAJA DEL TABLERO; LOS DEMÁS SALPICAN EN EL AGUA Y AHÍ SALE EL AVISO

var _limpia := false
var _vel3 := Vector3.ZERO      # VELOCIDAD DEL CENTRO EN LA CAÍDA LIBRE
var _eje_limpia := Vector3.RIGHT
var _giro_limpia := 0.0         # VELOCIDAD DE GIRO (RAD/S): SIGUE LA QUE TRAÍA DEL VUELCO, SIN SALTOS
var _mojado := false
const GRAVEDAD_LIMPIA := 46.0
const SUELTA := 1.0             # AL VOLCARSE SOBRE EL BORDE, A ESTE ÁNGULO SE SUELTA Y SIGUE CAYENDO

# SE VUELCA SOBRE EL BORDE ACELERANDO Y, AL SOLTARSE, SIGUE CON LA MISMA VELOCIDAD Y EL MISMO GIRO (TODO CONTINUO).
# MIENTRAS CAE, LAS ARISTAS BRILLAN: EL ACERO OSCURO NO SE PIERDE CONTRA EL FONDO
func caer_limpio(dir: Vector2i, inclinar := true, pivote := Vector3.INF) -> void:
	_cortar_entrada()
	despegar()
	soltar_agarre()
	moviendo = true
	_mojado = false
	_brillar(true)
	var hacia := Vector3(dir.x, 0, dir.y)
	_eje_limpia = Vector3.UP.cross(hacia) if hacia != Vector3.ZERO else Vector3.RIGHT
	if inclinar and hacia != Vector3.ZERO:
		if pivote == Vector3.INF:
			pivote = Vector3(bx + 0.5, altura, bz + 0.5) + hacia * 0.5
		var t := duracion * (1.0 + 0.35 * (largo - 1)) + 0.08
		var tw := create_tween()
		tw.tween_method(_rodar.bind(transform, pivote, _eje_limpia, 0.0), 0.0, SUELTA, t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw.finished
		_giro_limpia = 2.0 * SUELTA / t
		# EL CENTRO SALE CON LA VELOCIDAD QUE LLEVABA GIRANDO ALREDEDOR DEL BORDE
		_vel3 = (_eje_limpia * _giro_limpia).cross(transform.origin - pivote)
	else:
		_vel3 = Vector3(0, -1.5, 0)
		_giro_limpia = 0.0
	moviendo = false
	_limpia = true

func _paso_limpio(delta: float) -> void:
	_vel3.y -= GRAVEDAD_LIMPIA * delta
	var b := Basis(_eje_limpia, _giro_limpia * delta) * transform.basis
	var centro := transform.origin + _vel3 * delta
	transform = Transform3D(b, centro)
	_giro_limpia *= 1.0 - 0.8 * delta
	if modo_edge or _mojado or centro.y > Caida.AGUA:
		return
	# TOCÓ EL AGUA: SALPICA, SE HUNDE RÁPIDO Y DESAPARECE; UN MOMENTO DESPUÉS SALE EL AVISO
	_mojado = true
	_limpia = false
	toco_agua.emit(Vector3(centro.x, Caida.AGUA + 0.05, centro.z))
	_hundir = create_tween()
	_hundir.tween_property(self, "position:y", position.y - 2.5, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hundir.tween_callback(hide)
	_hundir.tween_interval(0.15)
	_hundir.tween_callback(func() -> void:
		if not _avisado:
			_avisado = true
			se_hundio.emit())

var _grabado0 := -1.0
func _brillar(si: bool) -> void:
	var mat := ($Malla as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial
	if mat == null:
		return
	if _grabado0 < 0.0:
		# SIN TOCAR TODAVÍA, EL MATERIAL DEVUELVE null: VALE LO DEL SHADER (1.2)
		var v: Variant = mat.get_shader_parameter("fuerza_grabado")
		_grabado0 = 1.2 if v == null else float(v)
	if si:
		mat.set_shader_parameter("fuerza_grabado", _grabado0)   # ASÍ EL TWEEN PARTE DE UN NÚMERO, NO DE null
		create_tween().tween_property(mat, "shader_parameter/fuerza_grabado", _grabado0 * 2.6, 0.25)
	else:
		mat.set_shader_parameter("fuerza_grabado", _grabado0)

# EDGE: ENTRA EN LA META ENCOGIÉNDOSE HACIA EL HOYO (NO BAJA ATRAVESANDO LA COLUMNA)
func entrar_meta() -> void:
	_hundir = create_tween().set_parallel()
	var centro := transform * Vector3(0.5, largo / 2.0, 0.5)
	_hundir.tween_method(func(f: float) -> void:
		var esc := 1.0 - f * 0.97
		var b := Basis().scaled(Vector3(esc, esc, esc))
		var c := centro + Vector3(0, -0.55 * f, 0)
		transform = Transform3D(b, c - b * Vector3(0.5, largo / 2.0, 0.5)), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_hundir.chain().tween_callback(hide)

func _process(delta: float) -> void:
	_mover_sombra()
	if _limpia:
		_paso_limpio(delta)
 
func hundir(profundidad: float, segundos: float) -> void:
	_hundir = create_tween()
	_hundir.tween_property(self, "position:y", position.y - profundidad, segundos).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# AL TERMINAR SE ESCONDE, ASÍ NO SE MONTA SOBRE LA CASILLA
	_hundir.tween_callback(hide)

# CAE DEL CIELO AL EMPEZAR EL NIVEL: ARRANCA MUY ARRIBA, FUERA DE LA PANTALLA, Y ENTRA CAYENDO
# (NO APARECE DE LA NADA). BAJA ESTIRADO, SE APLASTA AL TOCAR EL HIELO Y REBOTA SUAVE
func aparecer(retraso: float, alto := 9.0) -> void:
	var abajo := position.y
	var v0 := clampf(alto * 0.7, 2.5, 7.0)
	position.y = abajo + alto   # MÁS ARRIBA DE LO QUE VE LA CÁMARA
	visible = false
	moviendo = true
	apareciendo = true
	# ENTRA YA CAYENDO RÁPIDO Y ACELERA CON GRAVEDAD (NUNCA SE VE COLGADO ARRIBA); AL TOCAR REBOTA CORTO Y SE ASIENTA
	var g := Caida.GRAVEDAD * 1.8   # CAE RÁPIDO: SE EMPIEZA A JUGAR ENSEGUIDA
	var cae := (-v0 + sqrt(v0 * v0 + 2.0 * g * alto)) / g
	_entrada = create_tween()
	_entrada.tween_interval(retraso)
	_entrada.tween_callback(show)
	_entrada.tween_method(func(t: float) -> void: position.y = abajo + alto - v0 * t - 0.5 * g * t * t, 0.0, cae, cae)
	_entrada.tween_callback(func() -> void: position.y = abajo)
	# EL ACERO NO REBOTA: TOCA EL SUELO, SE ASIENTA Y YA SE PUEDE MOVER EN ESE MISMO INSTANTE
	_entrada.tween_callback(_al_aparecer)

func _al_aparecer() -> void:
	moviendo = false
	apareciendo = false
	_forma(1.0)
	aplastar()   # SOLO LA MALLA BAJA UN PELO Y VUELVE: NO TOCA LA POSICIÓN NI EL CONTROL
	aparecio.emit()

# alto = 1 ES LA FORMA NORMAL. SI SE ACHATA SE ENSANCHA (COMO GOMA)
# Y LA BASE SE QUEDA PEGADA AL PISO (EL BLOQUE PARADO MIDE 2: SU MITAD ES 1)
func _forma(alto: float) -> void:
	var m: Node3D = $Malla
	var ancho := 1.0 / sqrt(alto)
	# LA MALLA MIDE 2 DE ALTO: SE ESCALA SEGÚN EL LARGO QUE TENGA AHORA EL BLOQUE
	var medio := largo / 2.0
	m.scale = Vector3(ancho, alto * medio, ancho) * escala
	m.position = Vector3(0, (alto - 1.0) * medio * escala, 0)

# ---------- MINI-CUBO (CASILLAS V Y Z) ----------
# EL MINI MIDE MINI DE LADO Y ESTÁ APOYADO EN EL PISO: SU CENTRO BAJA LO QUE LE FALTA DE ALTO
const MINI := 0.42
var escala := 1.0

func _bajada_mini() -> float:
	return (1.0 - escala) * 0.5

func es_mini() -> bool:
	return escala < 0.99

# SE ENCOGE O CRECE CON UN REBOTE, QUEDANDO SIEMPRE APOYADO EN SU CASILLA
func poner_mini(si: bool) -> void:
	var desde := escala
	var hasta := MINI if si else 1.0
	if is_equal_approx(desde, hasta):
		return
	moviendo = true
	var base := position.y + _bajada_mini()
	var tw := create_tween()
	tw.tween_method(func(e: float) -> void:
		escala = e
		_forma(1.0)
		position.y = base - _bajada_mini(), desde, hasta, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	escala = hasta
	_forma(1.0)
	position.y = base - _bajada_mini()
	moviendo = false

# EL MINI NO RUEDA SOBRE UN BORDE GRANDE: DA UN SALTITO DANDO UNA VUELTA SOBRE SÍ MISMO.
# SI EL PISO DE DESTINO ES MÁS ALTO, EL SALTO SUBE LA PARED (TREPA CUALQUIER ALTO, COMO EN EDGE)
func _saltar(dir: Vector2i, nuevo: Array, nueva_altura: float) -> void:
	var d3 := Vector3(dir.x, 0, dir.y)
	var eje := Vector3.UP.cross(d3)
	var desde := position
	var hasta := Vector3(nuevo[0] + 0.5, nueva_altura + 0.5 - _bajada_mini(), nuevo[1] + 0.5)
	var sube := maxf(nueva_altura - altura, 0.0)
	var arco := 0.32 + sube
	var tiempo := duracion * (1.0 + sube * 0.3)
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		var p := desde.lerp(hasta, t)
		p.y += arco * 4.0 * t * (1.0 - t)
		if sube > 0.0:
			# PRIMERO SUBE PEGADO A LA PARED Y RECIÉN ARRIBA AVANZA
			var horiz := clampf((t - 0.45) / 0.55, 0.0, 1.0)
			p.x = lerpf(desde.x, hasta.x, horiz)
			p.z = lerpf(desde.z, hasta.z, horiz)
			p.y = lerpf(desde.y, hasta.y + 0.25, minf(t / 0.6, 1.0)) - 0.25 * maxf(t - 0.6, 0.0) / 0.4
		transform = Transform3D(Basis(eje, t * PI / 2), p), 0.0, 1.0, tiempo).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	altura = nueva_altura
	colocar(nuevo[0], nuevo[1], "S")

# ---------- COLGADO (AGARRE, COMO EL "EDGE TIME") ----------
# EL CUBO SE SUBE UN POCO POR EL COSTADO DE LA COLUMNA Y SE QUEDA AGARRADO, CON UNA PLACA DE LUZ EN LA CARA QUE TOCA
var _agarre: MeshInstance3D

func agarrar(hacia: Vector2i) -> void:
	_cortar_entrada()
	moviendo = true
	if _agarre == null:
		_agarre = MeshInstance3D.new()
		var placa := BoxMesh.new()
		placa.size = Vector3(1.06, 1.06, 0.03)
		_agarre.mesh = placa
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.45, 0.95, 1.0, 0.8)
		_agarre.material_override = mat
		_agarre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_agarre)
	var n := Vector3(hacia.x, 0, hacia.y)
	_agarre.transform = Transform3D(Basis.looking_at(-n, Vector3.UP), n * 0.51)
	_agarre.visible = true
	var tw := create_tween()
	tw.tween_property(self, "position", position + Vector3(0, 0.22, 0) + n * 0.03, duracion * 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	moviendo = false

func soltar_agarre() -> void:
	if _agarre:
		_agarre.visible = false

# COLGADO, LO LLEVA UNA PLATAFORMA: SOLO CAMBIA DE CASILLA, SIN TOCAR LA POSICIÓN QUE YA MOVIÓ EL TWEEN
func llevar_a(c: Vector2i) -> void:
	bx = c.x
	bz = c.y

# CUMBRES: EL GRABADO DEL CUBO DA LA VUELTA AL ARCOÍRIS, COMO EL CUBO DE EDGE
var _arco: Tween
func arcoiris(si: bool) -> void:
	var mat := ($Malla as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial
	if _arco and _arco.is_valid():
		_arco.kill()
	if mat == null:
		return
	if not si:
		mat.set_shader_parameter("color_grabado", Color(0.45, 0.85, 1.0))
		return
	_arco = create_tween().set_loops()
	_arco.tween_method(func(h: float) -> void: mat.set_shader_parameter("color_grabado", Color.from_hsv(h, 0.7, 1.0)), 0.0, 1.0, 5.0)

# AL RECOGER UN PRISMA EL GRABADO DEL ACERO SE ENCIENDE UN INSTANTE
var _destello: Tween
func destellar() -> void:
	var mat := ($Malla as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial
	if mat == null:
		return
	if _destello and _destello.is_valid():
		_destello.kill()
	mat.set_shader_parameter("fuerza_grabado", 4.0)
	_destello = create_tween()
	_destello.tween_method(func(v: float) -> void: mat.set_shader_parameter("fuerza_grabado", v), 4.0, 1.2, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

# EL ACERO NO SE DEFORMA: AL CAER SE ASIENTA (BAJA UN PELO Y VUELVE), COMO ALGO MUY PESADO
func aplastar() -> void:
	var m: Node3D = $Malla
	var tw := create_tween()
	_golpe = tw
	var y := m.position.y
	tw.tween_property(m, "position:y", y - 0.035, 0.05).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "position:y", y, 0.16).set_trans(Tween.TRANS_QUAD)

# ---------- SOMBRA (CUMBRES E IMANES) ----------
# UNA MANCHA OSCURA EN LA CIMA DE LA COLUMNA QUE ESTÁ DEBAJO DEL CUBO: SE VE DÓNDE VA A CAER Y A QUÉ ALTURA ESTÁ.
# MIENTRAS MÁS ALTO VA EL CUBO, MÁS GRANDE Y SUAVE

var _sombra: MeshInstance3D

func _mover_sombra() -> void:
	if not visible or not solido.is_valid() or not tope.is_valid():
		if _sombra:
			_sombra.visible = false
		return
	if _sombra == null:
		_sombra = MeshInstance3D.new()
		var plano := PlaneMesh.new()
		plano.size = Vector2(1.0, 1.0)
		_sombra.mesh = plano
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var g := Gradient.new()
		g.set_color(0, Color(0, 0.02, 0.08, 0.8))
		g.set_color(1, Color(0, 0.02, 0.08, 0.0))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		mat.albedo_texture = tex
		_sombra.material_override = mat
		_sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sombra.top_level = true
		add_child(_sombra)
	# LA CAJA DEL BLOQUE EN EL MUNDO (SIRVE PARADO, ACOSTADO, GIRANDO O CAYENDO): SU HUELLA Y SU PUNTO MÁS BAJO
	var t := global_transform
	var medio := Vector3(0.5, largo / 2.0, 0.5) * escala
	var ext := Vector3(
		absf(t.basis.x.x) * medio.x + absf(t.basis.y.x) * medio.y + absf(t.basis.z.x) * medio.z,
		absf(t.basis.x.y) * medio.x + absf(t.basis.y.y) * medio.y + absf(t.basis.z.y) * medio.z,
		absf(t.basis.x.z) * medio.x + absf(t.basis.y.z) * medio.y + absf(t.basis.z.z) * medio.z)
	var centro := t.origin
	var celda := Vector2i(floori(centro.x), floori(centro.z))
	if not solido.call(celda):
		_sombra.visible = false
		return
	var piso: float = tope.call(celda)
	var sobre := maxf(centro.y - ext.y - piso, 0.0)
	_sombra.visible = sobre < 12.0
	var crece := sobre * 0.12
	_sombra.global_transform = Transform3D(Basis().scaled(Vector3(ext.x * 1.7 + crece, 1, ext.z * 1.7 + crece)), Vector3(centro.x, piso + 0.012, centro.z))
	(_sombra.material_override as StandardMaterial3D).albedo_color.a = clampf(1.0 - sobre * 0.1, 0.3, 1.0)
