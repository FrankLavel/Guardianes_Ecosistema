class_name Corral
extends Node2D
## Corral de una especie: cuatro tramos de la cerca del valle en forma de rombo, centrados en la
## posición. Las aves (gallina, guajolote) tienen un gallinero adentro donde pasan la noche. Se mueve en
## el modo decorar (ver Decorador) y los animales se van con él.

const CERCA := preload("res://assets/maps/valle/objetos/cerca.png")
const GALLINERO := "res://assets/maps/valle/objetos/gallinero.png"
## Por donde caminan los animales, alrededor del centro (con tamaño 1).
const PASEO := Vector2(270, 130)
## Dónde va el gallinero (al fondo del corral, con tamaño 1), qué tan ancho es y dónde queda el pie de
## su rampa (por donde entran las aves), contando desde el gallinero.
const LUGAR_GALLINERO := Vector2(-70, 40)
const ANCHO_GALLINERO := 170.0
const COBERTIZO := preload("res://assets/maps/valle/objetos/cobertizo.png")
var con_cobertizo := false
const RAMPA := Vector2(78, -4)

var especie := "gallina"
var animales: Array[AnimalValle] = []
## Tamaño del corral de la especie (data/granja.json) y cuánto crece con más animales (ver ajustar).
var base := 1.0
var tamano := 1.0
var con_gallinero := false
## 0: en rombo; 1: recto, a lo ancho; 2: recto, a lo largo (botón GIRAR del modo decorar).
var giro := 0
## Medio ancho y medio largo del corral recto en cada giro (con tamaño 1).
const RECTO := [Vector2.ZERO, Vector2(260, 115), Vector2(150, 200)]
var _cuerpo: StaticBody2D
## El comedero va en la orilla de enfrente (lo pone el valle; ver Comedero).
var comedero: Comedero:
	set(valor):
		comedero = valor
		add_child(comedero)
		_acomodar_comedero()

## Con qué nombre se guarda dónde quedó (el de la gallina usa el nombre de cuando había un solo corral).
var clave: String:
	get:
		return "corral" if especie == "gallina" else "corral_" + especie


func _ready() -> void:
	add_to_group(&"movible")
	giro = Granja.giro(clave) % 3
	# Los tramos se ordenan con lo demás del valle: el de atrás queda detrás de los animales.
	y_sort_enabled = true
	_poner_cerca()


## Forma de choque de un tramo de cerca (el dibujo es una cerca en diagonal): una línea por la base de
## los postes, para que el guardián no la atraviese. Sirve para los corrales y la cerca suelta del valle.
static func choque_de_cerca(tramo: Sprite2D) -> CollisionShape2D:
	var forma := SegmentShape2D.new()
	var lado := -1.0 if tramo.flip_h else 1.0
	forma.a = Vector2(-200.0 * lado, -25.0) * tramo.scale
	forma.b = Vector2(200.0 * lado, -210.0) * tramo.scale
	var choque := CollisionShape2D.new()
	choque.shape = forma
	choque.position = tramo.position
	return choque


func _poner_cerca() -> void:
	for hijo in get_children():
		if hijo != comedero:
			hijo.queue_free()
	_acomodar_comedero()
	_cuerpo = StaticBody2D.new()
	add_child(_cuerpo)
	if giro > 0:
		_poner_cerca_recta()
	for tramo in [] if giro > 0 else [[Vector2(-140, -22), false], [Vector2(140, -22), true], [Vector2(-140, 150), true], [Vector2(140, 150), false]]:
		var cerca := Sprite2D.new()
		cerca.texture = CERCA
		cerca.scale = Vector2(0.66, 0.6) * tamano
		cerca.offset = Vector2(0, -CERCA.get_height() / 2.0)
		cerca.flip_h = tramo[1]
		cerca.position = tramo[0] * tamano
		add_child(cerca)
		_cuerpo.add_child(choque_de_cerca(cerca))
	if con_cobertizo:
		var techo := Sprite2D.new()
		techo.name = "Cobertizo"
		techo.texture = COBERTIZO
		techo.scale = Vector2.ONE * 150.0 * tamano / COBERTIZO.get_width()
		# Su pie queda al fondo, para que los animales se vean adentro y no tapados.
		techo.position = (lugar_gallinero() + Vector2(0, -45)) * tamano
		techo.offset = Vector2(0, -COBERTIZO.get_height() / 2.0 + 45.0 * tamano / techo.scale.y)
		add_child(techo)
	if con_gallinero and ResourceLoader.exists(GALLINERO):
		var gallinero := Sprite2D.new()
		gallinero.name = "Gallinero"
		gallinero.texture = load(GALLINERO)
		gallinero.scale = Vector2.ONE * ANCHO_GALLINERO * tamano / gallinero.texture.get_width()
		gallinero.offset = Vector2(0, -gallinero.texture.get_height() / 2.0)
		gallinero.position = lugar_gallinero() * tamano
		add_child(gallinero)


