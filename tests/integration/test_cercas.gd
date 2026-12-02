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


func _que_llueva() -> void:
	Juego.dia = 2
	while Juego.lluvia_del_dia(Juego.dia) == Vector2.ZERO:
		Juego.dia += 1
	Juego.hora = Juego.lluvia_del_dia(Juego.dia).x + 0.2
	await wait_process_frames(3)


func test_sin_impermeable_se_moja_y_se_resfria_y_el_te_lo_cura() -> void:
	await _que_llueva()
	assert_eq(Necesidades.urgente(), "lluvia")
	Juego.impermeable = true
	assert_false(Juego.mojarse(60.0))
	assert_eq(Juego.mojado, 0.0, "Con impermeable no se moja")
	assert_ne(Necesidades.urgente(), "lluvia")
	Juego.impermeable = false
	assert_true(Juego.mojarse(60.0), "Se resfría")
	assert_lt(Granja.factor_velocidad(), 1.0)
	Granja.dar("te_manzanilla", 1)
	Granja.comer("te_manzanilla")
	assert_false(Juego.resfriado)
	Juego.resfriado = true
	Juego.pasar_la_noche()
	assert_false(Juego.resfriado, "Dormir también lo cura")


func test_al_dejar_de_llover_se_quita_el_impermeable() -> void:
	await _que_llueva()
	valle.cambiar_impermeable()
	await wait_process_frames(2)
	assert_string_contains(valle.gara.sprite.sprite_frames.resource_path, "impermeable")
	Juego.hora = Juego.lluvia_del_dia(Juego.dia).y + 0.1
	await wait_process_frames(3)
	assert_false(Juego.impermeable)
	assert_false(valle.gara.sprite.sprite_frames.resource_path.contains("impermeable"))


func test_con_lluvia_las_aves_se_meten_y_la_cabra_necesita_cobija() -> void:
	Juego.comprados.append("cabra")
	await _que_llueva()
	assert_false(Granja.necesita_cobija("gallina"))
	assert_true(Granja.necesita_cobija("cabra"))
	Granja.atender("cabra")
	assert_false(Granja.necesita_cobija("cabra"))
	assert_true(Granja.tapado("cabra"))
	Juego.dia += 1
	Granja.nuevo_dia()
	assert_false(Granja.animal_resfriado("cabra"), "La que taparon no se enferma")
	Juego.comprados.erase("cabra")


func test_la_cabra_sin_cobija_amanece_resfriada_y_se_cura() -> void:
	Juego.comprados.append("cabra")
	await _que_llueva()
	Juego.dia += 1
	Granja.nuevo_dia()
	assert_true(Granja.animal_resfriado("cabra"))
	assert_false(Granja.animal_resfriado("gallina"))
	Juego.hora = 23.0
	Granja.atender("cabra")
	assert_true(Granja.animal_resfriado("cabra"), "Sin hierba no se cura")
	Granja.dar("manzanilla", 1)
	Granja.atender("cabra")
	assert_false(Granja.animal_resfriado("cabra"))
	Juego.comprados.erase("cabra")


func test_la_banca_gira_hacia_todos_lados() -> void:
	var banca := Decoracion.new()
	banca.id = "banca"
	banca.puesta = {"id": "banca", "girada": true}
	add_child_autofree(banca)
	assert_true(banca._dibujo.flip_h, "Las volteadas de antes siguen igual")
	var vistas := {}
	for k in 6:
		banca.girar()
		vistas[[banca._dibujo.texture.resource_path, banca._dibujo.flip_h]] = true
	assert_eq(vistas.size(), 6)


func test_la_lista_de_los_menus_se_mueve_con_el_dedo() -> void:
	Granja.abrir_tienda_decoraciones(func(_id): pass)
	await wait_process_frames(3)
	var centro: Vector2 = Granja._desplazar.get_global_rect().get_center()
	var toque := InputEventScreenTouch.new()
	toque.pressed = true
	toque.position = centro
	Granja._input(toque)
	var arrastre := InputEventScreenDrag.new()
	arrastre.position = centro - Vector2(0, 120)
	Granja._input(arrastre)
	assert_eq(Granja._desplazar.scroll_vertical, 120)
	arrastre.position = centro - Vector2(0, 40)
	Granja._input(arrastre)
	assert_eq(Granja._desplazar.scroll_vertical, 40, "También sube")
	toque.pressed = false
	Granja._input(toque)
	Granja.cerrar()
	await wait_process_frames(2)


func test_se_sienta_a_comer_y_al_terminar_todo_queda_como_estaba() -> void:
	Granja.dar("elote_asado", 2)
	Juego.energia = 30.0
	var zoom: Vector2 = valle.gara.camara.zoom
	valle.sentarse_a_comer("elote_asado")
	await wait_process_frames(2)
	assert_false(valle.gara.visible, "Se ve sentado, no de pie")
	assert_true(Juego.entrada_bloqueada)
	valle.sentarse_a_comer("elote_asado")
	await wait_until(func(): return not Juego.entrada_bloqueada, 12.0)
	assert_true(valle.gara.visible)
	assert_eq(Granja.cantidad("elote_asado"), 1, "Se comió solo uno")
	assert_almost_eq(Juego.energia, 50.0, 1.0)
	assert_almost_eq(valle.gara.camara.zoom, zoom, Vector2.ONE * 0.01)
	assert_eq(valle.find_children("*", "Comiendo", true, false).size(), 0)


