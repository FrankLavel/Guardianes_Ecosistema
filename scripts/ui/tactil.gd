extends CanvasLayer
## Controles táctiles (autoload "Tactil"): en pantallas táctiles (Android) aparece un joystick a la
## izquierda para caminar y botones a la derecha para las teclas del juego (E, saltar, mochila,
## bitácora y pausa). Cada botón presiona la misma acción que su tecla, así el juego no distingue
## entre teclado y pantalla. Se pueden usar varios dedos a la vez (caminar y saltar).
## Se esconden en los menús, diálogos y minijuegos, que se usan tocando sus botones.

## Para probar en la computadora: TACTIL=1 en el entorno.
var activo := false

## El joystick es flotante: aparece donde se pone el pulgar en la mitad izquierda de la pantalla (lejos
## de la orilla y de la funda del teléfono); sin tocar, espera un poco más adentro de la esquina.
## Radio del joystick y cuánto hay que moverlo para que cuente.
const RADIO := 110.0
const ZONA_MUERTA := 0.22
const COLOR_BASE := Color(0.1, 0.07, 0.04, 0.45)
const COLOR_BORDE := Color(1, 0.95, 0.8, 0.55)

## Ícono de cada botón (pixel art del juego). Si falta alguno, el botón muestra su texto.
const CARPETA_ICONOS := "res://assets/ui/tactil/%s.png"

## Lo que se enseña la primera vez, paso a paso (se guarda en la partida como "guia_...").
const GUIAS := {
	"nadar": "Toca NADAR una y otra vez para subir en el agua. Con el círculo avanzas.",
	"trepar": "Empuja el círculo hacia arriba para trepar la planta.",
	"garra": "¡Hay algo cerca! Toca el botón de la GARRA para recogerlo o usarlo.",
	"tocar": "Toca a quien tienes cerca, o usa el botón de la GARRA.",
	"mover": "Pon tu dedo en el círculo de la izquierda y arrástralo para caminar.",
	"saltar": "Toca SALTAR para brincar. Déjalo presionado para brincar más alto.",
	"mochila": "Toca la MOCHILA para ver lo que has juntado.",
	"bitacora": "Toca la BITÁCORA para ver las especies que descubriste.",
}

var _guia: Label
## Cuál se está enseñando ("" = ninguna) y cuántos segundos lleva a la vista.
var _paso := ""
var _tiempo_paso := 0.0
## Las que solo avisan que existe un botón se quitan solas aunque no se use.
const SEGUNDOS_AVISO := 8.0
## Etiquetas y botones de los que se cuidan los textos -> el último texto ya revisado.
var _textos: Dictionary = {}
var _cuadros_nado: SpriteFrames
var _joystick: Control
var _palanca := Vector2.ZERO
var _dedo := -1
var _centro := Vector2.ZERO
var _reposo := Vector2.ZERO
var _botones: Dictionary = {}


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	activo = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or OS.get_environment("TACTIL") == "1"
	if not activo:
		return
	# Los textos que mencionan teclas hablan de lo que hay en pantalla.
	get_tree().node_added.connect(vigilar)
	for nodo in get_tree().root.find_children("*", "Control", true, false):
		vigilar(nodo)
	_joystick = Control.new()
	_joystick.name = "Joystick"
	# Ocupa toda la pantalla solo para dibujar; los toques los lee _input.
	_joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joystick.draw.connect(_dibujar_joystick)
	add_child(_joystick)
	for datos in [
		["interactuar", "E", 78.0],
		["saltar", "SALTAR", 78.0],
		["nadar", "NADAR", 78.0],
		["mochila", "MOCHILA", 60.0],
		["bitacora", "BITÁCORA", 60.0],
		["pausa", "PAUSA", 60.0],
	]:
		_botones[datos[0]] = _boton(datos[0], datos[1], datos[2])
	_guia = Label.new()
	_guia.add_theme_font_size_override("font_size", 34)
	_guia.add_theme_color_override("font_color", Color(1, 0.95, 0.7))
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.06, 0.18, 0.1, 0.92)
	fondo.border_color = Color(1, 0.84, 0.4)
	fondo.set_border_width_all(4)
	fondo.set_corner_radius_all(18)
	fondo.set_content_margin_all(16)
	_guia.add_theme_stylebox_override("normal", fondo)
	_guia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_guia.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_guia)
	get_viewport().size_changed.connect(_acomodar)
	_acomodar()


