class_name Taller
extends ZonaInteraccion
## Un taller de la granja en el valle (molino, quesería o colmena; ver Granja). Con E se recoge lo
## que está listo o se abre su panel. Hasta su nivel se ve, pero dice cuándo se abre.

const DIBUJO := "res://assets/maps/valle/objetos/%s.png"

@export var id := "molino"
@export var escala := 0.5

var _reloj := 0.0
var _dibujo: Sprite2D


func _ready() -> void:
	var ancho := 150.0
	# Las colmenas compradas ("colmena_2") usan el dibujo de la primera.
	var ruta := DIBUJO % id.get_slice("_", 0)
	if ResourceLoader.exists(ruta):
		var textura: Texture2D = load(ruta)
		_dibujo = Sprite2D.new()
		_dibujo.texture = textura
		_dibujo.scale = Vector2.ONE * escala
		_dibujo.offset = Vector2(0, -textura.get_height() / 2.0 + 20)
		add_child(_dibujo)
		ancho = textura.get_width() * escala * 0.8
	# El edificio no se atraviesa.
	var cuerpo := StaticBody2D.new()
	var forma := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(ancho, 50)
	forma.shape = rect
	forma.position = Vector2(0, -30)
	cuerpo.add_child(forma)
	add_child(cuerpo)
	super()
	add_to_group(&"movible")
	actualizar()
	Granja.talleres_cambio.connect(actualizar)


## Con qué nombre se guarda dónde quedó (ver Granja.posicion).
var clave: String:
	get:
		return id


## Lo que ocupa en el piso: el frente del edificio.
func huella() -> Rect2:
	var ancho := _dibujo.texture.get_width() * escala * 0.9 if _dibujo else 150.0
	return Rect2(global_position + Vector2(-ancho / 2.0, -70), Vector2(ancho, 85))


func contiene(punto: Vector2) -> bool:
	if _dibujo == null:
		return huella().has_point(punto)
	var tam := _dibujo.texture.get_size() * escala
	return Rect2(global_position + Vector2(-tam.x / 2.0, -tam.y + 10), tam).has_point(punto)


## El aviso dice cuánto falta mientras trabaja.
func _process(delta: float) -> void:
	_reloj += delta
	if _reloj >= 1.0:
		_reloj = 0.0
		actualizar()


func actualizar() -> void:
	var dato: Dictionary = Granja.dato_taller(id)
	var t := Granja.taller(id)
	var texto: String = "E  " + dato["nombre"]
	if not Granja.taller_abierto(id):
		texto = "%s · nivel %d" % [dato["nombre"], int(dato["nivel"])]
	elif int(t["listo"]) > 0:
		texto = "E  Sacar miel" if dato["entrada"].is_empty() else "E  Recoger"
	elif t["trabajando"]:
		texto = "%s · %d min" % [dato["nombre"], Granja.minutos_taller(id)]
	_aviso.text = texto


func _al_interactuar(_jugador: Node2D) -> void:
	# La miel se saca con su minijuego, desde el panel.
	if Granja.dato_taller(id)["entrada"].is_empty():
		Granja.abrir_taller(id)
		return
	var fila := 0
	var recogido := Granja.recoger_taller(id)
	for producto in recogido:
		Granja.mostrar_recogida(producto, int(recogido[producto]), global_position + Vector2(0, -60), fila)
		fila += 1
	if recogido.is_empty():
		Granja.abrir_taller(id)
	actualizar()
