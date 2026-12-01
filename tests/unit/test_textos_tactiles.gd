extends GutTest
## En el celular los mensajes no hablan de teclas sino de lo que hay que tocar.


func test_cambia_las_teclas_por_los_botones() -> void:
	assert_eq(TextosTactiles.cambiar("E  Hablar con Don Chucho"), "Toca a Don Chucho para hablar")
	assert_eq(TextosTactiles.cambiar("E  Entrar al Río Cupatitzio"), "Toca aquí: Entrar al Río Cupatitzio")
	assert_eq(TextosTactiles.cambiar("E  Recoger la basura", true), "Usa el botón de la garra: Recoger la basura")
	assert_eq(TextosTactiles.cambiar("E  ▶"), "Toca la pantalla para continuar  ▶")
	assert_eq(TextosTactiles.cambiar("Acércate a la basura y presiona E para recogerla."),
		"Acércate a la basura y usa el botón de la garra para recogerla.")
	assert_eq(TextosTactiles.cambiar("Come algo de tu mochila (I)."), "Come algo de tu mochila (botón de la mochila).")


func test_no_toca_los_demas_textos() -> void:
	for texto in ["Especies descubiertas: 3 / 14", "Elote asado", "ESPACIO para todos", "Echa leña"]:
		assert_eq(TextosTactiles.cambiar(texto), texto)


func test_todos_los_avisos_de_teclas_tienen_cambio() -> void:
	for texto in Granja.INSTRUCCION.values():
		assert_false(TextosTactiles.cambiar(texto).contains("Presiona"), texto)


func test_una_etiqueta_cambia_aunque_su_texto_se_ponga_despues() -> void:
	var etiqueta := Label.new()
	add_child_autofree(etiqueta)
	Tactil.vigilar(etiqueta)
	etiqueta.text = "E  Comedero"
	Tactil.revisar_textos()
	assert_eq(etiqueta.text, "Toca aquí: Comedero")


func test_la_guia_no_vuelve_despues_de_tocar_su_boton() -> void:
	Juego.marcas.clear()
	Tactil._aprendio("bitacora")
	Tactil._aprendio("mochila")
	assert_true(Juego.tiene_marca("guia_bitacora"))
	assert_true(Juego.tiene_marca("guia_mochila"))
	Juego.marcas.clear()
