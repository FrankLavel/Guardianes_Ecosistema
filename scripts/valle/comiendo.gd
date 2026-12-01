class_name Comiendo
extends Node2D
## El guardián sentado comiendo o tomando lo que escogió en su mochila: en una banca cercana, en la mesa
## de su casa o, si no hay dónde, en una mesita que aparece ahí mismo. Lo crea quien lo muestra (valle o
## casa) y termina solo: `await Comiendo.mostrar(...)`.

const CUADROS := "res://assets/characters/%s/%s_comer_frames.tres"
const MUEBLE := "res://assets/maps/valle/decoraciones/%s.png"
const JARRO := preload("res://assets/ui/granja/jarro.png")
const PLATO := preload("res://assets/ui/granja/plato.png")
const CORAZON := preload("res://assets/ui/granja/corazon.png")
const BEBIDAS := ["atole", "leche", "te_manzanilla", "agua_limon"]
const CALIENTES := ["atole", "te_manzanilla", "sopa_tarasca", "corundas", "huevos_frijoles", "quesadillas", "tortillas"]
const MORDIDAS := 4
const SORBOS := 3
## Altura de la boca y de las manos al frente de cada personaje (desde sus pies, a tamaño del valle).
const BOCA := {"nina": -55.0, "nino": -60.0}
const ANCHO_MESA := 86.0

var id := ""
var _bebida := false
var _cuerpo: AnimatedSprite2D
var _mano: Sprite2D
var _plato: Sprite2D
var _servido: Sprite2D
var _con_mesa := false
var _boca := -50.0
var _vapor := 0.0
var _caliente := false


## Sienta a `gara` en `lugar` (los pies) y lo muestra comiendo. `mesa`: con mesita enfrente; si la mesa ya
## está en el cuarto, `mesa_fija`. Al terminar `gara` vuelve a verse donde estaba.
static func mostrar(gara: GaraAerea, padre: Node2D, que: String, lugar: Vector2, mesa: bool, mesa_fija := false, escala := 1.0) -> void:
	var comida := Comiendo.new()
	comida.id = que
	comida.scale = Vector2.ONE * escala
	comida.position = lugar
	padre.add_child(comida)
	gara.visible = false
	var zoom := gara.camara.zoom
	var centro := gara.camara.offset
	var acercar := comida.create_tween().set_parallel()
	acercar.tween_property(gara.camara, "zoom", zoom * 1.45, 0.5).set_trans(Tween.TRANS_SINE)
	acercar.tween_property(gara.camara, "offset", centro + lugar - gara.global_position, 0.5).set_trans(Tween.TRANS_SINE)
	comida._armar(mesa, mesa_fija)
	await comida._comer()
	var alejar := comida.create_tween().set_parallel()
	alejar.tween_property(gara.camara, "zoom", zoom, 0.4).set_trans(Tween.TRANS_SINE)
	alejar.tween_property(gara.camara, "offset", centro, 0.4).set_trans(Tween.TRANS_SINE)
	await alejar.finished
	gara.visible = true
	comida.queue_free()


func _armar(mesa: bool, mesa_fija: bool) -> void:
	_bebida = id in BEBIDAS
	_caliente = id in CALIENTES
	_con_mesa = mesa
	_boca = BOCA[Juego.genero]
	if mesa and not mesa_fija:
		_mueble("banquito", 42.0, 2.0)
	_cuerpo = AnimatedSprite2D.new()
	var carpeta := "nina" if Juego.genero == "nina" else "gara"
	_cuerpo.sprite_frames = load(CUADROS % [carpeta, carpeta])
	_cuerpo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cuerpo.scale = Vector2(0.5, 0.5)
	_cuerpo.offset = Vector2(0, -104)
	_cuerpo.animation = &"tomar" if _bebida else &"comer"
	add_child(_cuerpo)
	if mesa:
		if not mesa_fija:
			_mueble("mesa", ANCHO_MESA, 26.0)
		_plato = Sprite2D.new()
		_plato.texture = PLATO
		_plato.scale = Vector2.ONE * 34.0 / PLATO.get_width()
		_plato.position = Vector2(0, -19)
		_plato.visible = not _bebida
		add_child(_plato)
	_servido = _comida(24.0)
	_servido.position = Vector2(0, -24)
	_servido.visible = mesa
	_mano = _comida(17.0)
	_mano.visible = false
	if mesa and not mesa_fija:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.25)


func _mueble(nombre: String, ancho: float, pie: float) -> void:
	var mueble := Sprite2D.new()
	mueble.texture = load(MUEBLE % nombre)
	mueble.scale = Vector2.ONE * ancho / mueble.texture.get_width()
	mueble.position = Vector2(0, pie - mueble.texture.get_height() * mueble.scale.y / 2.0)
	add_child(mueble)


func _comida(lado: float) -> Sprite2D:
	var pieza := Sprite2D.new()
	pieza.texture = JARRO if _bebida else Granja.icono(id)
	pieza.scale = Vector2.ONE * lado / maxf(pieza.texture.get_width(), pieza.texture.get_height())
	if _bebida:
		pieza.scale *= 1.15
	add_child(pieza)
	return pieza


