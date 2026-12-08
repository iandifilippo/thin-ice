class_name Calor
extends RefCounted

# LOS TIRONES DE 100 MS EN EL MAC: CADA MATERIAL NUEVO (StandardMaterial3D) USA UN SHADER QUE GODOT ARMA SEGÚN SUS
# OPCIONES (TRANSPARENCIA, BRILLO, TEXTURA...). CUANDO NINGÚN MATERIAL USA YA ESE SHADER, GODOT LO BORRA; AL CAMBIAR
# DE NIVEL SE BORRABAN TODOS, Y EL NIVEL NUEVO LOS VOLVÍA A COMPILAR CADA VEZ QUE ALGO NUEVO ENTRABA EN PANTALLA.
# AQUÍ SE GUARDA UN MATERIAL DE CADA TIPO PARA SIEMPRE: ASÍ SU SHADER NUNCA SE BORRA Y SE COMPILA UNA SOLA VEZ

static var _guardados := {}        # FIRMA -> MATERIAL
static var _opciones: PackedStringArray = []   # LAS PROPIEDADES QUE CAMBIAN EL SHADER (BOOL, ENTEROS Y TEXTURAS)

# RECORRE TODO LO QUE CUELGA DE raiz Y GUARDA UN MATERIAL POR CADA SHADER DISTINTO
static func retener(raiz: Node) -> void:
	var pila: Array[Node] = [raiz]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		pila.append_array(n.get_children())
		var g := n as GeometryInstance3D
		if g == null:
			continue
		_guardar(g.material_override)
		_guardar(g.material_overlay)
		var m := n as MeshInstance3D
		if m != null:
			for s in m.get_surface_override_material_count():
				_guardar(m.get_surface_override_material(s))
			if m.mesh != null:
				for s in m.mesh.get_surface_count():
					_guardar(m.mesh.surface_get_material(s))
		var p := n as CPUParticles3D
		if p != null and p.mesh != null:
			for s in p.mesh.get_surface_count():
				_guardar(p.mesh.surface_get_material(s))

static func _guardar(mat: Material) -> void:
	if mat == null:
		return
	var firma := _firma(mat)
	if not _guardados.has(firma):
		_guardados[firma] = mat
	if mat.next_pass != null:
		_guardar(mat.next_pass)

# LO QUE DECIDE EL SHADER: LOS COLORES Y NÚMEROS NO (SON PARÁMETROS), LAS OPCIONES Y LAS TEXTURAS SÍ
static func _firma(mat: Material) -> String:
	var sm := mat as ShaderMaterial
	if sm != null:
		return "S%d" % (sm.shader.get_instance_id() if sm.shader else 0)
	if not mat is BaseMaterial3D:
		return "M%d" % mat.get_instance_id()
	if _opciones.is_empty():
		for p in StandardMaterial3D.new().get_property_list():
			if p["usage"] & PROPERTY_USAGE_STORAGE == 0:
				continue
			if p["type"] == TYPE_BOOL or p["type"] == TYPE_INT or (p["type"] == TYPE_OBJECT and p["hint_string"].contains("Texture")):
				_opciones.append(p["name"])
	var partes := PackedStringArray([mat.get_class()])
	for nombre in _opciones:
		var v = mat.get(nombre)
		partes.append(str(v != null) if v is Object or v == null else str(v))
	return ",".join(partes)
