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


func test_el_comedero_queda_dentro_del_corral_y_se_alcanza_desde_afuera() -> void:
	var corral: Corral = valle.corrales["gallina"]
	for giro in [0, 1, 2]:
		corral.poner_giro(giro)
		var p: Vector2 = corral.comedero.position
		if giro == 0:
			# El rombo: adentro si está arriba del vértice y de los lados de abajo.
			assert_lt(absf(p.x) / (272.0 * corral.tamano) + p.y / (135.0 * corral.tamano), 1.0)
		else:
			var medio: Vector2 = Corral.RECTO[giro] * corral.tamano
			assert_true(Rect2(-medio, medio * 2.0).has_point(p), "Adentro en el giro %d" % giro)
			valle.gara.global_position = corral.global_position + Vector2(p.x, medio.y + 26.0)
			await wait_physics_frames(4)
			assert_has(valle.gara._interactuables, corral.comedero, "Se alcanza en el giro %d" % giro)


func test_el_globito_se_toca_de_lejos_para_dar_de_comer_y_recoger() -> void:
	valle.gara.global_position = Vector2(2400, 1400)
	var animal: AnimalValle = valle.corrales["gallina"].animales[0]
	var id: String = animal.get_meta(&"corral")
	valle._actualizar_corral()
	assert_true(_tocar(animal))
	assert_eq(int(Juego.corral[id]["comio"]), Juego.dia, "Comió")
	assert_true(animal.contento)
	assert_false(animal._burbuja.visible)
	Juego.corral[id]["listo"] = true
	valle._actualizar_corral()
	var antes := Granja.cantidad("huevo")
	assert_true(_tocar(animal))
	assert_gt(Granja.cantidad("huevo"), antes, "Se recogió")
	assert_false(valle.tocar_globito(Vector2(2500, 300)), "En el pasto no hay nada")


func _tocar(animal: AnimalValle) -> bool:
	return valle.tocar_globito(animal.global_position + animal._burbuja.position + Vector2(29, 29))


func test_triste_si_ayer_tampoco_comio() -> void:
	var animal: AnimalValle = valle.corrales["gallina"].animales[0]
	Juego.dia = 5
	Juego.corral[animal.get_meta(&"corral")] = {"comio": 3, "listo": false}
	valle._actualizar_corral()
	assert_eq(animal._burbuja.get_node("Icono").texture, Granja.icono("triste"))
	Juego.corral[animal.get_meta(&"corral")] = {"comio": 4, "listo": false}
	valle._actualizar_corral()
	assert_eq(animal._burbuja.get_node("Icono").texture, Granja.icono("maiz"))


func test_la_lluvia_riega_la_milpa() -> void:
	var dias := range(1, 61).filter(func(d): return Juego.lluvia_del_dia(d) != Vector2.ZERO)
	assert_between(dias.size(), 10, 32, "Llueve algunos días")
	assert_false(1 in dias, "El primer día no")
	Juego.dia = dias[0]
	Juego.hora = Juego.lluvia_del_dia(dias[0]).x + 0.2
	assert_true(Juego.lloviendo())
	Juego.parcelas[0] = {"cultivo": "maiz", "etapa": 0, "regada": false, "horas": 0.0}
	await wait_process_frames(3)
	assert_true(Granja.parcela(0)["regada"], "La regó la lluvia")
	assert_false(Granja.parcela(1)["regada"], "Lo que no está sembrado no")
	Juego.hora = Juego.lluvia_del_dia(dias[0]).y + 0.2
	assert_false(Juego.lloviendo())


func test_neblina_y_luciernagas_a_su_hora() -> void:
	assert_gt(Clima.neblina_a(6.0), 0.9)
	assert_eq(Clima.neblina_a(12.0), 0.0)
	assert_true(Clima.hay_luciernagas(22.0))
	assert_false(Clima.hay_luciernagas(12.0))
