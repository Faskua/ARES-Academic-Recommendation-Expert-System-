# ARES — Guía de estudio: archivo por archivo

Esta guía explica **qué hace cada archivo del proyecto**, por qué existe y cómo se conecta con los demás. Está pensada para estudiar en orden, con el proyecto abierto al lado.

- **Total de pruebas:** 177, todas en verde con `swipl run_tests.pl`.
- **Lenguaje:** SWI-Prolog 10.1.20.
- **Convención:** `modulo:predicado/arity` indica que el predicado pertenece a otro módulo.

---

## Índice

1. [Mapa rápido](#1-mapa-rápido)
2. [Archivos de entrada y carga](#2-archivos-de-entrada-y-carga)
3. [Base de conocimiento (`kb/`)](#3-base-de-conocimiento-kb)
4. [Motor (`core/`)](#4-motor-core)
5. [Interfaz (`ui/`)](#5-interfaz-ui)
6. [Pruebas (`tests/`)](#6-pruebas-tests)
7. [Documentación (`docs/`) y raíz](#7-documentación-docs-y-raíz)
8. [Ruta de estudio recomendada](#8-ruta-de-estudio-recomendada)

---

## 1. Mapa rápido

```text
ARES/
├── main.pl                 Punto de entrada de la CLI
├── web.pl                  Punto de entrada de la interfaz web
├── load.pl                 Carga todos los módulos
├── run_tests.pl            Ejecuta la suite PLUnit
├── README.md               Documentación pública
├── .gitignore              Qué NO se versiona
│
├── kb/                     Hechos del dominio
│   ├── plan.pl             Plan de estudios y correlatividades
│   ├── optativas.pl        Catálogo simulado de 15 optativas
│   └── perfiles.pl         Ana, Adrian y Carla
│
├── core/                   Reglas e inferencia
│   ├── grafo.pl            Correlatividades en ambas direcciones
│   ├── avance.pl           Créditos y porcentaje avanzado
│   ├── elegibilidad.pl     Qué se puede cursar
│   ├── puntuacion.pl       Reglas de puntaje
│   ├── recomendador.pl     Ranking y selección
│   ├── explicaciones.pl    Razones legibles
│   ├── optativas.pl        Selección del par (selector_optativas)
│   ├── trabajo_especial.pl Área del Trabajo Especial
│   ├── planificador.pl     Plan hasta el egreso
│   ├── what_if.pl          Simulación de escenarios
│   └── riesgo.pl           Alertas y fecha de egreso
│
├── ui/                     Interfaz
│   ├── menu.pl             Menú interactivo de la CLI
│   ├── web.pl              Servidor HTTP y vistas HTML
│   ├── formato.pl          Tablas y textos
│   └── persistencia.pl     Guardar/cargar perfiles
│
├── tests/                  15 archivos PLUnit
└── docs/                   Informe, guion, diapositivas y esta guía
```

**Idea clave:** `kb/` dice *qué es cierto*, `core/` decide *qué conviene hacer*, `ui/` muestra y pregunta.

---

## 2. Archivos de entrada y carga

### `main.pl`

**Para qué sirve:** punto de entrada de la interfaz de línea de comandos.

```prolog
:- ensure_loaded('load.pl').
:- use_module('ui/menu.pl').
:- initialization(main, main).

main :-
    menu:menu,
    halt.
```

- `ensure_loaded/1` carga `load.pl` aunque ya estuviera cargado.
- `initialization(main, main)` ejecuta `main/0` al arrancar con `swipl main.pl`.
- `halt` cierra SWI-Prolog al salir del menú.

**No contiene lógica de negocio.** Si querés cambiar el menú, editás `ui/menu.pl`, no este archivo.

### `load.pl`

**Para qué sirve:** dejar el proyecto listo para usar o testear.

Carga en este orden:

```prolog
kb/plan.pl, kb/optativas.pl, kb/perfiles.pl
core/grafo.pl, core/avance.pl, core/elegibilidad.pl,
core/puntuacion.pl, core/recomendador.pl, core/explicaciones.pl,
core/optativas.pl, core/trabajo_especial.pl,
core/planificador.pl, core/what_if.pl, core/riesgo.pl
```

- `use_module` importa los predicados exportados al módulo `user`.
- **No carga `ui/`**: la interfaz se carga desde `main.pl` o desde `ui/menu.pl`.
- Se usa tanto en `swipl load.pl` como en `run_tests.pl`.

**Detalle para estudiar:** como `plan:creditos/2` y `formato:creditos/2` se llaman igual, `tests/test_formato.pl` carga `formato` con `use_module(..., [])` para no importar el segundo y evitar un conflicto.

### `run_tests.pl`

**Para qué sirve:** correr toda la suite.

```prolog
:- initialization(main, main).

main :-
    consult('load.pl'),
    expand_file_name('tests/test_*.pl', Archivos),
    maplist(consult, Archivos),
    run_tests,
    halt.
```

- Descubre automáticamente los archivos `tests/test_*.pl`: no hay que registrar pruebas a mano.
- `run_tests` es de PLUnit.
- Resultado esperado: `All 177 tests passed`.

### `web.pl`

**Para qué sirve:** punto de entrada de la interfaz web, espejo de `main.pl`.

```prolog
:- ensure_loaded('load.pl').
:- use_module('ui/web.pl').
:- initialization(main, main).

main :-
    current_prolog_flag(argv, Argumentos),
    (   Argumentos = [Texto], atom_number(Texto, Puerto)
    ->  true
    ;   Puerto = 8080
    ),
    web:servidor(Puerto),
    halt.
```

- Lee el puerto de `argv`; por defecto usa 8080.
- `web:servidor/1` levanta el servidor y se queda esperando un mensaje: el proceso no termina hasta Ctrl+C.
- Igual que `main.pl`, **no contiene lógica de negocio**.

Uso: `swipl web.pl` o `swipl web.pl 8090`.

### `.gitignore`

**Para qué sirve:** evitar que se versionen archivos locales.

```text
PlanEstudio.md
Roadmap.md
datos/
```

- `PlanEstudio.md`: fuente del plan oficial, trabajo local.
- `Roadmap.md`: planificación y registro de decisiones, trabajo local.
- `datos/`: perfiles guardados desde la CLI.

---

## 3. Base de conocimiento (`kb/`)

### `kb/plan.pl` — módulo `plan`

**Para qué sirve:** representar el plan de estudios.

Hechos principales:

```prolog
asignatura(Codigo, Nombre, Anio, Cuatrimestre, Creditos,
           HorasSemana, HorasTotales, Area, Dificultad).
prerrequisito(Curso, Requisito).
cupo_optativa(Anio, Cuatrimestre, Cupo).
requisito_trabajo_especial(20).
```

Números clave:

| Dato | Valor |
|---|---:|
| Asignaturas (`asignatura/9`) | 27 |
| Obligatorias (`obligatoria/1`) | 25 |
| Correlatividades (`prerrequisito/2`) | 24 |
| Cupos de optativas | 2 |
| Créditos totales | 282 |

Predicados derivados:

- `area/2`, `dificultad/2`, `creditos/2`, `horas_semana/2`, `horas_totales/2`.
- `anio_nominal/2`, `cuatrimestre_nominal/2`.
- `obligatoria/1`: año ≥ 1 y distinto de `trabajo_especial`.
- `es_trabajo_especial/1`.

**Truco de estudio:** la nivelación tiene año 0 y el Trabajo Especial 0 créditos, pero ambos cuentan como espacios del plan.

**Importante:** las correlatividades fueron reconstruidas del orden del plan; **no son oficiales**.

### `kb/optativas.pl` — módulo `optativas`

**Para qué sirve:** el catálogo simulado de optativas.

```prolog
optativa(Codigo, Nombre, Area, Dificultad, Oferta, Prerrequisitos).
```

- 15 optativas: 3 por área (IA, Sistemas, Software, Teoría, Científica).
- `Oferta` es `i` o `ii`: cuatrimestre en que se dicta.
- `creditos_optativa(10)` es el mismo para todas.

Predicados derivados:

- `es_optativa/1`, `area_optativa/2`, `dificultad_optativa/2`, `oferta/2`.
- `prerrequisito_optativa/2`: requisitos de una optativa.
- `cadena/2`: `cadena(Previa, Posterior)` si una optativa habilita a otra.

**Para estudiar:** mirá `IA-01 → IA-02`. La cadena se premia en `selector_optativas` y en el planificador.

### `kb/perfiles.pl` — módulo `perfiles`

**Para qué sirve:** el estado de los tres estudiantes de demostración.

Predicados dinámicos:

```prolog
estudiante/1, anio_actual/2, cuatrimestre_actual/2,
promedio/2, max_creditos/2, objetivo/2, interes/2,
aprobo/2, cursa/2, recursa/2
```

| Perfil | Situación | Tope | Promedio |
|---|---|---:|---:|
| `ana` | Al día, 5-1, orientada a IA | 30 | 8.5 |
| `adrian` | Recursa AED II, trabaja | 20 | 6.5 |
| `carla` | Atrasada, recursa AED II y Probabilidad | 25 | 7.0 |

**Diferencia clave:**

- `cursa(P, C)` = inscripto actualmente.
- `recursa(P, C)` = materia pendiente que vuelve a cursar (suma +30 en el puntaje).

Son `dynamic` porque la persistencia y el *what-if* los modifican en tiempo de ejecución.

### Archivos locales ignorados

| Archivo | Qué es |
|---|---|
| `PlanEstudio.md` | Fuente original del plan. No se sube. |
| `Roadmap.md` | Cronograma, criterios de aceptación y registro de decisiones. No se sube. |
| `datos/perfil_*.pl` | Perfiles guardados por `ui/persistencia.pl`. No se sube. |

---

## 4. Motor (`core/`)

### `core/grafo.pl` — módulo `grafo`

**Para qué sirve:** unificar correlatividades del plan y de optativas en un solo grafo.

```prolog
requiere(Curso, Requisito).              % Curso necesita a Requisito
desbloquea(Curso, Desbloqueado).         % Aprobar Curso habilita Desbloqueado
prerrequisito_transitivo(Curso, Req).    % Cierre hacia atrás
desbloquea(Perfil, Curso, N).            % Cuántas pendientes habilita
```

- `requiere/2` une `plan:prerrequisito/2` y `optativas:prerrequisito_optativa/2`.
- `setof/3` evita duplicados en los cierres transitivos.
- `ciclo/1` detecta ciclos con una lista de visitados.

`validar_plan/1` devuelve una lista de errores:

- `referencia_inexistente/2`
- `autoprerrequisito/1`
- `ciclo/1`
- `optativa_sin_nucleo/1`
- `conteo_obligatorias/1` (debe ser 25)
- `conteo_optativas/1` (debe ser 15)
- `conteo_cupos_optativas/1` (debe ser 2)

`validar_plan/0` imprime el resultado y falla si hay errores.

**Resultado actual:** válido, 0 errores sobre 42 cursos.

### `core/avance.pl` — módulo `avance`

**Para qué sirve:** medir cuánto avanzó un perfil.

```prolog
creditos_aprobados(Perfil, Total).
creditos_totales(282).
obligatorias_aprobadas(Perfil, N).
optativas_aprobadas(Perfil, N).
items_aprobados(Perfil, N).
items_totales(28).
avance(Perfil, Porcentaje).
```

- 28 ítems = 25 obligatorias + 2 optativas + 1 Trabajo Especial.
- El porcentaje es **por créditos**, no por materias: `(aprobados / 282) * 100`.

Resultados: Ana 85.82 %, Adrian 39.72 %, Carla 36.17 %.

### `core/elegibilidad.pl` — módulo `elegibilidad`

**Para qué sirve:** responder “¿qué puedo cursar este cuatrimestre?”.

Obligatoria elegible si:

1. `plan:obligatoria/1`;
2. año nominal ≤ año actual;
3. cuatrimestre nominal = cuatrimestre actual;
4. no aprobada ni en curso;
5. prerrequisitos aprobados.

Optativa elegible si: oferta `i`/`ii` según el cuatrimestre, año ≥ 4, prerrequisitos aprobados y no aprobada ni en curso.

Trabajo Especial: año ≥ 5 y 20 obligatorias aprobadas.

Predicados: `elegible/2`, `elegible_optativa/2`, `elegible_optativa/3`, `prerequisitos_ok/2`, `puede_trabajo_especial/1`.

**Este módulo no decide prioridades:** solo filtra.

### `core/puntuacion.pl` — módulo `puntuacion`

**Para qué sirve:** dar un número y una razón a cada materia.

```prolog
regla(Perfil, Curso, Acumulados, Puntos, Razon).
puntaje(Perfil, Curso, Puntos).
puntaje(Perfil, Curso, Acumulados, Puntos).
detalle(Perfil, Curso, Detalle).
```

El puntaje es la **suma** de todas las reglas aplicables:

| Puntos | Regla |
|---:|---|
| +40 / +25 | Desbloquea 3+ / 1–2 pendientes |
| +20 | Año y cuatrimestre nominal |
| +15 | Requisito directo de materia futura |
| +10 | Afinidad con intereses |
| +10 | Liviana con carga exigente |
| −15 | Dificultad ≥ 4 con promedio < 7 |
| −20 | Excede la carga máxima |
| +30 | Recursada |

- `creditos_de/2` sirve tanto para obligatorias como para optativas.
- `carga_actual/2` suma lo que el perfil cursa.
- `umbral_carga/2`: 75 % del máximo; a partir de ahí conviene balancear.

**Clave:** `detalle/3` devuelve pares `Puntos-Razon`. Esos mismos términos los consume `explicaciones.pl`.

### `core/recomendador.pl` — módulo `recomendador`

**Para qué sirve:** convertir el ranking en una selección que entre en la carga.

```prolog
candidatos_puntuados(Perfil, Puntuados).
recomendar(Perfil, Seleccion, Creditos).
recomendar(Perfil, Candidatos, Seleccion, Creditos).
seleccionar_hasta(Perfil, Candidatos, Seleccion).
```

Algoritmo:

1. `findall` de elegibles.
2. Ordenar con `sort(0, @>=, Pares, Ordenados)`.
3. Elegir el mejor que entre en `Max - Usados`.
4. Volver a puntuar con los créditos ya comprometidos.
5. Repetir hasta que no entre ninguno.

Es **greedy**: no busca la combinación óptima global, sino la mejor decisión local en cada paso.

### `core/explicaciones.pl` — módulo `explicaciones`

**Para qué sirve:** traducir el detalle del puntaje a texto.

```prolog
por_que(Perfil, Curso, Razones).
razon(Perfil, Curso, Razon).
texto(Razon, Texto).
explicar(Perfil, Curso, Texto).
```

- `razon/3` toma las razones de `puntuacion:detalle/3`.
- `texto/2` tiene un clause por cada término: `desbloquea/2`, `afinidad/1`, `recursada/1`, etc.
- `explicar/3` junta puntaje y frases en un solo texto.
- `recortar/4` limita la lista de desbloqueadas a 5 para no saturar la salida.

**Por qué importa:** la explicación nunca se desincroniza del puntaje porque usa la misma fuente.

### `core/optativas.pl` — módulo `selector_optativas`

**Para qué sirve:** elegir el mejor par de optativas. Ojo: el archivo se llama `optativas.pl`, pero el módulo es `selector_optativas` para no chocar con `kb/optativas.pl`.

```prolog
optativas_elegibles(Perfil, Optativas).
puntaje_optativa(Perfil, Optativa, Puntos).
puntaje_par(Perfil, O1, O2, Puntos).
recomendar_par(Perfil, Par).
```

Reglas del par:

| Puntos | Condición |
|---:|---|
| +15 | Optativa afín a un interés |
| −10 | Dificultad ≥ 4 con promedio < 7 |
| +10 | Misma área y objetivo `especializarse` |
| +10 | Áreas distintas y objetivo `equilibrar` |
| +10 | Una es prerrequisito de la otra |
| −15 | Dificultad total ≥ 9 con promedio < 7 |

`par_candidato/2` usa `O1 @< O2` para no duplicar `[A,B]` y `[B,A]`.

Resultado para Ana: `['IA-01', 'IA-03']` con 40 puntos.

### `core/trabajo_especial.pl` — módulo `trabajo_especial`

**Para qué sirve:** sugerir el área del Trabajo Especial.

```prolog
optativas_elegidas(Perfil, Optativas).
area_trabajo_especial(Perfil, Area).
```

- Si el perfil ya aprobó 2 optativas, usa esas; si no, usa el par recomendado.
- Cada área suma 10 por aparición; suma 1 extra si está entre los intereses.

Solo aplica si `elegibilidad:puede_trabajo_especial/1` es cierto. Para Ana da `ia`.

### `core/planificador.pl` — módulo `planificador`

**Para qué sirve:** proyectar el avance hasta el egreso.

```prolog
plan_hasta_egreso(Perfil, Plan).
plan_cuatrimestre(Perfil, Anio-Cuatrimestre, Cursos).
```

Estado simulado:

```prolog
estado(Anio, Cuatrimestre, Aprobadas, Cursando, Optativas, Te)
```

Formato del plan:

```prolog
periodo(5, 1, [is2, 'IA-01'], 20)
anual(5, [trabajo_especial], 0)
```

Bucle `planificar/5`:

1. prepara el Trabajo Especial si corresponde;
2. si ya egresó, devuelve `[]`;
3. selecciona obligatorias por puntaje hasta el tope;
4. agrega una optativa si queda carga;
5. avanza al siguiente cuatrimestre.

Dos puntos clave:

- `optativa_candidata/4` deja un **punto de retroceso** (`member` sobre las ordenadas): si el plan no cierra, prueba otra.
- `max_periodos(24)` poda la búsqueda.

Tiene reglas de puntaje propias (`puntaje_estado/5`, `regla_estado/5`) porque trabaja sobre el estado simulado, no sobre los hechos del perfil.

Resultados: Ana 5-2, Adrian 7-1, Carla 7-1.

### `core/what_if.pl` — módulo `what_if`

**Para qué sirve:** simular cambios sin tocar el perfil original.

```prolog
simular(Perfil, Escenario, Plan).
comparar_planes(Perfil, Escenario, Comparacion).
```

Mecanismo:

1. `gensym(what_if, Nombre)` crea un átomo temporal.
2. `crear_clon/2` copia todos los hechos del perfil.
3. `aplicar_cambios/2` aplica el escenario.
4. Se llama a `planificador:plan_hasta_egreso/2`.
5. `setup_call_cleanup/3` borra el clon aunque falle.

Escenarios: `max_creditos/1`, `promedio/1`, `anio_actual/1`, `cuatrimestre_actual/1`, `aprobar/1`, `desaprobar/1`, `cursar/1`, `recursar/1`, `postergar/1`, `interes/1`, `agregar_interes/1`, `sin_interes/1`, o una lista de ellos.

`comparar_planes/3` devuelve:

```prolog
comparacion(Base, Alternativo,
            duracion(Db, Da),
            diferencia(D),
            materias_afectadas(Lista))
```

**Concepto a estudiar:** `setup_call_cleanup/3` es la forma correcta de garantizar limpieza incluso con fallo o excepción.

### `core/riesgo.pl` — módulo `riesgo`

**Para qué sirve:** detectar riesgos y estimar el egreso.

```prolog
cuello_botella(Curso).
fecha_egreso(Perfil, Anio-Cuatrimestre).
alertas(Perfil, Alertas).
```

- `cuello_botella/1` cuenta dependientes **directos** (`grafo:requiere/2`) y exige ≥ 3.
- `fecha_egreso/2` toma el último `periodo/4` del plan.
- `alertas/2` genera, ordena y deduplica:

| Alerta | Condición |
|---|---|
| `cuello_botella(C)` | C habilita 3 o más cursos |
| `materia_critica_sin_aprobar(C)` | Cuello que no entra en el primer período |
| `sobrecarga(P, Cr)` | Créditos del período > máximo |
| `riesgo_atraso(P)` | Egreso > año nominal + 1 |
| `conflicto_oferta(C)` | Elegible postergada por el plan |

`curso_valido/1` usa `once/1` cuando el curso está instanciado, para evitar choicepoints.

---

## 5. Interfaz (`ui/`)

### `ui/formato.pl` — módulo `formato`

**Para qué sirve:** funciones puras de salida.

```prolog
tabla(Encabezados, Filas, Texto).
porcentaje(Valor, Texto).
creditos(Cantidad, Texto).
lista(Elementos, Texto).
```

- `tabla/3` calcula el ancho de cada columna con `anchos/3`, rellena con `format(atom(...), '~w~t~*|', ...)` y arma un separador con guiones.
- No hace entrada/salida: devuelve átomos.

**Para estudiar:** es un buen ejemplo de separar formato de lógica; por eso se prueba sin CLI.

### `ui/persistencia.pl` — módulo `persistencia`

**Para qué sirve:** guardar y cargar perfiles en archivos Prolog.

```prolog
guardar(Perfil), guardar(Perfil, Archivo).
cargar(Perfil), cargar(Perfil, Archivo).
guardado(Perfil), eliminar(Perfil), listar(Perfiles).
hechos(Perfil, Hechos), archivo_perfil(Perfil, Archivo).
```

Ruta por defecto: `datos/perfil_<nombre>.pl`, calculada con `source_file/2` para que no dependa del directorio actual.

Archivo generado:

```prolog
perfil(ana, 5, 1, 8.5, 30, especializarse).
interes(ana, ia).
aprobo(ana, nivelacion).
...
```

- `setup_call_cleanup/3` cierra el stream siempre.
- `borrar_archivo/2` reintenta 5 veces: en Windows el antivirus puede retener el archivo un instante.
- `cargar/2` hace `retractar_perfil/1` y luego afirma los hechos leídos.

### `ui/menu.pl` — módulo `menu`

**Para qué sirve:** la CLI interactiva.

10 opciones:

```text
perfil, avance, recomendacion, optativas, explicacion,
alertas, whatif, guardar, cargar, salir
```

Estructura:

- `menu/0` muestra encabezado y perfiles disponibles.
- `repetir/0` imprime opciones, hace `read(Opcion)` y despacha con `ejecutar/1`.
- `con_perfil/1` pide el perfil y verifica `perfiles:estudiante/1`.
- Cada `mostrar_*/1` llama a un módulo de `core/` y formatea la salida.

Vistas nuevas:

- `mostrar_alertas/1`: fecha de egreso y cada alerta traducida por `alerta_texto/2`.
- `mostrar_what_if/1`: pide el escenario con `read/1` y muestra la comparación.
- `mostrar_afectadas/3`: tabla `Materia | Nombre | Base | Alternativo`.

**Detalle de uso:** al escribir términos en la CLI hay que terminar con punto: `carla.`, `max_creditos(20).`

### `ui/web.pl` — módulo `web`

**Para qué sirve:** servir la interfaz web y generar HTML. Igual que `menu.pl`, delega todo el cálculo en `core/`.

```prolog
servidor/0, servidor/1       % levanta http_server(http_dispatch, [port(Puerto)])
vista/5                       % (Accion, Perfil, Curso, TextoEscenario, Html)
parse_escenario/2             % texto -> término validado
acciones/1                    % las 8 consultas disponibles
css/1                         % CSS embebido como átomo
```

Estructura:

- `:- http_handler(root(.), pagina, [])`: una sola ruta para todo.
- `pagina/1` lee `perfil`, `accion`, `curso` y `escenario` con `http_parameters/2`.
- `formulario/5` arma el `<form>` con dos `<select>` y dos campos de texto.
- `vista/5` valida perfil y acción, llama a `vista_accion/5` y traduce el resultado con `html_contenido/2`.
- `tabla_html/3` y `fila_tabla/2` construyen `table > thead/tr/th` y `tbody/tr/td`.
- `css/1` devuelve el estilo como átomo: sin archivos externos ni CDN.

**Seguridad:** `parse_escenario/2` usa `read_term_from_atom/3` con `syntax_errors(error)` y luego `validar_cambio/1` contra una lista blanca de functores (`max_creditos/1`, `aprobar/1`, etc.). Un término como `halt(0)` se rechaza. El valor de los cambios también se valida: créditos positivos, promedio entre 0 y 10, cursos existentes.

**Diferencia con la CLI:**
- incluye la consulta `plan` (plan completo hasta el egreso);
- no incluye `guardar` ni `cargar`, porque `cargar/1` mutaría los hechos globales de `perfiles` para todos los visitantes;
- el escenario viaja en la URL: `/?perfil=carla&accion=whatif&escenario=max_creditos(20)`.

**Parte testeable:** las vistas devuelven términos HTML puros, así que `tests/test_web.pl` las prueba sin abrir puertos. El handler solo las envuelve en `reply_html_page/3`.

---

## 6. Pruebas (`tests/`)

Todos los archivos usan `:- begin_tests(nombre).` / `:- end_tests(nombre).`. El runner los descubre solo.

| Archivo | Unidad | Cant. | Qué verifica |
|---|---|---:|---|
| `test_avance.pl` | `avance` | 14 | Créditos (282 totales), items (28) y porcentajes de los 3 perfiles |
| `test_elegibilidad.pl` | `elegibilidad` | 14 | Obligatorias, optativas, oferta, prerrequisitos y Trabajo Especial |
| `test_explicaciones.pl` | `explicaciones` | 9 | Razones, texto de cada razón y explicación completa |
| `test_formato.pl` | `formato` | 7 | Porcentaje, créditos, lista y tablas alineadas |
| `test_grafo.pl` | `grafo` | 11 | Validación, cierre transitivo, desbloqueo y ausencia de ciclos |
| `test_menu.pl` | `menu` | 2 | Cantidad de opciones y que todas tengan descripción |
| `test_optativas.pl` | `selector_optativas` | 16 | Elegibles, puntaje individual, puntaje del par y mejor par |
| `test_persistencia.pl` | `persistencia` | 6 | Hechos generados, guardar/cargar, borrado y archivo por defecto |
| `test_planificador.pl` | `planificador` | 9 | Plan exacto de Ana, carga, prerrequisitos, optativas y TE |
| `test_puntuacion.pl` | `puntuacion` | 24 | Cada regla por separado, detalle y puntaje con carga |
| `test_recomendador.pl` | `recomendador` | 10 | Selecciones, orden, tope y subcandidatos |
| `test_riesgo.pl` | `riesgo` | 13 | Cuellos, egreso, alertas por perfil y deduplicación |
| `test_trabajo_especial.pl` | `trabajo_especial` | 6 | Área de Ana y fallos para Adrian y Carla |
| `test_what_if.pl` | `what_if` | 10 | Escenarios, comparación, limpieza y no mutación del perfil |
| `test_web.pl` | `web` | 26 | Vistas HTML, parser de escenarios, rechazo de términos y CSS |
| **Total** | | **177** | |

Convenciones:

- `test(nombre, [fail])` espera que el objetivo falle. Ejemplo: `adrian_no_puede_trabajo_especial`.
- `test(nombre, [cleanup(...)])` limpia archivos o estado después de la prueba.
- `==` compara términos exactos; `=:=` compara números.

**Dato histórico:** durante el cierre se corrigió un `\\+` en `test_optativas.pl` y un conflicto de importación en `test_formato.pl`. Por eso la suite pasó de 150 a 151 pruebas. La interfaz web sumó 26 pruebas más: **177 en total**.

---

## 7. Documentación (`docs/`) y raíz

### `README.md`

Documentación pública y versionada. Incluye:

- requisitos e instalación de SWI-Prolog;
- cómo cargar el proyecto, la CLI y la interfaz web;
- consultas de ejemplo;
- tabla de escenarios *what-if* y alertas;
- uso del menú y de la web;
- ejecución de pruebas;
- estructura de carpetas.

Es el primer archivo que conviene leer.

### `docs/informe.md`

Informe técnico de 13 secciones: resumen, objetivos, supuestos, arquitectura, base de conocimiento, motor, interfaz, pruebas, resultados, limitaciones, trabajo futuro, conclusiones, referencias y apéndice de comandos.

### `docs/guion.md`

Guion de exposición de 10 minutos: qué decir y qué ejecutar minuto a minuto, salidas esperadas, plan de respaldo y preguntas frecuentes.

### `docs/diapositivas.md`

12 diapositivas con título, contenido y sugerencias visuales, más apéndices de demo y frases clave.

### `docs/ARCHIVOS.md`

Esta guía: explicación de cada archivo y ruta de estudio.

---

## 8. Ruta de estudio recomendada

### Paso 1 — El dominio

1. Leer `PlanEstudio.md` (local) y `kb/plan.pl`.
2. Leer `kb/optativas.pl` y `kb/perfiles.pl`.

Probar:

```prolog
?- plan:obligatoria(C), plan:anio_nominal(C, 2).
?- optativas:cadena(Previa, Posterior).
?- perfiles:aprobo(adrian, C).
```

### Paso 2 — El grafo

3. Leer `core/grafo.pl`.

```prolog
?- grafo:desbloquea(aed2, C).
?- grafo:validar_plan(Errores).
```

### Paso 3 — Decisión local

4. `core/elegibilidad.pl`.
5. `core/puntuacion.pl`.
6. `core/recomendador.pl` y `core/explicaciones.pl`.

```prolog
?- elegibilidad:elegible(carla, C).
?- puntuacion:detalle(carla, aed2, D).
?- recomendador:recomendar(carla, S, Cr).
?- explicaciones:explicar(carla, aed2, Texto).
```

### Paso 4 — Decisión global

7. `core/optativas.pl` y `core/trabajo_especial.pl`.
8. `core/planificador.pl`.

```prolog
?- selector_optativas:recomendar_par(ana, Par).
?- planificador:plan_hasta_egreso(adrian, Plan).
```

### Paso 5 — Análisis

9. `core/what_if.pl` y `core/riesgo.pl`.

```prolog
?- riesgo:alertas(adrian, A).
?- what_if:comparar_planes(carla, max_creditos(20), C).
```

### Paso 6 — Interfaz y pruebas

10. `ui/formato.pl`, `ui/persistencia.pl`, `ui/menu.pl`, `main.pl`.
11. `ui/web.pl`, `web.pl`, `tests/test_web.pl`.
12. Resto de `tests/test_*.pl` y `run_tests.pl`.

```powershell
swipl main.pl          # CLI
swipl web.pl           # web en http://localhost:8080
swipl run_tests.pl     # 177 pruebas
```

### Ejercicios sugeridos

1. Explicar por qué `aed2` puntúa 90 para Adrian y 105 para Carla.
2. Predecir el plan de Ana antes de ejecutarlo.
3. Cambiar `max_creditos(adrian, 25)` en una consulta y comparar el egreso.
4. Agregar una optativa nueva y verificar que `validar_plan/1` sigue en cero errores.
5. Ejecutar `swipl run_tests.pl` y leer una prueba por unidad.
6. Abrir `/?perfil=carla&accion=plan` y compararlo con el plan de la CLI.
7. Probar en la web un escenario inválido como `halt(0)` y confirmar que se rechaza.

---

## Resumen final

Para estudiar, seguí siempre el mismo patrón:

> **hechos (`kb/`) → filtro (`elegibilidad`) → ranking (`puntuacion`) → elección (`recomendador`) → plan (`planificador`) → análisis (`what_if`, `riesgo`) → salida (`ui/`).**

Si entendés ese flujo, entendés ARES.