## Corral recto: cuatro hileras de postes, sólidas, ordenadas con los animales.
func _poner_cerca_recta() -> void:
	var m: Vector2 = RECTO[giro] * tamano
	for lado in [[-m, Vector2(m.x, -m.y)], [Vector2(-m.x, m.y), m], [-m, Vector2(-m.x, m.y)], [Vector2(m.x, -m.y), m]]:
		for poste in PosteCerca.hilera(lado[0], lado[1]):
			add_child(poste)
			for forma in poste.formas():
				forma.position += poste.position
				_cuerpo.add_child(forma)


func lugar_gallinero() -> Vector2:
	return [LUGAR_GALLINERO, Vector2(-140, 20), Vector2(-40, -30)][giro]


## Lo gira sobre su centro, con sus animales adentro.
func girar() -> void:
	poner_giro((giro + 1) % 3)


func poner_giro(nuevo: int) -> void:
	if nuevo == giro:
		return
	giro = nuevo
	_poner_cerca()
	var zona := paseo()
	for animal in animales:
		animal.zona_paseo = zona
		animal.global_position = animal.global_position.clamp(zona.position, zona.end) if animal.visible \
			else global_position + puerta_local()
		animal.reiniciar_paseo()


func poner_cobertizo(si: bool) -> void:
	if si != con_cobertizo:
		con_cobertizo = si
		_poner_cerca()


## Dónde se resguardan de la lluvia (Vector2.ZERO = no tienen techo).
func refugio() -> Vector2:
	return global_position + (lugar_gallinero() + Vector2(10, -6)) * tamano if con_cobertizo else Vector2.ZERO


func _acomodar_comedero() -> void:
	if comedero:
		comedero.position = Vector2(40, 78) * tamano
		# Adentro, junto a la cerca de enfrente: se alcanza desde afuera.
		if giro > 0:
			comedero.position = Vector2(0, RECTO[giro].y * tamano - 42)


## El pie de la rampa del gallinero.
func puerta_local() -> Vector2:
	return (lugar_gallinero() + RAMPA) * tamano


## Con 3 o 4 animales el corral se hace un poco más grande.
func ajustar(cuantos: int) -> void:
	var nuevo := base * (1.0 if cuantos <= 2 else 1.2)
	if is_equal_approx(nuevo, tamano):
		return
	tamano = nuevo
	if is_inside_tree():
		_poner_cerca()
	for animal in animales:
		animal.zona_paseo = paseo()
		animal.reiniciar_paseo()


func paseo() -> Rect2:
	if giro > 0:
		# Dentro de la cerca, dejando lugar para lo alto del dibujo.
		var medio: Vector2 = RECTO[giro] * tamano - Vector2(45, 35)
		return Rect2(global_position - medio, medio * 2.0)
	var tam := PASEO * tamano
	return Rect2(global_position + Vector2(0, 64) * tamano - tam / 2.0, tam)


## Lo que ocupa la cerca dibujada (cada tramo mide 274 x 184 con tamaño 1).
func huella() -> Rect2:
	if giro > 0:
		var medio: Vector2 = RECTO[giro] * tamano + Vector2(12, 12)
		return Rect2(global_position - medio, medio * 2.0)
	return Rect2(global_position + Vector2(-280, -210) * tamano, Vector2(560, 370) * tamano)


func contiene(punto: Vector2) -> bool:
	return huella().has_point(punto)


func agregar(animal: AnimalValle) -> void:
	animales.append(animal)
	animal.zona_paseo = paseo()


## Mueve la cerca y a los animales con ella (y siguen paseando dentro).
func mover_a(destino: Vector2) -> void:
	var cambio := destino - global_position
	global_position = destino
	for animal in animales:
		animal.global_position += cambio
		animal.zona_paseo = paseo()
		animal.reiniciar_paseo()
