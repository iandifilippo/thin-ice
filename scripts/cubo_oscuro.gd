class_name CuboOscuro
extends Node3D

# EL CUBO OSCURO (COMO EL DE EDGE EXTENDED): RUEDA SOLO POR SU RUTA, IDA Y VUELTA, UNA CASILLA CADA VEZ QUE
# AVANZAN LAS PLATAFORMAS. TAPA EL PASO Y PISA INTERRUPTORES. LAS REGLAS ESTÁN EN juego/destrezas.gd

var celda := Vector2i.ZERO
var altura := 0.0
var moviendo := false
var destino := Vector2i.ZERO   # A DÓNDE VA RODANDO
var _malla: MeshInstance3D
var _anim: Tween

func _init() -> void:
	_malla = MeshInstance3D.new()
	_malla.mesh = Bisel.caja(Vector3.ONE * 0.96, 0.08, 4)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.09, 0.05, 0.08)
	mat.metallic = 0.6
	mat.roughness = 0.25
	mat.emission_enabled = true
	mat.emission = Color(0.55, 0.05, 0.12)
	mat.emission_energy_multiplier = 0.35
	_malla.material_override = mat
	add_child(_malla)
	# ARISTAS ROJAS QUE BRILLAN: SE DISTINGUE DEL CUBO DEL JUGADOR DE UN VISTAZO
	var marco := Casilla.aristas(Vector3.ONE * 0.97, Color(1.0, 0.18, 0.3), 0.03)
	add_child(marco)
	Casilla.al_tablero(self)

func _ready() -> void:
	# LATE DESPACIO, COMO SI RESPIRARA
	var mat := _malla.material_override as StandardMaterial3D
	var tw := create_tween().set_loops()
	tw.tween_property(mat, "emission_energy_multiplier", 0.9, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(mat, "emission_energy_multiplier", 0.3, 0.8).set_trans(Tween.TRANS_SINE)

func colocar(c: Vector2i, h: float) -> void:
	if _anim and _anim.is_valid():
		_anim.kill()
	celda = c
	altura = h
	transform = Transform3D(Basis(), Vector3(c.x + 0.5, h + 0.5, c.y + 0.5))
	moviendo = false

# RUEDA SOBRE EL BORDE DE ABAJO HACIA LA CASILLA DE AL LADO (A LA MISMA ALTURA)
func rodar(hacia: Vector2i, tiempo: float) -> void:
	moviendo = true
	destino = hacia
	var dir := hacia - celda
	var d3 := Vector3(dir.x, 0, dir.y)
	var pivote := Vector3(celda.x + 0.5, altura, celda.y + 0.5) + d3 * 0.5
	var eje := Vector3.UP.cross(d3)
	var inicio := transform
	_anim = create_tween()
	_anim.tween_method(func(a: float) -> void:
		var giro := Transform3D(Basis(eje, a), Vector3.ZERO)
		transform = Transform3D(Basis(), pivote) * giro * Transform3D(Basis(), -pivote) * inicio, 0.0, PI / 2, tiempo)   # GIRO PAREJO, COMO UNA RUEDA
	await _anim.finished
	colocar(hacia, altura)
