extends CanvasLayer
## Interfaz del valle: zonas restauradas y objetivo actual.

@onready var etiqueta_progreso: Label = %Progreso
@onready var etiqueta_objetivo: Label = %Objetivo
@onready var _panel_objetivo: Control = %PanelObjetivo

var _animacion: Tween
var _barras: GridContainer


func _ready() -> void:
	_panel_objetivo.visible = false
	# Tres barras con nombre: comida (la energía de siempre), descanso y baño.
	_barras = GridContainer.new()
	_barras.columns = 2
	_barras.add_theme_constant_override("h_separation", 12)
	%Energia.get_parent().add_child(_barras)
	for nombre in ["Comida", "Descanso", "Baño"]:
		var etiqueta := Label.new()
		etiqueta.text = nombre
		etiqueta.add_theme_font_size_override("font_size", 22)
		_barras.add_child(etiqueta)
		var barra: ProgressBar = %Energia if nombre == "Comida" else ProgressBar.new()
		if nombre == "Comida":
			barra.reparent(_barras)
			barra.visible = true
		else:
			barra.show_percentage = false
			barra.custom_minimum_size = Vector2(0, 14)
			_barras.add_child(barra)
		barra.custom_minimum_size.x = 250
		barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_barras.visible = false


## Barra de energía del guardián (solo después del final).
func actualizar_energia(valor: float) -> void:
	_barras.visible = Juego.juego_terminado()
	var valores := [valor, Juego.descanso, Juego.limpieza]
	for i in 3:
		var barra: ProgressBar = _barras.get_child(i * 2 + 1)
		barra.value = valores[i]
		barra.modulate = Color(1, 0.5, 0.4) if valores[i] < 25.0 else Color(0.7, 1, 0.6)


## Nivel de la granja (aparece cuando la granja existe, al restaurar el río).
func actualizar_nivel() -> void:
	%Nivel.visible = Granja.granja_abierta()
	var avance: Array = Granja.progreso_nivel()
	%Nivel.text = "Nivel %d  ·  %d / %d exp." % [Granja.nivel(), avance[0], avance[1]]


func actualizar_reloj() -> void:
	%Reloj.text = "Día %d · %s%s" % [Juego.dia, Juego.texto_hora(), " · Lluvia" if Juego.lloviendo() else ""]


## `hojas` < 0: todavía no se muestran (se ganan después del final).
func actualizar_progreso(restauradas: int, total: int, hojas := -1) -> void:
	etiqueta_progreso.text = "Zonas restauradas: %d / %d" % [restauradas, total]
	if hojas >= 0:
		etiqueta_progreso.text += "   ·   Hojas: %d" % hojas


## `segundos` > 0: el mensaje se desvanece solo después de ese tiempo.
func mostrar_objetivo(texto: String, segundos := 0.0) -> void:
	etiqueta_objetivo.text = texto
	_panel_objetivo.visible = true
	_panel_objetivo.modulate.a = 0.0
	if _animacion:
		_animacion.kill()
	_animacion = create_tween()
	_animacion.tween_property(_panel_objetivo, "modulate:a", 1.0, 0.4)
	if segundos > 0.0:
		_animacion.tween_interval(segundos)
		_animacion.tween_property(_panel_objetivo, "modulate:a", 0.0, 0.6)
