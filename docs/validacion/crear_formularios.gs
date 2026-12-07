/**
 * Validación con niños de primaria: crea en tu Google Drive 3 formularios y una hoja de cálculo donde
 * llegan todas las respuestas (una pestaña por formulario).
 *
 *   1. Revisión técnica del juego (una por dispositivo, antes de empezar).
 *   2. Observación por niño: ficha, encuesta de caritas y preguntas de aprendizaje en un solo envío,
 *      así cada niño queda en un renglón y el concentrado se arma solo.
 *   3. Entrevista a la maestra.
 *
 * Cómo usarlo: entra a https://script.google.com, "Nuevo proyecto", borra lo que trae, pega todo este archivo,
 * guarda y ejecuta la función crearTodo. La primera vez Google pide permiso para crear formularios y hojas.
 * Al terminar, en "Registro de ejecución" salen los enlaces: el de "responder" es el que se abre en el
 * celular o la tablet; el de "editar" sirve para cambiar preguntas.
 */

// Cambia estos nombres antes de ejecutar (aparecen como opciones en los formularios).
const ESCUELAS = ['Primaria 1', 'Primaria 2'];
const DISPOSITIVOS = ['Dispositivo 1', 'Dispositivo 2', 'Dispositivo 3'];
const OBSERVADORES = ['Diego', 'Ignacio', 'Francisco'];
const CARITAS = ['😄 Mucho', '😐 Más o menos', '🙁 No'];

function crearTodo() {
  const hoja = SpreadsheetApp.create('Validación Guardianes — respuestas');
  const formularios = [crearRevision(), crearObservacion(), crearEntrevista()];
  for (const form of formularios) {
    form.setDestination(FormApp.DestinationType.SPREADSHEET, hoja.getId());
    Logger.log('%s\n  responder: %s\n  editar:    %s', form.getTitle(), form.getPublishedUrl(), form.getEditUrl());
  }
  Logger.log('Hoja con todas las respuestas: %s', hoja.getUrl());
}

/** Un formulario sin correo ni inicio de sesión, para llenarlo rápido varias veces seguidas. */
function nuevo(titulo, descripcion) {
  const form = FormApp.create(titulo);
  form.setDescription(descripcion)
    .setCollectEmail(false)
    .setLimitOneResponsePerUser(false)
    .setShowLinkToRespondAgain(true)
    .setProgressBar(true)
    .setConfirmationMessage('¡Listo, quedó guardado! Toca "Enviar otra respuesta" para el siguiente.');
  return form;
}

function opcion(form, titulo, opciones, obligatoria = true) {
  return form.addMultipleChoiceItem().setTitle(titulo).setChoiceValues(opciones).setRequired(obligatoria);
}

function numero(form, titulo, obligatoria = true) {
  const soloNumeros = FormApp.createTextValidation().requireNumber().setHelpText('Escribe solo el número.').build();
  return form.addTextItem().setTitle(titulo).setValidation(soloNumeros).setRequired(obligatoria);
}

function texto(form, titulo, ayuda = '') {
  return form.addParagraphTextItem().setTitle(titulo).setHelpText(ayuda);
}

function crearRevision() {
  const form = nuevo('1. Revisión técnica del juego',
    'Se llena una vez por dispositivo antes de que llegue el primer niño, y otra vez si algo falla durante la visita.');
  opcion(form, 'Escuela', ESCUELAS);
  opcion(form, 'Dispositivo', DISPOSITIVOS);
  form.addTextItem().setTitle('Modelo del dispositivo').setRequired(true);
  opcion(form, 'Revisó', OBSERVADORES);
  form.addGridItem().setTitle('Pruebas')
    .setRows([
      'Batería arriba de 80 % y volumen audible',
      'El juego abre y muestra el logo de la UTOM',
      'El menú responde al tocar NUEVA PARTIDA',
      'Se elige personaje y se escribe el nombre',
      'El joystick mueve al personaje',
      'Los botones GARRA, SALTAR y BITÁCORA responden',
      'La guía de abajo se lee ("Pon tu dedo en el círculo…")',
      'No aparece la letra E en ningún mensaje',
      'Tocar a Don Chucho abre el diálogo y tocar la pantalla lo avanza',
      'Se entra al río y se recoge una basura',
      '10 minutos de juego sin cierres ni pantallas congeladas',
    ])
    .setColumns(['Funciona', 'Falla'])
    .setRequired(true);
  texto(form, 'Errores o bloqueos', 'Qué pasó, en qué pantalla y a qué hora.');
  return form;
}

