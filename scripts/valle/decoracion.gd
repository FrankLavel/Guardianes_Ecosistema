class_name Decoracion
extends Node2D
## Una decoración que el jugador puso en la granja (se pone y se mueve en el modo decorar, ver
## Decorador). El farol además alumbra de noche.

const DIBUJO := "res://assets/maps/valle/decoraciones/%s.png"

var id := "cempasuchil"
## Lo que quedó guardado en Juego.decoraciones["puestas"] ({} mientras todavía está en la mano).
var puesta: Dictionary = {}

## Volteada como en un espejo (botón GIRAR del modo decorar).
## La banca tiene un dibujo por cada lado; las demás, al derecho y al revés.
const VISTAS := {"banca": [["banca", false], ["banca_frente", false], ["banca_lado", false], ["banca_atras", false],
	["banca_lado", true], ["banca", true]]}
var giro := 0

var _dibujo: Sprite2D
var _luz: PointLight2D


func _ready() -> void:
	add_to_group(&"movible")
	_dibujo = Sprite2D.new()
	add_child(_dibujo)
	# Antes solo se volteaban ("girada"): esa es la última vista.
	var de_antes := _vistas().size() - 1 if puesta.get("girada", false) else giro
	poner_giro(int(puesta.get("giro", de_antes)))
	if id == "farol":
		var degradado := Gradient.new()
		degradado.set_color(0, Color(1, 0.85, 0.5, 1))
		degradado.set_color(1, Color(1, 0.7, 0.3, 0))
		var textura := GradientTexture2D.new()
		textura.gradient = degradado
		textura.fill = GradientTexture2D.FILL_RADIAL
		textura.fill_from = Vector2(0.5, 0.5)
		textura.fill_to = Vector2(1.0, 0.5)
		textura.width = 256
		textura.height = 256
		_luz = PointLight2D.new()
		_luz.texture = textura
		_luz.energy = 0.9
		_luz.texture_scale = 1.3
		_luz.position = Vector2(0, -100)
		add_child(_luz)


func _vistas() -> Array:
	return VISTAS.get(id, [[id, false], [id, true]])


func girar() -> void:
	poner_giro(giro + 1)


func poner_giro(nuevo: int) -> void:
	giro = posmod(nuevo, _vistas().size())
	var vista: Array = _vistas()[giro]
	_dibujo.texture = load(DIBUJO % vista[0])
	_dibujo.flip_h = vista[1]
	_dibujo.scale = Vector2.ONE * (_ancho() / _dibujo.texture.get_width() if vista[0] == id else 1.0 / 3.0)
	_dibujo.offset = Vector2(0, -_dibujo.texture.get_height() / 2.0)


func _process(_delta: float) -> void:
	if _luz:
		_luz.enabled = Juego.hora >= 19.0 or Juego.hora < 6.0


func _ancho() -> float:
	return float(Granja.datos["decoraciones"][id]["ancho"])


## Lo que ocupa en el piso (para que nada se le encime).
func huella() -> Rect2:
	var ancho := _dibujo.texture.get_width() * _dibujo.scale.x
	# De lado es larga hacia el fondo.
	var fondo := 56.0 if _vistas()[giro][0] == "banca_lado" else 26.0
	return Rect2(global_position + Vector2(-ancho / 2.0, 8.0 - fondo), Vector2(ancho, fondo))


## Si el mouse está sobre el dibujo (para agarrarla).
func contiene(punto: Vector2) -> bool:
	var alto := _dibujo.texture.get_height() * _dibujo.scale.y
	var ancho := maxf(_dibujo.texture.get_width() * _dibujo.scale.x, 60.0)
	return Rect2(global_position + Vector2(-ancho / 2.0, -alto), Vector2(ancho, alto)).has_point(punto)