## Botón redondo que presiona una acción mientras el dedo está encima. Lleva el ícono de lo que hace.
func _boton(accion: String, texto: String, radio: float) -> TouchScreenButton:
	var boton := TouchScreenButton.new()
	boton.name = "Boton_" + accion
	# Nadar es la misma acción que saltar, pero con su propio botón para que se entienda.
	boton.action = "saltar" if accion == "nadar" else accion
	boton.texture_normal = _circulo(radio, Color(0.1, 0.27, 0.12, 0.72), Color(0.96, 0.9, 0.72, 0.9))
	boton.texture_pressed = _circulo(radio, Color(0.25, 0.55, 0.22, 0.88), Color(1, 1, 0.85, 1))
	boton.passby_press = true
	boton.pressed.connect(_aprendio.bind(accion))
	var ruta := CARPETA_ICONOS % accion
	if accion == "nadar" or ResourceLoader.exists(ruta):
		var icono := TextureRect.new()
		icono.name = "Icono"
		if accion != "nadar":
			icono.texture = load(ruta)
		icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icono.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lado := radio * 1.2
		icono.size = Vector2(lado, lado)
		icono.position = Vector2(radio, radio) - icono.size / 2.0
		icono.pivot_offset = icono.size / 2.0
		boton.add_child(icono)
		# Al presionar, el ícono se hunde un poco.
		boton.pressed.connect(func(): icono.scale = Vector2(0.88, 0.88))
		boton.released.connect(func(): icono.scale = Vector2.ONE)
		# Su nombre debajo: quien juega por primera vez no conoce los dibujos.
		var nombre := Label.new()
		nombre.text = "GARRA" if accion == "interactuar" else texto
		nombre.add_theme_font_size_override("font_size", 24)
		nombre.add_theme_constant_override("outline_size", 8)
		nombre.add_theme_color_override("font_outline_color", Color(0.05, 0.12, 0.06))
		nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nombre.size = Vector2(200, 30)
		nombre.position = Vector2(radio - 100, radio * 2 - 2)  # más arriba, el acento de BITÁCORA se pierde en el aro
		nombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		boton.add_child(nombre)
		add_child(boton)
		return boton
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.add_theme_font_size_override("font_size", 34 if radio > 70.0 else 19)
	etiqueta.add_theme_color_override("font_color", Color(1, 0.97, 0.85))
	etiqueta.add_theme_constant_override("outline_size", 6)
	etiqueta.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.04))
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	etiqueta.size = Vector2(radio * 2, radio * 2)
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boton.add_child(etiqueta)
	add_child(boton)
	return boton


## Círculo con borde crema y una orilla oscura delgada, con las orillas suavizadas.
func _circulo(radio: float, relleno: Color, borde: Color) -> ImageTexture:
	var lado := int(radio * 2)
	var imagen := Image.create(lado, lado, false, Image.FORMAT_RGBA8)
	var centro := Vector2(radio, radio)
	var orilla := Color(0.08, 0.05, 0.03, 0.7)
	for y in lado:
		for x in lado:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(centro)
			if d > radio:
				continue
			var color := relleno
			if d > radio - 2.5:
				color = orilla
			elif d > radio - 7.5:
				color = borde
			elif d > radio - 10.0:
				color = relleno.darkened(0.35)
			# Suaviza el último píxel de la orilla.
			color.a *= clampf(radio - d, 0.0, 1.0)
			imagen.set_pixel(x, y, color)
	return ImageTexture.create_from_image(imagen)


