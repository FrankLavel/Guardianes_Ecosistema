class_name TextosTactiles
extends RefCounted
## En pantallas táctiles, los textos que mencionan teclas ("presiona E", "(I)", "Tab: ...") se cambian
## por lo que hay que tocar. Tactil revisa todas las etiquetas y botones y les aplica cambiar().

## Frases completas primero (las instrucciones de los minijuegos), luego trozos.
const CAMBIOS := [
	["E  ▶", "Toca la pantalla para continuar  ▶"],
	["Presiona ← y → (o A y D) una y otra vez, o haz clic a cada lado.", "Toca un lado y luego el otro, una y otra vez."],
	["Presiona E o haz clic muchas veces.", "Toca muchas veces."],
	["Presiona E o haz clic cuando la marca blanca esté en lo verde.", "Toca cuando la marca blanca esté en lo verde."],
	["Tab: abrir la bitácora", "Toca el libro para abrir la bitácora"],
	["presiona ↑ para trepar", "empuja el joystick hacia arriba para trepar"],
	["trepa con ↑", "trepa con el joystick hacia arriba"],
	["presiona E", "usa el botón de la garra"],
	["Presiona E", "Usa el botón de la garra"],
	["con E", "con el botón de la garra"],
	["(E)", "(botón de la garra)"],
	["(I)", "(botón de la mochila)"],
	[" (C)", ""],
	["haz clic o arrastra", "toca o arrastra"],
]


## `en_nivel`: en los ecosistemas se usa el botón de la garra; en el valle basta con tocar la cosa.
static func cambiar(texto: String, en_nivel := false) -> String:
	for par in CAMBIOS:
		texto = texto.replace(par[0], par[1])
	if texto == "E":
		return "Usa el botón de la garra"
	if not texto.begins_with("E  "):
		return texto
	var accion := texto.substr(3)
	if en_nivel:
		return "Usa el botón de la garra: " + accion
	if accion.begins_with("Hablar con "):
		return "Toca a %s para hablar" % accion.trim_prefix("Hablar con ")
	return "Toca aquí: " + accion
