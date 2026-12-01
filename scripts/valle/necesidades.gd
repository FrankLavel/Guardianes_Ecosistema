class_name Necesidades
extends Node2D
## Lo que le hace falta al guardián (comer, descansar o bañarse): una burbuja sobre su cabeza con el dibujo
## y, si hay que ir a un lugar, una flecha que apunta hacia allá. Solo después de restaurar el valle.

const BAJO := 25.0
const TE := preload("res://assets/ui/granja/te_manzanilla.png")
const COMIDA := preload("res://assets/ui/granja/elote_asado.png")
## Qué avisa cada una y cada cuántos segundos se repite mientras siga baja.
const AVISOS := {
	"lluvia": "Está lloviendo: si te mojas puedes enfermarte. Toca IMPERMEABLE o resguárdate en tu casa.",
	"resfriado": "Te resfriaste por mojarte. Tómate un té de manzanilla o duerme bien en tu cama.",
	"comida": "Tienes hambre y caminas más despacio. Abre tu mochila (I) y come algo.",
	"descanso": "Tienes sueño. Sigue la flecha a tu casa y descansa en la cama.",
	"bano": "Ya te hace falta un baño. Sigue la flecha hasta el río.",
}
const CADA := 60.0

var valle: Node2D
## A dónde ir por cada una (la comida va en la mochila: no tiene lugar).
var lugares: Dictionary = {}
var _cual := ""
var _falta := 0.0
var _tiempo := 0.0


func _ready() -> void:
	z_index = 30


## La más urgente ("" si todo está bien).
static func urgente() -> String:
	if not Juego.juego_terminado():
		return ""
	if Juego.lloviendo() and not Juego.impermeable:
		return "lluvia"
	if Juego.resfriado:
		return "resfriado"
	var peor := ""
	var menor := BAJO
	for par in [["comida", Juego.energia], ["descanso", Juego.descanso], ["bano", Juego.limpieza]]:
		if par[1] < menor:
			peor = par[0]
			menor = par[1]
	return peor


func _process(delta: float) -> void:
	_tiempo += delta
	var nueva := urgente()
	if nueva != _cual:
		_cual = nueva
		_falta = 0.0
	visible = not _cual.is_empty() and not (valle.decorador and valle.decorador.activo) and valle.gara.visible
	if not visible:
		return
	global_position = valle.gara.global_position
	_falta -= delta
	if _falta <= 0.0 and not Juego.entrada_bloqueada and not Dialogo.activo:
		_falta = CADA
		valle.hud.mostrar_objetivo(AVISOS[_cual], 8.0)
	queue_redraw()


func _draw() -> void:
	if _cual.is_empty():
		return
	var c := Vector2(0, -125 + sin(_tiempo * 3.0) * 3.0)
	draw_circle(c + Vector2(0, 2), 25, Color(0.1, 0.06, 0.03))
	draw_circle(c, 23, Color(1, 0.97, 0.86))
	draw_circle(c + Vector2(-8, 29), 5, Color(1, 0.97, 0.86))
	match _cual:
		"comida":
			draw_texture_rect(COMIDA, Rect2(c - Vector2(16, 16), Vector2(32, 32)), false)
		"descanso":
			for k in 3:
				var lado := 6.0 + k * 3.0
				var o := c + Vector2(-13 + k * 8, 9 - k * 9)
				draw_polyline([o + Vector2(0, -lado), o + Vector2(lado, -lado), o, o + Vector2(lado, 0)], Color(0.25, 0.3, 0.65), 3.0)
		"resfriado":
			draw_texture_rect(TE, Rect2(c - Vector2(17, 17), Vector2(34, 34)), false)
		"lluvia":
			# Cuánto va mojado: la orilla del globito se llena de azul.
			draw_arc(c, 20, -PI / 2, -PI / 2 + TAU * Juego.mojado / 100.0, 32, Color(0.2, 0.55, 0.9), 5.0)
			_gota(c, 0.8)
		"bano":
			_gota(c, 1.0)
	if not lugares.has(_cual):
		return
	var rumbo: Vector2 = lugares[_cual] - global_position
	if rumbo.length() < 140.0:
		return
	var dir := rumbo.normalized()
	var punta := Vector2(0, -35) + dir * (92.0 + sin(_tiempo * 5.0) * 6.0)
	var lado := dir.orthogonal()
	draw_colored_polygon([punta + dir * 20, punta - dir * 12 + lado * 17, punta - dir * 12 - lado * 17], Color(0.12, 0.07, 0.03))
	draw_colored_polygon([punta + dir * 14, punta - dir * 8 + lado * 11, punta - dir * 8 - lado * 11], Color(1, 0.84, 0.3))


func _gota(c: Vector2, k: float) -> void:
	draw_circle(c + Vector2(0, 5) * k, 10 * k, Color(0.2, 0.55, 0.9))
	draw_colored_polygon([c + Vector2(-9, 1) * k, c + Vector2(0, -16) * k, c + Vector2(9, 1) * k], Color(0.2, 0.55, 0.9))
	draw_circle(c + Vector2(-3, 6) * k, 3 * k, Color(0.8, 0.95, 1))