## El joystick espera a la izquierda, separado de la orilla; abajo a la derecha E y saltar, también
## separados de la orilla; arriba de ellos, en columna, pausa, bitácora y mochila.
func _acomodar() -> void:
	var tam := get_viewport().get_visible_rect().size
	_reposo = Vector2(150 + RADIO, tam.y - 120 - RADIO)
	_joystick.position = Vector2.ZERO
	_joystick.size = tam
	if _dedo < 0:
		_centro = _reposo
	_poner("interactuar", Vector2(tam.x - 270, tam.y - 290))
	_poner("saltar", Vector2(tam.x - 480, tam.y - 170))
	_poner("nadar", Vector2(tam.x - 480, tam.y - 170))
	_guia.size = Vector2(720, 0)
	_guia.position = Vector2(tam.x / 2.0 - 390, tam.y - 190)
	_poner("pausa", Vector2(tam.x - 170, 230))
	_poner("bitacora", Vector2(tam.x - 170, 370))
	_poner("mochila", Vector2(tam.x - 170, 510))


## Dónde se puede poner el pulgar para el joystick: la mitad izquierda, debajo del letrero del valle.
func _zona_joystick(punto: Vector2) -> bool:
	var tam := get_viewport().get_visible_rect().size
	return punto.x < tam.x * 0.45 and punto.y > tam.y * 0.28


func _poner(accion: String, centro: Vector2) -> void:
	var boton: TouchScreenButton = _botones[accion]
	var radio := boton.texture_normal.get_width() / 2.0
	boton.position = centro - Vector2(radio, radio)


func _process(_delta: float) -> void:
	if not activo:
		return
	var escena := get_tree().current_scene
	var jugando := escena != null and escena.is_in_group(&"jugable") and not get_tree().paused \
		and not Juego.entrada_bloqueada and not Dialogo.activo and not Transicion.en_curso
	var en_valle := jugando and escena.is_in_group(&"con_reloj")
	var decorador = escena.get("decorador") if escena else null
	var decorando: bool = decorador != null and decorador.activo
	_joystick.visible = jugando and not decorando
	var jugador := _jugador()
	var nadando: bool = jugador is Guardian and jugador.esta_nadando()
	# Al decorar no hay botones de juego: sus toques moverían lo que va en la mano.
	var botones := jugando and not decorando and jugador != null
	_botones["interactuar"].visible = botones
	_botones["saltar"].visible = botones and not en_valle and not nadando
	_botones["nadar"].visible = botones and nadando
	_botones["mochila"].visible = botones and en_valle and Granja.granja_abierta()
	_botones["bitacora"].visible = botones
	_botones["pausa"].visible = botones
	if nadando:
		_icono_de_nadar(jugador)
	# La garra late cuando hay algo cerca con qué usarla.
	var cerca: bool = jugador != null and jugador.interactuable_mas_cercano() != null
	var latido := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)
	_botones["interactuar"].modulate = Color.WHITE.lerp(Color(1.6, 1.5, 0.9), latido) if cerca else Color.WHITE
	_mostrar_guia(botones, jugador, cerca)
	revisar_textos()
	if not jugando and _dedo >= 0:
		_soltar_joystick()
	# Los letreros de teclas no sirven en el celular.
	if escena:
		var ayuda := escena.find_child("Ayuda", true, false)
		if ayuda is Label:
			ayuda.visible = false


func _input(evento: InputEvent) -> void:
	if not activo or not _joystick.visible:
		return
	if evento is InputEventScreenTouch:
		if evento.pressed and (_tocar_globito(evento.position) or _tocar_objeto(evento.position)):
			get_viewport().set_input_as_handled()
		elif evento.pressed and _dedo < 0 and _zona_joystick(evento.position):
			_dedo = evento.index
			var tam := get_viewport().get_visible_rect().size
			_centro = evento.position.clamp(Vector2(RADIO + 40, RADIO + 40), tam - Vector2(RADIO + 40, RADIO + 40))
			_mover_palanca(evento.position)
			get_viewport().set_input_as_handled()
		elif not evento.pressed and evento.index == _dedo:
			_soltar_joystick()
			get_viewport().set_input_as_handled()
	elif evento is InputEventScreenDrag and evento.index == _dedo:
		_mover_palanca(evento.position)
		get_viewport().set_input_as_handled()


