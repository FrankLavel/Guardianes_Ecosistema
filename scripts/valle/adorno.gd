extends StaticBody2D
## Árbol, arbusto o roca del valle que se puede mover en el modo decorar, dentro de la granja (ver
## Decorador). Se le pone a los adornos de la escena del valle al crear la granja.

## Con qué nombre se guarda dónde quedó (ver Granja.posicion).
var clave: String:
	get:
		return "adorno:" + String(name)


## Solo la cerca suelta se gira: 0 diagonal, 1 diagonal al revés, 2 horizontal, 3 vertical.
var giro := 0
var se_gira: bool:
	get:
		return String(name).begins_with("Cerca")


func girar() -> void:
	if se_gira:
		poner_giro((giro + 1) % 4)


func poner_giro(nuevo: int) -> void:
	giro = nuevo
	var dibujo := get_node("Sprite2D") as Sprite2D
	for hijo in get_children():
		if hijo is CollisionShape2D or hijo is PosteCerca:
			remove_child(hijo)
			hijo.queue_free()
	dibujo.visible = giro < 2
	dibujo.flip_h = giro == 1
	if giro < 2:
		add_child(Corral.choque_de_cerca(dibujo))
		return
	var medio := Vector2(100, 0) if giro == 2 else Vector2(0, 100)
	y_sort_enabled = true
	for poste in PosteCerca.hilera(-medio, medio):
		add_child(poste)
		for forma in poste.formas():
			forma.position += poste.position
			add_child(forma)


## Lo que ocupa en el piso: su tronco (la forma con la que choca).
func huella() -> Rect2:
	if se_gira and giro >= 2:
		return Rect2(global_position - (Vector2(110, 10) if giro == 2 else Vector2(10, 110)),
			Vector2(220, 20) if giro == 2 else Vector2(20, 220))
	# La cerca suelta no trae forma en la escena: su choque es una línea (ver Corral.choque_de_cerca).
	for hijo in get_children():
		if hijo is CollisionShape2D and hijo.shape is SegmentShape2D:
			return Rect2(global_position + hijo.position + hijo.shape.a, Vector2.ZERO).expand(
				global_position + hijo.position + hijo.shape.b).grow(6)
	var forma := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if forma and forma.shape is RectangleShape2D:
		var tam: Vector2 = forma.shape.size
		return Rect2(global_position + forma.position - tam / 2.0, tam).grow(6)
	return Rect2(global_position - Vector2(30, 20), Vector2(60, 30))


## Si el mouse está sobre el dibujo.
func contiene(punto: Vector2) -> bool:
	if se_gira and giro >= 2:
		return huella().grow_individual(15, 60, 15, 15).has_point(punto)
	var dibujo := get_node_or_null("Sprite2D") as Sprite2D
	if dibujo == null or dibujo.texture == null:
		return huella().has_point(punto)
	var tam := dibujo.texture.get_size() * dibujo.scale
	var centro := global_position + dibujo.position + dibujo.offset * dibujo.scale
	return Rect2(centro - tam / 2.0, tam).has_point(punto)