## Lo que queda (1 = completo): se va cortando de un lado, como a mordidas.
func _dejar(cuanto: float) -> void:
	for pieza in [_servido, _mano]:
		var tam: Vector2 = pieza.texture.get_size()
		pieza.region_enabled = true
		pieza.region_rect = Rect2(Vector2.ZERO, Vector2(maxf(tam.x * cuanto, 1.0), tam.y))


func _comer() -> void:
	await _esperar(0.45)
	if _bebida:
		await _tomar()
	else:
		for k in MORDIDAS:
			# Lo que toma del plato es lo que se ve en su mano (no en los dos lados).
			_servido.visible = false
			_poner(1, Vector2(-14, _boca + 17.0))
			await _esperar(0.2)
			_poner(2, Vector2(-5, _boca + 8.0))
			await _esperar(0.2)
			_poner(3, Vector2(-5, _boca + 8.0))
			Sonido.efecto("morder", 0.12)
			_dejar(1.0 - float(k + 1) / MORDIDAS)
			_mano.visible = k < MORDIDAS - 1
			_moronas()
			await _esperar(0.22)
			_mano.visible = false
			_servido.visible = _con_mesa and k < MORDIDAS - 1
			for mastica in 2:
				_cuerpo.frame = 4
				create_tween().tween_property(_cuerpo, "scale:y", 0.485, 0.11)
				await _esperar(0.13)
				create_tween().tween_property(_cuerpo, "scale:y", 0.5, 0.11)
				await _esperar(0.13)
	_cuerpo.frame = 5
	Sonido.efecto("correcto")
	_corazones()
	_subio()
	await _esperar(1.1)


func _tomar() -> void:
	for k in SORBOS:
		_servido.visible = false
		_poner(0, Vector2(0, _boca + 14.0))
		await _esperar(0.22)
		_poner(1, Vector2(0, _boca + 8.0))
		await _esperar(0.2)
		_poner(2, Vector2(0, _boca + 4.0))
		Sonido.efecto("sorber", 0.1)
		create_tween().tween_property(_mano, "rotation", 0.22 + 0.12 * k, 0.25)
		await _esperar(0.25)
		_cuerpo.frame = 3
		await _esperar(0.55)
		create_tween().tween_property(_mano, "rotation", 0.0, 0.2)
		_poner(4, Vector2(0, _boca + 14.0))
		await _esperar(0.35)
	_mano.visible = not _con_mesa
	_servido.visible = _con_mesa
	_caliente = false


func _poner(cuadro: int, donde: Vector2) -> void:
	_cuerpo.frame = cuadro
	_mano.visible = true
	_mano.position = donde


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


func _moronas() -> void:
	for i in 6:
		var morona := ColorRect.new()
		morona.color = [Color(0.95, 0.8, 0.4), Color(0.85, 0.6, 0.3), Color(1, 0.92, 0.7)].pick_random()
		morona.size = Vector2(2, 2)
		morona.position = Vector2(randf_range(-8, 4), _boca + 4.0)
		morona.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(morona)
		var caer := morona.create_tween()
		caer.tween_property(morona, "position", morona.position + Vector2(randf_range(-14, 14), randf_range(18, 32)), 0.45) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		caer.tween_callback(morona.queue_free)


func _corazones() -> void:
	for k in 3:
		var corazon := Sprite2D.new()
		corazon.texture = CORAZON
		corazon.scale = Vector2.ZERO
		corazon.position = Vector2(-16 + k * 16, -82)
		add_child(corazon)
		var subir := corazon.create_tween()
		subir.tween_interval(k * 0.15)
		subir.tween_property(corazon, "scale", Vector2.ONE * 0.28, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		subir.tween_property(corazon, "position:y", -108.0, 0.7)
		subir.parallel().tween_property(corazon, "modulate:a", 0.0, 0.35).set_delay(0.35)


## "+30 de comida" que sube junto con los corazones.
func _subio() -> void:
	var texto := Label.new()
	texto.text = "+%d de comida" % int(Granja.datos["objetos"][id].get("energia", 0))
	texto.add_theme_font_size_override("font_size", 15)
	texto.add_theme_color_override("font_color", Color(0.85, 1, 0.6))
	texto.add_theme_color_override("font_outline_color", Color(0.08, 0.15, 0.05))
	texto.add_theme_constant_override("outline_size", 5)
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.size = Vector2(140, 20)
	texto.position = Vector2(-70, -108)
	add_child(texto)
	texto.create_tween().tween_property(texto, "position:y", -122.0, 1.0)


func _process(delta: float) -> void:
	_vapor += delta
	queue_redraw()
	# El vapor va por encima de todo: se dibuja desde la pieza que humea.
	for pieza in [_servido, _mano]:
		if pieza and not pieza.draw.is_connected(_humear):
			pieza.draw.connect(_humear.bind(pieza))
		if pieza:
			pieza.queue_redraw()


func _humear(pieza: Sprite2D) -> void:
	if not _caliente:
		return
	var k := 1.0 / pieza.scale.x
	var arriba: float = -pieza.texture.get_height() / 2.0
	for i in 3:
		var t := fmod(_vapor * 0.7 + i / 3.0, 1.0)
		var p := Vector2((i - 1) * 5.0 + sin(_vapor * 3.0 + i * 2.0 + t * 4.0) * 2.5, -t * 18.0) * k
		pieza.draw_circle(Vector2(p.x, arriba + p.y), (2.0 + t * 2.0) * k, Color(1, 1, 1, 0.4 * (1.0 - t)))
