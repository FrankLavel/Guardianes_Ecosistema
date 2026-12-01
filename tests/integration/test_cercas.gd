extends GutTest
## Cercas que pone el jugador, corrales que giran y necesidades del guardián.

var valle


func before_each() -> void:
	Juego.nueva_partida(98, "nina", "Itzel")
	for zona in ["rio", "bosque", "lago"]:
		Juego.completar_zona(zona)
	Juego.marcar_dialogo_visto("don_chucho_granja")
	valle = add_child_autofree(load("res://scenes/valle/Valle.tscn").instantiate())
	valle.gara.leer_entrada_del_jugador = false
	await wait_physics_frames(3)


func after_each() -> void:
	Juego.partida_activa = false
	Juego.entrada_bloqueada = false
	Juego.borrar_partida(98)


func test_la_cerca_es_solida_y_el_porton_deja_pasar() -> void:
	var celda := Vector2i(40, 25)
	for y in range(22, 29):
		Granja.poner_cerca(Vector2i(40, y), "cerca")
	assert_lt(await _caminar(celda), 2015.0, "La cerca lo detiene")
	Granja.poner_cerca(celda, "porton")
	assert_gt(await _caminar(celda), 2080.0, "Por el portón pasa")


func _caminar(celda: Vector2i) -> float:
	var y := Granja.rect_de_camino(celda).get_center().y
	valle.gara.global_position = Vector2(1930, y)
	valle.gara.velocity = Vector2.ZERO
	await wait_physics_frames(2)
	valle.gara.entrada_direccion = Vector2.RIGHT
	await wait_physics_frames(50)
	valle.gara.entrada_direccion = Vector2.ZERO
	return valle.gara.global_position.x


func test_no_se_cerca_encima_del_guardian_ni_de_la_puerta() -> void:
	valle.decorador.pintar = "cerca"
	valle.gara.global_position = Vector2(2025, 1275)
	assert_false(valle.decorador.se_puede_cercar(Vector2i(40, 25)), "Encima del guardián no")
	assert_false(valle.decorador.se_puede_cercar(valle.decorador.celda_de_camino(valle.PUERTA_CASA)), "En la puerta no")
	assert_false(valle.decorador.se_puede_cercar(valle.decorador.celda_de_camino(valle.BANO)), "Donde se baña no")


func test_el_corral_gira_con_sus_animales_adentro() -> void:
	var corral: Corral = valle.corrales["gallina"]
	for giro in [1, 2, 0]:
		corral.girar()
		assert_eq(corral.giro, giro)
		for animal in corral.animales:
			if animal.visible:
				assert_true(corral.paseo().grow(1).has_point(animal.global_position), "Sigue adentro en el giro %d" % giro)
		assert_true(corral.huella().encloses(Rect2(corral.global_position, Vector2.ONE)))


func test_se_guarda_y_se_carga() -> void:
	Granja.poner_cerca(Vector2i(40, 25), "porton")
	Juego.giros["corral"] = 2
	Juego.descanso = 40.0
	Juego.limpieza = 30.0
	Juego.guardar()
	Juego.cercas.clear()
	Juego.giros.clear()
	Juego.descanso = 1.0
	Juego.cargar(98)
	assert_eq(Granja.cerca_en(Vector2i(40, 25)), "porton")
	assert_eq(Granja.giro("corral"), 2)
	assert_eq(Juego.descanso, 40.0)
	assert_eq(Juego.limpieza, 30.0)


func test_avisa_lo_mas_urgente_y_dormir_y_banarse_lo_arreglan() -> void:
	assert_eq(Necesidades.urgente(), "")
	Juego.descanso = 20.0
	Juego.limpieza = 10.0
	assert_eq(Necesidades.urgente(), "bano")
	await valle.banarse()
	assert_eq(Necesidades.urgente(), "descanso")
	assert_true(valle.gara.visible)
	assert_false(Juego.entrada_bloqueada)
	Juego.pasar_la_noche()
	assert_eq(Necesidades.urgente(), "")
