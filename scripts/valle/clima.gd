class_name Clima
extends CanvasLayer
## El cielo del valle: lluvia (ver Juego.lloviendo), luciérnagas de noche y neblina al amanecer y al
## anochecer. Va en su propia capa para que la noche no oscurezca las luces; todo se dibuja de una vez.

const GOTAS := 220
const LUCIERNAGAS := 40
const NUBES := 16

var _lienzo := Control.new()
var _tiempo := 0.0
var _lluvia := 0.0
var _luces := 0.0
var _neblina := 0.0
var _bruma: GradientTexture2D
var _gotas: Array[Vector3] = []
var _semillas: Array[Vector2] = []


func _ready() -> void:
	layer = 0
	_lienzo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.draw.connect(_dibujar)
	add_child(_lienzo)
	for i in GOTAS:
		_gotas.append(Vector3(randf(), randf(), randf_range(0.75, 1.25)))
	for i in maxi(LUCIERNAGAS, NUBES):
		_semillas.append(Vector2(randf(), randf()))
	var degradado := Gradient.new()
	degradado.set_color(0, Color(1, 1, 1, 0.55))
	degradado.set_color(1, Color(1, 1, 1, 0))
	_bruma = GradientTexture2D.new()
	_bruma.gradient = degradado
	_bruma.fill = GradientTexture2D.FILL_RADIAL
	_bruma.fill_from = Vector2(0.5, 0.5)
	_bruma.fill_to = Vector2(1.0, 0.5)
	_bruma.width = 128
	_bruma.height = 64
	_acercar(1.0)


## Cuánta neblina (0 a 1) hay a esa hora: la más espesa a las 6 de la mañana y a las 9 de la noche.
static func neblina_a(hora: float) -> float:
	return maxf(clampf(1.0 - absf(hora - 6.0) / 2.0, 0.0, 1.0), 0.6 * clampf(1.0 - absf(hora - 21.0) / 1.5, 0.0, 1.0))


static func hay_luciernagas(hora: float) -> bool:
	return hora >= 19.5 or hora < 5.0


func _process(delta: float) -> void:
	_tiempo += delta
	_acercar(minf(delta * 0.7, 1.0))
	if _lluvia > 0.01 or _luces > 0.01 or _neblina > 0.01:
		_lienzo.visible = true
		_lienzo.queue_redraw()
	else:
		_lienzo.visible = false


## Todo empieza y termina poco a poco.
func _acercar(cuanto: float) -> void:
	var llueve := Juego.lloviendo()
	_lluvia = lerpf(_lluvia, 1.0 if llueve else 0.0, cuanto)
	_luces = lerpf(_luces, 1.0 if hay_luciernagas(Juego.hora) and not llueve and Juego.juego_terminado() else 0.0, cuanto)
	_neblina = lerpf(_neblina, neblina_a(Juego.hora) if Juego.juego_terminado() else 0.0, cuanto)


func _dibujar() -> void:
	var tam := _lienzo.get_viewport_rect().size
	var camara := -_lienzo.get_viewport().canvas_transform.origin
	if _neblina > 0.01:
		for i in NUBES:
			var ancho := 900.0 + 500.0 * _semillas[i].y
			var recorrido := Vector2(tam.x + ancho, tam.y + 300.0)
			var p := Vector2(_semillas[i].x * recorrido.x + _tiempo * (14.0 + i * 3.0), _semillas[i].y * recorrido.y) - camara * 0.9
			p = p.posmodv(recorrido) - Vector2(ancho, 300.0)
			_lienzo.draw_texture_rect(_bruma, Rect2(p, Vector2(ancho, 300.0)), false, Color(0.86, 0.92, 0.95, _neblina * 0.8))
	if _luces > 0.01:
		for i in LUCIERNAGAS:
			var fase := _semillas[i].x * TAU
			var p := Vector2(_semillas[i].x * tam.x, _semillas[i].y * tam.y) - camara
			p += Vector2(sin(_tiempo * 0.5 + fase * 3.0) * 60.0, cos(_tiempo * 0.7 + fase * 5.0) * 40.0)
			p = p.posmodv(tam)
			var brillo := _luces * pow(maxf(0.0, sin(_tiempo * 1.6 + fase * 7.0)), 2.0)
			_lienzo.draw_circle(p, 24.0, Color(0.75, 1.0, 0.35, brillo * 0.16))
			_lienzo.draw_circle(p, 12.0, Color(0.85, 1.0, 0.4, brillo * 0.35))
			_lienzo.draw_circle(p, 5.0, Color(1.0, 1.0, 0.7, brillo))
	if _lluvia > 0.01:
		var lineas := PackedVector2Array()
		var charcos := Color(0.8, 0.9, 1.0, 0.65 * _lluvia)
		for i in GOTAS:
			var g := _gotas[i]
			var p := (Vector2(g.x * tam.x, g.y * tam.y) + Vector2(-220.0, 1250.0) * _tiempo * g.z - camara).posmodv(tam)
			lineas.append(p)
			lineas.append(p + Vector2(7.0, -40.0) * g.z)
			# Salpicaduras donde caen.
			if i % 4 == 0:
				var ciclo := fmod(_tiempo * 2.2 + g.x * 9.0, 1.0)
				var s := (Vector2(g.y * tam.x, g.x * tam.y) - camara).posmodv(tam)
				_lienzo.draw_arc(s, 2.0 + ciclo * 9.0, PI, TAU, 8, Color(charcos, charcos.a * (1.0 - ciclo)), 2.0)
		_lienzo.draw_multiline(lineas, Color(0.75, 0.87, 1.0, 0.75 * _lluvia), 3.0)
