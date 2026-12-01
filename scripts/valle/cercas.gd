class_name Cercas
extends Node
## La cerca que pone el jugador en el modo decorar (Juego.cercas): un poste por cuadrito, unido con los de
## junto. Los postes van en los Objetos del valle para ordenarse con los árboles y el guardián.

var objetos: Node2D
var _postes: Array[Node2D] = []


func _ready() -> void:
	Granja.cercas_cambio.connect(dibujar)
	dibujar()


func dibujar() -> void:
	for poste in _postes:
		poste.queue_free()
	_postes.clear()
	for clave: String in Juego.cercas:
		var celda := Granja.celda_de_clave(clave)
		var poste := PosteCerca.new()
		poste.position = Granja.rect_de_camino(celda).get_center()
		poste.porton = Juego.cercas[clave] == "porton"
		if not poste.porton:
			poste.derecha = _hasta(celda + Vector2i.RIGHT)
			poste.abajo = _hasta(celda + Vector2i.DOWN)
		else:
			# Las tablas de la cerca de arriba y de la izquierda ya llegan a él; él se une con las otras dos.
			var derecha := Granja.cerca_en(celda + Vector2i.RIGHT) == "cerca"
			var abajo := Granja.cerca_en(celda + Vector2i.DOWN) == "cerca"
			poste.vertical = (abajo or Granja.cerca_en(celda + Vector2i.UP) == "cerca") \
				and not derecha and Granja.cerca_en(celda + Vector2i.LEFT) != "cerca"
			poste.derecha = PosteCerca.MEDIO if derecha and not poste.vertical else 0.0
			poste.abajo = PosteCerca.MEDIO if abajo and poste.vertical else 0.0
		var cuerpo := StaticBody2D.new()
		for forma in poste.formas():
			cuerpo.add_child(forma)
		poste.add_child(cuerpo)
		objetos.add_child(poste)
		_postes.append(poste)


func _hasta(vecina: Vector2i) -> float:
	match Granja.cerca_en(vecina):
		"cerca":
			return Granja.CELDA_CAMINO
		"porton":
			return Granja.CELDA_CAMINO / 2.0
	return 0.0
