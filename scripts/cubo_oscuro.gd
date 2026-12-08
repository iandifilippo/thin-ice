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

# ---------- QUE SE VEA (PRD 6.10): SU CAMINO EN EL PISO, UNA FLECHA HACIA DONDE VA Y UNA ESTELA ROJA ----------

const ROJO := Color(1.0, 0.18, 0.3)
static var _mat_camino: StandardMaterial3D
static var _mat_flecha: StandardMaterial3D
var _flecha: MeshInstance3D

static func _material(alfa: float, energia: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(ROJO, alfa)
	m.emission_enabled = true
	m.emission = ROJO
	m.emission_energy_multiplier = energia
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

# UNA LÍNEA TENUE QUE UNE LAS CASILLAS DE SU RUTA, PEGADA AL PISO. alto(c) DEVUELVE LA ALTURA DEL PISO EN c
static func camino(ruta: Array, alto: Callable) -> Node3D:
	if _mat_camino == null:
		_mat_camino = _material(0.5, 0.8)
	var n := Node3D.new()
	for i in ruta.size():
		var a: Vector2i = ruta[i]
		var ya := float(alto.call(a)) + 0.02
		var punto := MeshInstance3D.new()
		var disco := CylinderMesh.new()
		disco.top_radius = 0.1
		disco.bottom_radius = 0.1
		disco.height = 0.01
		disco.radial_segments = 12
		punto.mesh = disco
		punto.material_override = _mat_camino
		punto.position = Vector3(a.x + 0.5, ya, a.y + 0.5)
		n.add_child(punto)
		if i + 1 < ruta.size():
			var b: Vector2i = ruta[i + 1]
			var raya := MeshInstance3D.new()
			var caja := BoxMesh.new()
			caja.size = Vector3(0.62, 0.008, 0.07)
			raya.mesh = caja
			raya.material_override = _mat_camino
			var medio := Vector3((a.x + b.x) / 2.0 + 0.5, (ya + float(alto.call(b)) + 0.02) / 2.0, (a.y + b.y) / 2.0 + 0.5)
			raya.position = medio
			raya.rotation.y = -atan2(float(b.y - a.y), float(b.x - a.x))
			n.add_child(raya)
	for h in n.get_children():
		(h as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Casilla.al_tablero(n)
	return n

# UNA FLECHITA ROJA EN EL PISO, EN EL BORDE DE desde, QUE APUNTA A LA CASILLA DONDE VA A IR DESPUÉS
func apuntar(desde: Vector2i, hacia: Vector2i, alto_piso: float) -> void:
	if _flecha == null:
		if _mat_flecha == null:
			_mat_flecha = _material(0.85, 1.6)
		_flecha = MeshInstance3D.new()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [Vector3(0.24, 0, 0), Vector3(-0.12, 0, -0.2), Vector3(-0.12, 0, 0.2)]:
			st.add_vertex(v)
		_flecha.mesh = st.commit()
		_flecha.material_override = _mat_flecha
		_flecha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Casilla.al_tablero(_flecha)
		get_parent().add_child(_flecha)
	var d := hacia - desde
	_flecha.visible = d != Vector2i.ZERO and get_parent() != null
	if not _flecha.visible:
		return
	_flecha.position = Vector3(desde.x + 0.5 + d.x * 0.68, alto_piso + 0.03, desde.y + 0.5 + d.y * 0.68)
	_flecha.rotation.y = -atan2(float(d.y), float(d.x))

func _exit_tree() -> void:
	if _flecha and is_instance_valid(_flecha):
		_flecha.queue_free()

func _ready() -> void:
	# LATE DESPACIO, COMO SI RESPIRARA
	var mat := _malla.material_override as StandardMaterial3D
	var tw := create_tween().set_loops()
	tw.tween_property(mat, "emission_energy_multiplier", 1.1, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(mat, "emission_energy_multiplier", 0.45, 0.8).set_trans(Tween.TRANS_SINE)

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
	if get_parent():
		Efectos.estela(get_parent(), position, ROJO)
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
