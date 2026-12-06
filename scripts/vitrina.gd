class_name Vitrina
extends Node3D

# FONDO DEL MENÚ: LA MISMA NOCHE DEL JUEGO (CIELO CON AURORA, AGUA, NIEVE Y LUCES DE ambiente.gd)
# CON UNA ISLA DE HIELO PEQUEÑA Y EL BLOQUE DE ACERO PARADO ENCIMA. LA CÁMARA LE DA LA VUELTA DESPACIO.
# LA ISLA QUEDA A LA DERECHA DE LA PANTALLA: A LA IZQUIERDA VA EL MENÚ.

const CIELO := preload("res://materiales/cielo.gdshader")
const AGUA := preload("res://materiales/agua.gdshader")
const CASILLA := preload("res://escenas/casilla.tscn")
const BLOQUE := preload("res://escenas/bloque.tscn")

# LA ISLA: N NIEVE, H HIELO, G HIELO QUEBRADO, M META, . AGUA
const ISLA := [
	".NNH.",
	"NNHGN",
	"HNNNM",
	".GHN.",
]

var _camara: Camera3D
var _bloque: Node3D
var _giro := 0.6
var ambiente: Ambiente   # SU PROPIO AMBIENTE (LA TIENDA LE CAMBIA EL CIELO PARA MOSTRARLO)
var lado := 3.6     # CUÁNTO SE CORRE LA ISLA A LA DERECHA (0 = CENTRADA)

func _ready() -> void:
	var cielo := ShaderMaterial.new()
	cielo.shader = CIELO
	var sky := Sky.new()
	sky.sky_material = cielo
	var entorno := Environment.new()
	entorno.background_mode = Environment.BG_SKY
	entorno.sky = sky
	var mundo := WorldEnvironment.new()
	mundo.name = "WorldEnvironment"
	mundo.environment = entorno
	add_child(mundo)

	var luz := DirectionalLight3D.new()
	luz.name = "Luz"
	add_child(luz)

	var agua := ShaderMaterial.new()
	agua.shader = AGUA
	var plano := PlaneMesh.new()
	plano.size = Vector2(200, 200)
	plano.subdivide_width = 100
	plano.subdivide_depth = 100
	plano.material = agua
	var malla_agua := MeshInstance3D.new()
	malla_agua.name = "Agua"
	malla_agua.mesh = plano
	malla_agua.position.y = Caida.AGUA
	add_child(malla_agua)

	_camara = Camera3D.new()
	_camara.fov = 50.0
	add_child(_camara)
	_camara.current = true

	# EL MISMO AMBIENTE DEL JUEGO (SIN CamaraJuego USA LA AURORA DEL MENÚ)
	ambiente = Ambiente.new()
	add_child(ambiente)

	_armar_isla()
	_ubicar(0.0)

func _armar_isla() -> void:
	var filas := ISLA.size()
	var columnas: int = ISLA[0].length()
	var centro := Vector3((columnas - 1) / 2.0, 0, (filas - 1) / 2.0)
	var n := 0
	for z in filas:
		for x in columnas:
			var letra: String = ISLA[z][x]
			if letra == ".":
				continue
			var c := CASILLA.instantiate() as Casilla
			add_child(c)
			c.position = Vector3(x, 0, z) - centro
			c.configurar(letra)
			c.entrar(0.15 + n * 0.04)   # SUBEN DEL AGUA UNA TRAS OTRA
			n += 1
	# EL BLOQUE DE PIE SOBRE LA PRIMERA NIEVE
	var b := BLOQUE.instantiate() as Node3D
	add_child(b)
	_bloque = b
	b.position = Vector3(1, 1.15, 1) - centro
	b.scale = Vector3(0.05, 0.05, 0.05)
	var tw := b.create_tween()
	tw.tween_interval(1.1)
	tw.tween_property(b, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	_giro += delta * 0.06
	_ubicar(_giro)

# LA CÁMARA DA VUELTAS ALREDEDOR DE LA ISLA Y MIRA UN PUNTO A SU IZQUIERDA: ASÍ LA ISLA QUEDA A LA DERECHA
func _ubicar(angulo: float) -> void:
	# BAJA, CASI A RAS DEL AGUA: ASÍ SE VE EL HORIZONTE Y LA AURORA ENCIMA
	var lejos := 8.5
	var pos := Vector3(sin(angulo) * lejos, 2.6, cos(angulo) * lejos)
	var derecha := Vector3(cos(angulo), 0, -sin(angulo))
	_camara.position = pos
	_camara.look_at(Vector3(0, 0.9, 0) - derecha * lado, Vector3.UP)

# AJUSTES: EL BLOQUE DE LA ISLA SE PINTA DEL METAL QUE SE ESTÁ MIRANDO (AUNQUE ESTÉ BLOQUEADO)
func poner_metal(i: int) -> void:
	if _bloque == null:
		return
	var mat := (_bloque.get_node("Malla") as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial
	Pieles.aplicar_indice(mat, i)

# ---------- TIENDA: LA ESTELA SE VE CON EL BLOQUE RODANDO ----------

var _rodando: Tween
var _estela_vista := -1
var _base := Transform3D()

# i = LA ESTELA QUE SE MIRA (-1 = NINGUNA: EL BLOQUE QUEDA QUIETO DE PIE). EL BLOQUE SE ACUESTA HACIA UN LADO
# Y VUELVE A PARARSE, UNA Y OTRA VEZ, Y CADA VOLTEO DEJA LA ESTELA
func mostrar_estela(i: int) -> void:
	if _bloque == null or i == _estela_vista:
		return
	if _estela_vista < 0:
		_base = Transform3D(Basis(), _bloque.position)
	_estela_vista = i
	if _rodando and _rodando.is_valid():
		_rodando.kill()
	_bloque.transform = _base
	if i < 0:
		return
	var pivote := _base.origin + Vector3(0.5, -1.0, 0.0)   # LA ARISTA DE ABAJO, DEL LADO DE LAS CASILLAS DE HIELO
	var eje := Vector3.UP.cross(Vector3.RIGHT)
	_rodando = create_tween().set_loops()
	_rodando.tween_interval(0.5)
	_rodando.tween_callback(_soltar_estela)
	_rodando.tween_method(_volcar.bind(pivote, eje), 0.0, PI / 2, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_rodando.tween_interval(0.5)
	_rodando.tween_callback(_soltar_estela)
	_rodando.tween_method(_volcar.bind(pivote, eje), PI / 2, 0.0, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _volcar(angulo: float, pivote: Vector3, eje: Vector3) -> void:
	var giro := Basis(eje, angulo)
	_bloque.transform = Transform3D(giro * _base.basis, pivote + giro * (_base.origin - pivote))

func _soltar_estela() -> void:
	if _estela_vista <= 0:
		return
	var cosa: Dictionary = Tienda.ESTELAS[_estela_vista]
	Efectos.estela(self, _bloque.global_position, cosa["color"], cosa["id"] == "estela_arcoiris")
