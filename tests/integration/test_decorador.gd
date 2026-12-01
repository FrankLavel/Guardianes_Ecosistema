extends GutTest
## Lo de la granja no choca consigo mismo al acomodarlo.


func test_un_objeto_cabe_donde_esta_pero_no_encima_de_otro() -> void:
	var valle: Node2D = load("res://tests/integration/valle_falso.gd").new()
	add_child_autofree(valle)
	var decorador := Decorador.new()
	decorador.valle = valle
	valle.add_child(decorador)
	var arbol := _arbol(Vector2(1500, 700))
	valle.add_child(arbol)
	await wait_physics_frames(3)
	assert_true(decorador.cabe(arbol), "No se estorba a sí mismo")
	valle.add_child(_arbol(Vector2(1520, 700)))
	await wait_physics_frames(3)
	assert_false(decorador.cabe(arbol), "Otro árbol sí estorba")


func _arbol(pos: Vector2) -> StaticBody2D:
	var arbol := StaticBody2D.new()
	var forma := CollisionShape2D.new()
	forma.name = "CollisionShape2D"
	forma.shape = RectangleShape2D.new()
	forma.shape.size = Vector2(40, 24)
	arbol.add_child(forma)
	arbol.set_script(load("res://scripts/valle/adorno.gd"))
	arbol.position = pos
	return arbol