function crearObservacion() {
  const form = nuevo('2. Observación por niño',
    'Uno por niño. Nunca escribas su nombre: usa N1, N2, N3… El observador llena la primera parte mientras el niño juega; ' +
    'las caritas las toca el niño y las preguntas se hacen platicando.');

  form.addSectionHeaderItem().setTitle('Datos');
  opcion(form, 'Escuela', ESCUELAS);
  form.addTextItem().setTitle('Grado y grupo').setRequired(true);
  form.addTextItem().setTitle('Niño (N1, N2, N3…)').setRequired(true)
    .setValidation(FormApp.createTextValidation().requireTextMatchesPattern('N[0-9]+')
      .setHelpText('Escribe N y un número, por ejemplo N7.').build());
  numero(form, 'Edad');
  opcion(form, 'Dispositivo', DISPOSITIVOS);
  opcion(form, 'Observó', OBSERVADORES);

  form.addPageBreakItem().setTitle('Mientras juega (lo llena el observador)');
  numero(form, 'Minutos jugados');
  form.addGridItem().setTitle('¿Cómo logró cada paso?')
    .setRows([
      'Elegir personaje y escribir su nombre',
      'Caminar con el joystick',
      'Hablar con Don Chucho tocando',
      'Seguir el objetivo de arriba a la derecha',
      'Entrar al río por el arco',
      'Recoger basura con el botón de la garra',
      'Brincar con SALTAR',
      'Leer un dato de la basura ("Botella de plástico…")',
      'Abrir la bitácora',
      'Terminar el río',
    ])
    .setColumns(['Solo', 'Con ayuda', 'No lo logró', 'No llegó'])
    .setRequired(true);
  numero(form, 'Veces que pidió ayuda');
  texto(form, '¿En qué se confundió?');
  texto(form, 'Errores o bloqueos del juego');
  opcion(form, 'Interés mientras jugaba', ['Alto', 'Medio', 'Bajo']);
  texto(form, 'Lo que dijo mientras jugaba', 'Sus palabras tal cual.');

  form.addPageBreakItem().setTitle('Encuesta de caritas (la contesta el niño)')
    .setHelpText('Lee cada pregunta en voz alta y deja que el niño toque su carita.');
  for (const pregunta of ['¿Te gustó el juego?', '¿Fue divertido?', '¿Fue fácil saber qué hacer?',
    '¿Te gustaría volver a jugarlo?', '¿Se lo enseñarías a tu familia o amigos?']) {
    opcion(form, pregunta, CARITAS);
  }
  texto(form, '¿Qué fue lo que más te gustó?');
  texto(form, '¿Qué no te gustó o qué le cambiarías?');

  form.addPageBreakItem().setTitle('Preguntas de aprendizaje')
    .setHelpText('Pregunta platicando, sin leerle las respuestas. Marca "No jugó esa parte" si no llegó hasta ahí. ' +
      'Que le haya gustado no cuenta como aprendizaje.');
  const nivel = ['Bien', 'A medias', 'No sabe', 'No jugó esa parte'];
  for (const [pregunta, esperada] of [
    ['¿Qué le pasaba al río y qué hiciste para ayudarlo?', 'Esperada: estaba lleno de basura; recogí la basura.'],
    ['¿Cuánto tarda en desaparecer una botella de plástico?', 'Esperada: muchísimos años, cientos de años.'],
    ['¿Qué podemos hacer con la basura en vez de tirarla al río?', 'Esperada: reutilizarla, reciclarla o separarla.'],
    ['¿Para qué sirve el filtro de agua?', 'Esperada: para limpiar el agua (grava, arena, algodón y carbón).'],
    ['¿Qué animal vive solo en el lago de Pátzcuaro?', 'Esperada: el achoque.'],
    ['¿Qué tienen que ver los animales del juego con Michoacán?', 'Esperada: viven en los ríos, bosques y lagos de Michoacán.'],
  ]) {
    opcion(form, pregunta, nivel).setHelpText(esperada);
  }
  texto(form, '¿Qué aprendiste hoy?');
  texto(form, '¿Qué puedes hacer tú en tu casa o en tu escuela para cuidar el agua?');
  texto(form, '¿Qué tema de tus clases te recordó el juego?');
  return form;
}

function crearEntrevista() {
  const form = nuevo('3. Entrevista a la maestra',
    'Al final de la visita, en unos 10 minutos, después de que la maestra vio jugar a su grupo. Anota sus palabras tal como las dice.');
  opcion(form, 'Escuela', ESCUELAS);
  form.addTextItem().setTitle('Grado y grupo').setRequired(true);
  numero(form, 'Años de experiencia', false);
  opcion(form, 'Entrevistó', OBSERVADORES);
  texto(form, '¿Considera que el juego es adecuado para tercer grado? ¿Por qué?');
  texto(form, '¿Corresponde a lo que ven en clase? ¿Con qué campo formativo o tema lo relaciona?',
    'Por ejemplo: Saberes y pensamiento científico, o Ética, naturaleza y sociedades.');
  texto(form, '¿Qué aprendizaje cree que refuerza?');
  texto(form, '¿Las instrucciones y los textos son claros para la edad de sus alumnos?');
  texto(form, '¿Qué dificultades vio en sus alumnos al jugar?');
  texto(form, '¿Lo usaría en su salón? ¿En qué momento de la clase y cuánto tiempo?');
  texto(form, '¿Qué mejoras recomienda?');
  form.addScaleItem().setTitle('En general, ¿qué calificación le daría?').setBounds(1, 10).setLabels('1', '10').setRequired(true);
  opcion(form, '¿Autoriza grabar video y tomar fotos de la actividad, sin mostrar caras ni nombres de los niños?',
    ['Sí', 'No', 'Solo fotos']);
  return form;
}
