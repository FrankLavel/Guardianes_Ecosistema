class_name PosteCerca
extends Node2D
## Un poste de cerca recta, con sus tablas hacia el poste de la derecha y hacia el de abajo. Con él se
## arman la cerca que pone el jugador (ver Cercas), los corrales girados y la cerca suelta girada.

const POSTE := preload("res://assets/maps/valle/objetos/poste_cerca.png")
const ALTO := 42.0
const ANCHO := 17.0
const ORILLA := Color(0.14, 0.08, 0.05)
const MADERA := Color(0.46, 0.29, 0.18)
const LUZ := Color(0.6, 0.4, 0.25)

## Distancia al poste siguiente hacia cada lado (0 = no hay tablas).
var derecha := 0.0
var abajo := 0.0
## Portón abierto: dos postes con un travesaño arriba, por donde sí se pasa.
var porton := false
## El portón de una cerca vertical: sus postes van arriba y abajo.
var vertical := false
const MEDIO := 25.0


## Cuerpo que no deja atravesar este poste ni sus tablas.
func formas() -> Array[CollisionShape2D]:
	var lista: Array[CollisionShape2D] = []
	if porton:
		# Solo chocan sus dos postes y las tablas que lo unen con la cerca de junto.
		for caja in [Rect2(_lado() - Vector2(6, 6), Vector2(12, 12)), Rect2(-_lado() - Vector2(6, 6), Vector2(12, 12)),
				Rect2(MEDIO, -6, derecha, 12), Rect2(-6, MEDIO, 12, abajo)]:
			if caja.size.x > 0.0 and caja.size.y > 0.0:
				lista.append(_forma(caja))
		return lista
	for caja in [Rect2(-8, -8, 16, 16), Rect2(0, -6, derecha, 12), Rect2(-6, 0, 12, abajo)]:
		if caja.size.x <= 0.0 or caja.size.y <= 0.0:
			continue
		lista.append(_forma(caja))
	return lista


func _lado() -> Vector2:
	return Vector2(0, MEDIO) if vertical else Vector2(MEDIO, 0)


func _forma(caja: Rect2) -> CollisionShape2D:
	var forma := CollisionShape2D.new()
	forma.shape = RectangleShape2D.new()
	forma.shape.size = caja.size
	forma.position = caja.get_center()
	return forma


func _draw() -> void:
	if porton:
		var alto := ALTO * (0.8 if vertical else 1.5)
		if abajo > 0.0:
			_tablas_abajo(MEDIO)
		if derecha > 0.0:
			_tablas_derecha(MEDIO)
		_poste(-_lado(), alto)
		_poste(_lado(), alto)
		# En una cerca vertical el travesaño taparía la abertura.
		if not vertical:
			_tabla(Rect2(-34, -alto - 4, 68, 12))
		return
	if abajo > 0.0:
		_tablas_abajo(0.0)
	if derecha > 0.0:
		_tablas_derecha(0.0)
	_poste(Vector2.ZERO, ALTO)


func _tablas_abajo(desde: float) -> void:
	for x in [-5.0, 1.0]:
		_tabla(Rect2(x, desde - 28, 6, abajo))


func _tablas_derecha(desde: float) -> void:
	for y in [-34.0, -19.0]:
		_tabla(Rect2(desde, y, derecha, 9))


func _poste(pie: Vector2, alto: float) -> void:
	draw_texture_rect(POSTE, Rect2(pie + Vector2(-ANCHO / 2.0, 4 - alto), Vector2(ANCHO, alto)), false)


func _tabla(r: Rect2) -> void:
	draw_rect(r, ORILLA)
	draw_rect(r.grow(-2), MADERA)
	var luz := r.grow(-2)
	if r.size.x >= r.size.y:
		luz.size.y = 2
	else:
		luz.size.x = 2
	draw_rect(luz, LUZ)


## Los postes de una cerca de `desde` a `hasta` (horizontal o vertical), separados unos 50 px.
static func hilera(desde: Vector2, hasta: Vector2) -> Array[PosteCerca]:
	var lista: Array[PosteCerca] = []
	var tramos := maxi(1, roundi(desde.distance_to(hasta) / 50.0))
	var paso := (hasta - desde) / tramos
	for i in tramos + 1:
		var poste := PosteCerca.new()
		poste.position = desde + paso * i
		if i < tramos:
			poste.derecha = paso.x
			poste.abajo = paso.y
		lista.append(poste)
	return lista
