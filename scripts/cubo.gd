class_name Cubo
extends Node3D

# UNA MITAD DEL BLOQUE CUANDO SE PARTE EN LA CASILLA T.
# MIDE 1 x 1 x 1 Y RUEDA DE A UNA CASILLA. LA FLECHITA DE ENCIMA MARCA CUÁL SE ESTÁ MOVIENDO

signal toco_agua(donde: Vector3)
signal se_hundio

const AGUA := Caida.AGUA

var celda := Vector2i.ZERO
var moviendo := false
var _malla: MeshInstance3D
var _flecha: MeshInstance3D
var _anim: Tween

func _init(material: Material) -> void:
	_malla = MeshInstance3D.new()
	_malla.mesh = Bisel.caja(Vector3.ONE, 0.07, 4)
	# EL MISMO ACERO DEL BLOQUE, PERO AVISANDO QUE ESTA PIEZA ES UN CUBO (PARA LAS ARISTAS)
	var propio := material.duplicate()
	if propio is ShaderMaterial:
		(propio as ShaderMaterial).set_shader_parameter("medio", Vector3(0.5, 0.5, 0.5))
	_malla.material_override = propio
	add_child(_malla)
	# FLECHA: UN CONO DE PUNTA HACIA ABAJO
	_flecha = MeshInstance3D.new()
	var cono := CylinderMesh.new()
	cono.top_radius = 0.16
	cono.bottom_radius = 0.0
	cono.height = 0.3
	_flecha.mesh = cono
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.4)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.7, 0.2)
	mat.emission_energy_multiplier = 0.6
	_flecha.material_override = mat
	_flecha.position.y = 1.0
	add_child(_flecha)
	visible = false
	Casilla.al_tablero(self)

func _ready() -> void:
	# LA FLECHA FLOTA SUBIENDO Y BAJANDO
	var tw := create_tween().set_loops()
	tw.tween_property(_flecha, "position:y", 1.1, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_flecha, "position:y", 0.95, 0.5).set_trans(Tween.TRANS_SINE)

func colocar(c: Vector2i) -> void:
	celda = c
	if _anim and _anim.is_valid():
		_anim.kill()
	_cayendo = false
	_avisado = false
	transform = Transform3D(Basis(), Vector3(c.x + 0.5, 0.5, c.y + 0.5))
	moviendo = false
	visible = true

func ocultar() -> void:
	if _anim and _anim.is_valid():
		_anim.kill()
	_cayendo = false
	_avisado = false
	moviendo = false
	visible = false

func marcar(si: bool) -> void:
	_flecha.visible = si

# CAE DESDE UN POCO MÁS ARRIBA A SU CASILLA
func aparecer() -> void:
	var abajo := position.y
	position.y = abajo + 3.0
	moviendo = true
	_anim = create_tween()
	_anim.tween_property(self, "position:y", abajo, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_anim.tween_callback(func(): moviendo = false)   # YA LLEGÓ: SE PUEDE MOVER

# RUEDA SOBRE EL BORDE DE ABAJO, IGUAL QUE EL BLOQUE GRANDE PERO MÁS RÁPIDO
func rodar(dir: Vector2i) -> void:
	moviendo = true
	_flecha.visible = false
	var d3 := Vector3(dir.x, 0, dir.y)
	var pivote := Vector3(celda.x + 0.5, 0, celda.y + 0.5) + d3 * 0.5
	var eje := Vector3.UP.cross(d3)
	_anim = create_tween()
	_anim.tween_method(_girar.bind(transform, pivote, eje), 0.0, PI / 2, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _anim.finished
	colocar(celda + dir)
	_flecha.visible = true

func _girar(angulo: float, inicio: Transform3D, pivote: Vector3, eje: Vector3) -> void:
	var giro := Transform3D(Basis(eje, angulo), Vector3.ZERO)
	transform = Transform3D(Basis(), pivote) * giro * Transform3D(Basis(), -pivote) * inicio

# CAE DERECHO AL AGUA (CAÍDA LIMPIA, COMO EL BLOQUE): SALPICA, SE HUNDE Y DESAPARECE
# (NO MARCA moviendo: ASÍ LA R FUNCIONA MIENTRAS CAE)
var _cayendo := false
var _vel := 0.0
var _avisado := false
var solido: Callable   # LO PONE EL JUEGO (YA NO HACE FALTA: LA CAÍDA ES DERECHA)

func caer(_hacia := Vector3.ZERO) -> void:
	_flecha.visible = false
	_cayendo = true
	_avisado = false
	_vel = 1.5

func _process(delta: float) -> void:
	if not _cayendo:
		return
	_vel += Bloque.GRAVEDAD_LIMPIA * delta
	position.y -= _vel * delta
	if position.y > AGUA:
		return
	_cayendo = false
	toco_agua.emit(Vector3(position.x, AGUA + 0.05, position.z))
	_anim = create_tween()
	var tw := _anim
	tw.tween_property(self, "position:y", position.y - 2.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(hide)
	tw.tween_interval(0.15)
	tw.tween_callback(func() -> void:
		if not _avisado:
			_avisado = true
			se_hundio.emit())