func test_busca_una_banca_de_frente() -> void:
	valle.gara.global_position = Vector2(1900, 1300)
	assert_null(valle._banca_cercana())
	var banca := Decoracion.new()
	banca.id = "banca"
	banca.position = Vector2(1960, 1320)
	valle.get_node("Objetos").add_child(banca)
	assert_eq(valle._banca_cercana(), banca)
	banca.poner_giro(3)
	assert_null(valle._banca_cercana(), "De espaldas no se vería comer")


func test_con_cobertizo_la_cabra_no_se_moja() -> void:
	Juego.comprados.append("cabra")
	Juego.hojas = 10
	assert_true(Granja.se_moja("cabra"))
	assert_true(Granja.comprar_cobertizo("cabra"))
	assert_eq(Juego.hojas, 4)
	assert_false(Granja.comprar_cobertizo("cabra"), "Solo uno")
	await _que_llueva()
	assert_false(Granja.necesita_cobija("cabra"))
	assert_ne(valle.corrales["cabra"].animales[0].refugio, Vector2.ZERO, "Se va debajo del techo")
	Juego.comprados.erase("cabra")


func test_el_maiz_crudo_no_se_come() -> void:
	Granja.dar("maiz", 2)
	assert_false(Granja.comer("maiz"))
	assert_eq(Granja.cantidad("maiz"), 2)


func test_listo_deja_la_banca_girada_donde_quedo() -> void:
	Juego.hojas = 10
	Granja.comprar_decoracion("banca")
	var d = valle.decorador
	d.entrar()
	d.empezar_nueva("banca")
	var banca: Decoracion = d._cargando
	d._agarre = Vector2.ZERO
	d._en_pantalla = valle.get_viewport().canvas_transform * Vector2(2050, 1250)
	await wait_physics_frames(3)
	d._process(0.0)
	await wait_physics_frames(2)
	d.girar()
	d.girar()
	d.salir()
	assert_eq(banca.giro, 2)
	assert_eq(int(banca.puesta.get("giro", -1)), 2, "Se guardó girada")
	assert_eq(Juego.decoraciones["puestas"].size(), 1)


func test_los_guias_se_van_despues_del_final() -> void:
	assert_true(valle.get_node("Objetos/DonChucho").visible)
	Juego.marcar("final_visto")
	valle.actualizar_mundo()
	for nombre in ["DonChucho", "Mari", "Achi"]:
		assert_false(valle.get_node("Objetos/" + nombre).visible, nombre)


func test_comprar_otra_colmena_y_que_haga_miel() -> void:
	Juego.xp = 99999
	Juego.hojas = 25
	var id := Granja.comprar_colmena()
	assert_eq(id, "colmena_2")
	assert_eq(Juego.hojas, 15)
	assert_has(Granja.talleres_ids(), "colmena_2")
	valle.poner_taller_nuevo(id)
	await wait_physics_frames(3)
	assert_true(valle.decorador.activo, "Se elige dónde va")
	assert_true(valle.has_node("Objetos/Taller_colmena_2"))
	assert_not_null(valle.get_node("Objetos/Taller_colmena_2")._dibujo, "Con su dibujo")
	Granja.avanzar_talleres(float(Granja.dato_taller("colmena")["horas"]) + 0.1)
	assert_eq(int(Granja.taller("colmena_2")["listo"]), 1)
	assert_eq(Granja.recoger_taller("colmena_2"), {"miel": 1})
	Granja.comprar_colmena()
	assert_eq(Granja.comprar_colmena(), "", "Solo dos de más")
	valle.decorador.salir()


func test_comprar_tierra_para_la_milpa_por_una_hoja() -> void:
	Juego.hojas = 2
	var antes := Granja.surcos()
	assert_true(Granja.comprar_surco())
	assert_eq(Granja.surcos(), antes + 1)
	assert_eq(Juego.hojas, 1)
	valle.decorador.pintar = "milpa"
	var libre := Vector2i(-1, -1)
	for celda in Granja.celdas_milpa():
		for lado in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
			if libre == Vector2i(-1, -1) and valle.decorador.se_puede_arar(celda + lado):
				libre = celda + lado
	assert_true(Granja.poner_milpa(libre), "Se ara el cuadro comprado")
	assert_eq(Granja.celdas_milpa().size(), antes + 1)
	Granja.plantar(antes, "maiz") if Granja.cantidad("semilla_maiz") > 0 else Granja.dar("semilla_maiz", 1)
	assert_true(Granja.parcela(antes).has("cultivo"), "Tiene su surco para sembrar")
	Juego.guardar()
	Juego.cargar(98)
	assert_eq(Granja.surcos(), antes + 1, "Se guarda")
	Juego.hojas = 0
	assert_false(Granja.comprar_surco(), "Sin hojas no")
	valle.decorador.pintar = ""