func _mover_palanca(punto: Vector2) -> void:
	_palanca = (punto - _centro).limit_length(RADIO) / RADIO
	var dir := _palanca if _palanca.length() > ZONA_MUERTA else Vector2.ZERO
	_presionar("mover_derecha", maxf(dir.x, 0.0))
	_presionar("mover_izquierda", maxf(-dir.x, 0.0))
	_presionar("mover_abajo", maxf(dir.y, 0.0))
	_presionar("mover_arriba", maxf(-dir.y, 0.0))
	_joystick.queue_redraw()


func _presionar(accion: String, fuerza: float) -> void:
	if fuerza > 0.0:
		Input.action_press(accion, fuerza)
	else:
		Input.action_release(accion)


func _soltar_joystick() -> void:
	_dedo = -1
	_palanca = Vector2.ZERO
	_centro = _reposo
	for accion in ["mover_derecha", "mover_izquierda", "mover_abajo", "mover_arriba"]:
		Input.action_release(accion)
	_joystick.queue_redraw()


func _dibujar_joystick() -> void:
	var c := _centro - _joystick.position
	# Sin tocar se ve más tenue: es solo una pista de dónde va el pulgar.
	var a := 1.0 if _dedo >= 0 else 0.55
	_joystick.draw_circle(c, RADIO, Color(COLOR_BASE, COLOR_BASE.a * a))
	_joystick.draw_arc(c, RADIO, 0, TAU, 64, Color(COLOR_BORDE, COLOR_BORDE.a * a), 4.0)
	_joystick.draw_circle(c + _palanca * RADIO, RADIO * 0.45, Color(0.75, 1, 0.6, 0.75 * a))
	_joystick.draw_arc(c + _palanca * RADIO, RADIO * 0.45, 0, TAU, 48, Color(1, 1, 0.85, 0.9 * a), 3.0)


## Quien controla el jugador en la escena actual (null en los menús).
func _jugador() -> Node2D:
	var escena := get_tree().current_scene
	if escena == null:
		return null
	var jugador = escena.get("gara") if escena.is_in_group(&"con_reloj") else escena.get("guardian")
	return jugador if is_instance_valid(jugador) else null


# ---------------------------------------------------------------- Textos sin teclas

func vigilar(nodo: Node) -> void:
	if (nodo is Label or nodo is Button) and not _textos.has(nodo):
		_textos[nodo] = ""
		nodo.tree_exiting.connect(func(): _textos.erase(nodo), CONNECT_ONE_SHOT)


func revisar_textos() -> void:
	var escena := get_tree().current_scene
	var en_nivel := escena != null and escena.get("guardian") is Guardian
	for nodo in _textos:
		if nodo.text == _textos[nodo]:
			continue
		var nuevo := TextosTactiles.cambiar(nodo.text, en_nivel)
		if nuevo != nodo.text:
			nodo.text = nuevo
			# Los avisos sobre las cosas crecen hacia los dos lados para seguir centrados.
			if nodo is Label and nodo.get_parent() is Node2D:
				var centro: float = nodo.position.x + nodo.size.x * nodo.scale.x / 2.0
				nodo.z_index = 20
				nodo.add_theme_constant_override("outline_size", 8)
				nodo.add_theme_color_override("font_outline_color", Color(0.05, 0.1, 0.05))
				nodo.reset_size()
				nodo.position.x = centro - nodo.size.x * nodo.scale.x / 2.0
		_textos[nodo] = nodo.text


# ---------------------------------------------------------------- Tocar las cosas

