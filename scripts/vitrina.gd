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
	var ambiente := Ambiente.new()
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
