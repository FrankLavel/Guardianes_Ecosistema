## Graba las tomas del tráiler con la partida de prueba 97 (la real solo se copia y se lee).
## TACTIL=1 godot --path . --write-movie builds/promo/tomas.avi --fixed-fps 30 -s tools/trailer/grabar_tomas.gd
extends SceneTree
## Tomas para el tráiler de la versión 1.0.0-rc5, grabadas con el Movie Maker (--write-movie, 30 cuadros fijos).
## Imprime "TOMA <nombre> <segundo>" al empezar cada una. Partida 97 de prueba; la real solo se lee.
var t := 0.0
var J
var G
var T
var D
var transicion


func _initialize() -> void:
	_run()


func _process(delta: float) -> bool:
	t += delta
	return false


func esp(s: float) -> void:
	await create_timer(s, true).timeout


func toma(nombre: String) -> void:
	print("TOMA %s %.2f" % [nombre, t])


func _toque(i: int, p: Vector2, abajo: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i; e.position = root.get_final_transform() * p; e.pressed = abajo
	Input.parse_input_event(e)


func _arrastre(i: int, p: Vector2, r: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i; e.position = root.get_final_transform() * p; e.relative = r
	Input.parse_input_event(e)


func joystick(dir: Vector2, segundos: float) -> void:
	var c: Vector2 = T._reposo
	_toque(0, c, true)
	await process_frame
	var d: Vector2 = c + dir.normalized() * T.RADIO * 0.9
	for k in 5:
		_arrastre(0, c.lerp(d, (k + 1) / 5.0), (d - c) / 5.0)
		await process_frame
	await esp(segundos)
	_toque(0, d, false)
	await process_frame


func boton(accion: String, mantener := 0.12) -> void:
	var b = T._botones[accion]
	var c: Vector2 = b.position + Vector2.ONE * b.texture_normal.get_width() / 2.0
	_toque(1, c, true)
	await esp(mantener)
	_toque(1, c, false)
	await process_frame


func tocar(p: Vector2) -> void:
	_toque(2, p, true)
	await esp(0.12)
	_toque(2, p, false)
	await esp(0.1)


func caminar_hasta(n, x: float) -> void:
	var c: Vector2 = T._reposo
	var dir := 1.0 if x > n.guardian.global_position.x else -1.0
	var d: Vector2 = c + Vector2(dir, 0) * T.RADIO * 0.9
	_toque(0, c, true); await process_frame
	_arrastre(0, d, d - c); await process_frame
	var vueltas := 0
	while (n.guardian.global_position.x - x) * dir < 0.0 and vueltas < 300:
		await physics_frame; vueltas += 1
	_toque(0, d, false); await process_frame


func ir(ruta: String) -> void:
	transicion.ir_a(ruta)
	await transicion.termino
	await esp(0.3)


func en_pantalla(n: Node2D) -> Vector2:
	return n.get_global_transform_with_canvas().origin


func aprendido() -> void:
	for g in ["mover", "tocar", "garra", "saltar", "nadar", "trepar", "mochila", "bitacora"]:
		J.marcar("guia_" + g)


func _run() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	for i in 5: await process_frame
	J = root.get_node("Juego"); G = root.get_node("Granja"); T = root.get_node("Tactil"); D = root.get_node("Dialogo")
	transicion = root.get_node("Transicion")
	var real := FileAccess.get_file_as_string("user://partida_1.json")

	# --- Valle: la guardiana camina y le toca a Don Chucho para hablar.
	J.nueva_partida(97, "nina", "Itzel")
	aprendido()
	await ir("res://scenes/valle/Valle.tscn")
	var v = current_scene
	var don: Node2D = v.get_node("Objetos/DonChucho")
	v.gara.global_position = don.global_position + Vector2(330, 120); v.gara.reset_physics_interpolation(); v.gara.camara.reset_smoothing()
	await esp(0.6)
	toma("valle")
	await joystick(Vector2(-1, -0.3), 1.6)
	await esp(0.4)
	await tocar(en_pantalla(don) - Vector2(0, 60))
	await esp(2.6)
	D._cerrar(); J.marcar_dialogo_visto("don_chucho_inicio")
	await esp(0.3)

	# --- Río: recoger basura con la garra y brincar.
	await ir("res://scenes/world/Nivel1.tscn")
	var n = current_scene
	await esp(0.5)
	toma("rio")
	for basura in n.basuras().slice(0, 2):
		await caminar_hasta(n, basura.global_position.x - 40.0)
		await esp(0.15)
		await boton("interactuar")
		await esp(1.3)
	await boton("saltar", 0.3)
	await esp(1.0)

	# --- El filtro de agua.
	J.marcar("rio_nivel")
	await ir("res://scenes/valle/Valle.tscn")
	v = current_scene
	v.gara.global_position = v.get_node("Objetos/DonChucho").position + Vector2(90, 20); v.gara.reset_physics_interpolation(); v.gara.camara.reset_smoothing()
	var filtro = v.puzzle_filtro
	filtro.reiniciar(); filtro.abrir()
	await esp(0.6)
	toma("filtro")
	while filtro.siguiente() != "":
		filtro.poner(filtro.siguiente())
		await esp(0.8)
	await esp(2.0)
	filtro.cerrar()
	await esp(0.2)
	if D.activo: D._cerrar()

	# --- Bosque: correr y brincar.
	await ir("res://scenes/world/Nivel2.tscn")
	n = current_scene
	await esp(0.8)
	toma("bosque")
	var c: Vector2 = T._reposo
	var d: Vector2 = c + Vector2.RIGHT * T.RADIO * 0.9
	_toque(0, c, true); await process_frame
	_arrastre(0, d, d - c)
	await esp(0.8); await boton("saltar", 0.3); await esp(1.4); await boton("saltar", 0.3); await esp(1.6)
	_toque(0, d, false); await process_frame

	# --- Lago: nadar con su botón.
	J.dar_habilidad("nadar")
	await ir("res://scenes/world/Nivel3.tscn")
	n = current_scene
	var agua = n.rios()[0] if n.has_method("rios") else n.find_children("*", "Rio", true, false)[0]
	n.guardian.global_position = agua.global_position + Vector2(60, 50); n.guardian.reset_physics_interpolation(); n.guardian.camara.reset_smoothing()
	await esp(0.8)
	toma("lago")
	c = T._reposo; d = c + Vector2.RIGHT * T.RADIO * 0.9
	_toque(0, c, true); await process_frame
	_arrastre(0, d, d - c)
	for k in 7:
		await boton("nadar", 0.15); await esp(0.45)
	_toque(0, d, false); await process_frame

	# --- Bitácora.
	var bitacora = root.get_node("Bitacora")
	for id in bitacora.especies: J.descubrir_especie(id)
	bitacora.abrir("lago")
	await esp(0.3)
	toma("bitacora")
	for par in [["lago", "achoque"], ["bosque", "monarca"], ["rio", "acocil"]]:
		bitacora.mostrar_zona(par[0]); bitacora.mostrar_especie(par[1])
		await esp(1.5)
	bitacora.cerrar()

	# --- La granja (copia de la partida real).
	J.partida_activa = false
	var copia := FileAccess.open("user://partida_97.json", FileAccess.WRITE)
	copia.store_string(real); copia.close()
	J.cargar(97)
	aprendido()
	J.marcar_dialogo_visto("don_chucho_granja"); J.marcar("final_visto")
	J.energia = 90.0; J.descanso = 90.0; J.limpieza = 90.0; J.pedido = {}
	J.dia = 2
	while J.lluvia_del_dia(J.dia) != Vector2.ZERO: J.dia += 1
	J.hora = 7.3
	for k in ["elote_asado", "atole"]: J.inventario[k] = 3
	await ir("res://scenes/valle/Valle.tscn")
	v = current_scene
	var corral = v.corrales["gallina"]
	for a in corral.animales: J.corral[a.get_meta(&"corral")] = {"comio": J.dia - 1, "listo": true}
	v._actualizar_corral()
	v.gara.global_position = corral.global_position + Vector2(380, 120); v.gara.reset_physics_interpolation(); v.gara.camara.reset_smoothing()
	await esp(0.8)
	toma("granja")
	await joystick(Vector2(-1, 0.2), 1.0)
	for a in corral.animales:
		if a.visible and a._burbuja and a._burbuja.visible:
			await tocar(en_pantalla(a) + a._burbuja.position + Vector2(29, 29))
			await esp(0.7)
			await tocar(en_pantalla(a) + a._burbuja.position + Vector2(29, 29))
			await esp(0.6)
	await joystick(Vector2(0, -1), 1.2)
	await esp(0.6)

	# --- Comer sentada.
	v.gara.camara.zoom = Vector2(1.9, 1.9)
	toma("comer")
	v.sentarse_a_comer("elote_asado")
	await esp(0.3)
	while J.entrada_bloqueada: await process_frame
	await esp(0.6)

	# --- Lluvia: impermeable y animales bajo su techo.
	J.dia = 2
	while J.lluvia_del_dia(J.dia) == Vector2.ZERO: J.dia += 1
	J.hora = J.lluvia_del_dia(J.dia).x + 0.2
	var vaca = v.corrales.get("cabra", corral)
	v.gara.global_position = vaca.global_position + Vector2(320, 160); v.gara.reset_physics_interpolation(); v.gara.camara.reset_smoothing()
	v.gara.camara.zoom = Vector2(2.0, 2.0)
	await esp(4.0)
	toma("lluvia")
	await esp(0.8)
	v.cambiar_impermeable()
	await esp(0.6)
	await joystick(Vector2(-1, 0.1), 1.6)
	await esp(1.5)

	# --- Decorar: cercar un pedazo de la granja.
	J.hora = J.lluvia_del_dia(J.dia).y + 0.5
	J.impermeable = false
	var dec = v.decorador
	v.gara.camara.zoom = Vector2(1.5, 1.5)
	var base: Vector2 = v.gara.global_position + Vector2(60, 110)
	dec.entrar()
	# Que la cerca quede arriba del letrero del tráiler.
	create_tween().tween_property(v.gara.camara, "offset", Vector2(0, 210), 0.4)
	await esp(0.6)
	toma("cercas")
	dec.pintar = "cerca"; dec._actualizar_barra()
	var r := Rect2(base, Vector2(400, 200))
	for lado in [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end],
			[r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]:
		var a: Vector2 = v.get_global_transform_with_canvas() * lado[0]
		var b: Vector2 = v.get_global_transform_with_canvas() * lado[1]
		_toque(0, a, true); await process_frame
		for k in 18:
			_arrastre(0, a.lerp(b, (k + 1) / 18.0), (b - a) / 18.0); await process_frame
		_toque(0, b, false); await esp(0.1)
	dec.pintar = "porton"
	var pp: Vector2 = v.get_global_transform_with_canvas() * (r.position + Vector2(r.size.x / 2.0, r.size.y))
	_toque(0, pp, true); await esp(0.12); _toque(0, pp, false)
	print("CERCAS ", J.cercas.size())
	await esp(0.6)
	dec.salir()
	await esp(1.5)
	toma("fin")

	J.partida_activa = false
	J.borrar_partida(97)
	print("REAL INTACTA ", FileAccess.get_file_as_string("user://partida_1.json") == real)
	quit()