## Tocar al personaje o la cosa que está cerca es lo mismo que usar la garra.
func _tocar_objeto(punto: Vector2) -> bool:
	var jugador := _jugador()
	var objeto: Node2D = jugador.interactuable_mas_cercano() if jugador else null
	if objeto == null:
		return false
	# Se toca el dibujo (arriba de su base) o su letrero, pero no los botones.
	var lugar: Vector2 = objeto.get_global_transform_with_canvas().origin
	if not Rect2(lugar - Vector2(130, 230), Vector2(260, 300)).has_point(punto):
		return false
	if _sobre_boton(punto):
		return false
	_aprendio("interactuar")
	var accion := InputEventAction.new()
	accion.action = &"interactuar"
	accion.pressed = true
	Input.parse_input_event(accion)
	get_tree().create_timer(0.1).timeout.connect(func():
		var soltar := InputEventAction.new()
		soltar.action = &"interactuar"
		Input.parse_input_event(soltar))
	return true


func _sobre_boton(punto: Vector2) -> bool:
	for boton: TouchScreenButton in _botones.values():
		var radio := boton.texture_normal.get_width() / 2.0
		if boton.visible and punto.distance_to(boton.position + Vector2(radio, radio)) <= radio:
			return true
	return false


## Los globitos de los animales y los comederos se tocan desde lejos (ver valle.tocar_globito).
func _tocar_globito(punto: Vector2) -> bool:
	var escena := get_tree().current_scene
	return escena.has_method("tocar_globito") and not _sobre_boton(punto) \
		and escena.tocar_globito(get_viewport().canvas_transform.affine_inverse() * punto)


# ---------------------------------------------------------------- Guía paso a paso

func _mostrar_guia(jugando: bool, jugador: Node2D, cerca: bool) -> void:
	_guia.visible = false
	var antes := _paso
	_paso = ""
	if not jugando:
		return
	var en_nivel := jugador is Guardian
	# [cuál, si toca enseñarla ahora]. Las de botones se dan por aprendidas al tocarlos (ver _aprendio).
	for paso in [
		["nadar", en_nivel and jugador.esta_nadando()],
		["trepar", en_nivel and not jugador._escalables.is_empty()],
		["garra" if en_nivel else "tocar", cerca],
		["mover", true],
		["saltar", en_nivel],
		["mochila", _botones["mochila"].visible],
		["bitacora", Bitacora.descubiertas() > 0],
	]:
		var marca: String = "guia_" + paso[0]
		if not paso[1] or Juego.tiene_marca(marca):
			continue
		if (paso[0] == "mover" and _palanca.length() > 0.6) or (paso[0] == "trepar" and jugador.esta_trepando()):
			Juego.marcar(marca)
			continue
		_paso = paso[0]
		_tiempo_paso = _tiempo_paso + get_process_delta_time() if _paso == antes else 0.0
		if _paso in ["mochila", "bitacora"] and _tiempo_paso > SEGUNDOS_AVISO:
			Juego.marcar(marca)
		_guia.text = GUIAS[paso[0]]
		_guia.visible = true
		return


## Se llama al tocar cada botón: abrir la bitácora o la mochila pausa el juego antes de que la guía se
## vuelva a revisar, así que no se puede esperar a verlo ahí.
func _aprendio(accion: String) -> void:
	if accion == "interactuar":
		if _paso in ["garra", "tocar"]:
			Juego.marcar("guia_" + _paso)
	elif accion in GUIAS:
		Juego.marcar("guia_" + accion)


## El ícono de nadar es el propio personaje nadando.
func _icono_de_nadar(jugador: Guardian) -> void:
	var cuadros := jugador.sprite.sprite_frames
	if cuadros == _cuadros_nado or not cuadros.has_animation(&"nadar"):
		return
	_cuadros_nado = cuadros
	var imagen := cuadros.get_frame_texture(&"nadar", 0).get_image()
	_botones["nadar"].get_node("Icono").texture = ImageTexture.create_from_image(imagen.get_region(imagen.get_used_rect()))
