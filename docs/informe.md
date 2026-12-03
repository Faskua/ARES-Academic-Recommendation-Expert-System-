# ARES — Informe técnico

**Academic Recommendation Expert System**  
Sistema experto en Prolog para recomendar asignaturas y planificar el avance académico de estudiantes de Ciencias de la Computación.

- **Plan base:** FaMAF–UNC, 29 espacios curriculares (`PlanEstudio.md`).
- **Implementación:** SWI-Prolog 10.1.20.
- **Estado:** proyecto completo (fases 0 a 5); 160 pruebas PLUnit en verde.
- **Fecha:** noviembre de 2026.

---

## 1. Resumen

ARES recomienda qué materias cursar, en qué orden y con qué carga, a partir del plan oficial de la carrera y de la situación real de cada estudiante. El sistema no modifica la malla: personaliza la trayectoria dentro de ella.

El resultado es un motor declarativo con cinco capacidades:

1. **Elegibilidad:** qué materias puede cursar un perfil en su cuatrimestre.
2. **Puntuación:** un ranking explicable de las materias elegibles.
3. **Recomendación:** una selección que respeta la carga máxima.
4. **Planificación:** un plan multsemestre hasta el egreso.
5. **Análisis:** recomendación de optativas por período y alertas de riesgo.

Todo se ejecuta desde una CLI en SWI-Prolog y se valida con una suite PLUnit.

---

## 2. Objetivo y alcance

### 2.1 Objetivo

Construir un sistema experto que responda, para un estudiante concreto:

- ¿Qué puedo cursar este cuatrimestre?
- ¿Qué me conviene priorizar y por qué?
- ¿Qué optativas elegir en cada período y qué área darle al Trabajo Especial?
- ¿Cuándo voy a egresar y qué riesgos tengo?

### 2.2 Alcance

**Incluido:**

- Plan de estudios FaMAF–UNC como base fija.
- Tres perfiles de demostración con situaciones distintas.
- Catálogo simulado de 27 optativas.
- Recomendación, explicaciones, planificación de 9 períodos, optativas por semestre y alertas.
- CLI interactiva, interfaz web minimalista y persistencia de perfiles en archivos Prolog.

**Excluido:**

- Inscripción real, fechas de exámenes y calendario administrativo.
- Historial académico real o integración con sistemas de la facultad.
- Notas parciales, correlatividades oficiales detalladas y cupos reales.
- Aplicación móvil y autenticación de usuarios.

---

## 3. Supuestos

Los supuestos están explicitados porque afectan las conclusiones del sistema.

| Supuesto | Detalle |
|---|---|
| Plan fijo | La malla y la carga horaria provienen de `PlanEstudio.md`; ARES no crea materias nuevas. |
| Correlatividades reconstruidas | Las 24 relaciones `prerrequisito/2` se derivaron del orden del plan. **No son las oficiales.** |
| Catálogo de optativas simulado | Las 27 optativas son plausibles y coherentes con las áreas, pero no son la oferta oficial de FaMAF. |
| Créditos homogéneos | Todas las optativas otorgan 10 créditos. |
| Períodos académicos | La fecha de egreso se expresa como `Año-Cuatrimestre`, no como fecha calendario. |
| Aprobación completa | Una materia aprobada libera todos sus correlativos; no se modelan cursadas parciales ni finales pendientes. |
| Perfiles de demostración | Ana, Adrian y Carla son casos de prueba, no estudiantes reales. |

---

## 4. Arquitectura

### 4.1 Capas

```
main.pl ──► ui/menu.pl ──┐
web.pl  ──► ui/web.pl ───┼──► ui/formato.pl
                         │    ui/persistencia.pl ──► datos/perfil_*.pl
                         ▼
                      core/ (motor)
                         │
                         ▼
                      kb/ (base de conocimiento)
```

- **`kb/`**: hechos del dominio. Sin lógica de decisión.
- **`core/`**: reglas, inferencia y planificación. Sin entrada/salida interactiva.
- **`ui/`**: menú, interfaz web, formato y persistencia.
- **`tests/`**: suite PLUnit descubierta por `run_tests.pl`.

La separación permite probar el motor sin pasar por el menú y reutilizar los módulos desde consultas directas.

### 4.2 Módulos

| Módulo | Archivo | Responsabilidad | Predicados principales |
|---|---|---|---|
| `plan` | `kb/plan.pl` | Asignaturas, correlatividades, créditos y áreas | `asignatura/9`, `prerrequisito/2`, `obligatoria/1` |
| `optativas` | `kb/optativas.pl` | Catálogo simulado y cadenas | `optativa/6`, `cadena/2`, `creditos_optativa/1` |
| `perfiles` | `kb/perfiles.pl` | Estado dinámico de cada estudiante | `aprobo/2`, `cursa/2`, `recursa/2`, `max_creditos/2` |
| `grafo` | `core/grafo.pl` | Grafo unificado y validación | `requiere/2`, `desbloquea/2`, `validar_plan/1` |
| `avance` | `core/avance.pl` | Créditos, ítems y porcentaje | `avance/2`, `creditos_totales/1` |
| `elegibilidad` | `core/elegibilidad.pl` | Qué se puede cursar | `elegible/2`, `elegible_optativa/2`, `puede_trabajo_especial/1` |
| `puntuacion` | `core/puntuacion.pl` | Reglas de puntaje y detalle | `puntaje/3`, `detalle/3`, `regla/5` |
| `recomendador` | `core/recomendador.pl` | Ranking y selección greedy | `recomendar/3`, `seleccionar_hasta/3` |
| `explicaciones` | `core/explicaciones.pl` | Razones en texto | `por_que/3`, `explicar/3` |
| `selector_optativas` | `core/optativas.pl` | Una optativa recomendada por período | `recomendar_semestres/2`, `puntaje_contexto/4`, `periodos_carrera/1` |
| `trabajo_especial` | `core/trabajo_especial.pl` | Área sugerida del Trabajo Especial | `area_trabajo_especial/2` |
| `planificador` | `core/planificador.pl` | Plan multsemestre con backtracking | `plan_hasta_egreso/2`, `plan_cuatrimestre/3` |
| `riesgo` | `core/riesgo.pl` | Fecha de egreso y alertas | `alertas/2`, `cuello_botella/1`, `fecha_egreso/2` |
| `menu` | `ui/menu.pl` | CLI interactiva | `menu/0`, `opciones/1`, `ejecutar/1` |
| `web` | `ui/web.pl` | Servidor HTTP y vistas HTML | `servidor/1`, `vista/4`, `vista_accion/4` |
| `formato` | `ui/formato.pl` | Tablas y valores formateados | `tabla/3`, `porcentaje/2`, `lista/2` |
| `persistencia` | `ui/persistencia.pl` | Guardar y cargar perfiles | `guardar/1`, `cargar/1`, `listar/1` |

### 4.3 Dependencias

```
plan ◄── optativas ◄── perfiles
  ▲          ▲            ▲
  └──── grafo ────────────┘
         ▲
   elegibilidad ──► puntuacion ──► recomendador ──► explicaciones
         ▲               ▲
         │               └──────► selector_optativas ──► trabajo_especial
         │
     planificador ──► riesgo
```

`load.pl` carga todos los módulos en el orden correcto. `main.pl` solo carga `load.pl` y arranca `menu:menu`.

---

## 5. Base de conocimiento

### 5.1 Plan de estudios

- **27 asignaturas** en `asignatura/9`: nivelación, 25 obligatorias y Trabajo Especial.
- **24 correlatividades** reconstruidas.
- **352 créditos totales**, incluyendo nivelación, obligatorias, 9 cupos de optativas y Trabajo Especial.
- **9 cupos de optativas**, uno por período desde 1-2 hasta 5-2.
- **Trabajo Especial** anual, habilitado en 5.º año con 20 obligatorias aprobadas.

Cada asignatura registra año, cuatrimestre, créditos, horas semanales, horas totales, área y dificultad (1 a 5). Esa información alimenta la elegibilidad, el puntaje y la planificación.

### 5.2 Optativas

27 optativas simuladas en ocho áreas:

| Área | Optativas |
|---|---|
| IA | `IA-01`, `IA-02`, `IA-03`, `IA-05` |
| Datos | `DAT-04` |
| Sistemas | `SIS-01`, `SIS-02`, `SIS-03`, `SIS-04`, `SIS-05`, `SIS-07` |
| Software | `SW-01`, `SW-02`, `SW-03`, `SW-04`, `SW-05` |
| Teoría | `TEO-01`, `TEO-02`, `TEO-03`, `TEO-04`, `TEO-05` |
| Científica | `INV-01`, `INV-02`, `INV-03`, `INV-04` |
| Programación | `TEC-02` |
| Matemática aplicada | `MAT-04` |

Cada una tiene dificultad, oferta (`i` o `ii`) y prerrequisitos. El catálogo está
equilibrado para que los 9 períodos con cupo (`1-2` a `5-2`) tengan al menos
tres candidatas. Las optativas tempranas (`SW-04`, `DAT-04`, `TEO-04`,
`TEC-02`, `SIS-04`, `INV-04`) habilitan la recomendación desde 1-2, y varias
optativas existentes se relajaron para no concentrar todo en 4.º y 5.º año.
Las cadenas, como `IA-01 → IA-02` y `SIS-01 → SIS-02`, permiten premiar una
secuencia coherente.

### 5.3 Perfiles

| Perfil | Año/Cuat. | Situación | Promedio | Máx. créditos | Intereses | Objetivo |
|---|---|---|---|---|---|---|
| **Ana** | 5-1 | Al día; 23 obligatorias y 7 optativas aprobadas | 8.5 | 30 | IA | Especializarse |
| **Adrian** | 3-1 | Recursa AED II; trabaja 30 hs/sem; 3 optativas aprobadas | 6.5 | 20 | Sistemas | Graduarse |
| **Carla** | 3-1 | Atrasada; recursa AED II y Probabilidad; 3 optativas aprobadas | 7.0 | 25 | Datos, Software | Equilibrar |

Los hechos de `perfiles` son dinámicos: la CLI puede cargar un perfil guardado.
Las optativas aprobadas se distribuyeron una por período para que la
recomendación de los 9 cupos muestre tanto lo ya cursado como lo pendiente.

---

## 6. Motor de inferencia

### 6.1 Grafo de correlatividades

`core/grafo.pl` unifica los prerrequisitos del plan con los de las optativas y ofrece consultas en dos direcciones:

```prolog
?- grafo:requiere(aed2, aed1).
?- grafo:desbloquea(aed1, C).
?- grafo:prerrequisito_transitivo(compiladores, R).
```

`validar_plan/1` detecta cursos inexistentes, ciclos y referencias inválidas. Resultado actual: **válido, 0 errores** sobre 54 cursos (27 asignaturas + 27 optativas).

### 6.2 Elegibilidad

Una obligatoria es elegible si:

1. pertenece al plan y su año nominal no supera el año actual;
2. se dicta en el cuatrimestre actual;
3. no está aprobada ni en curso;
4. todos sus prerrequisitos están aprobados.

Una optativa es elegible si su oferta coincide con el cuatrimestre y sus prerrequisitos están aprobados. El Trabajo Especial requiere 5.º año y 20 obligatorias aprobadas.

### 6.3 Puntuación

Cada regla aporta puntos y una razón. El puntaje es la suma de las reglas aplicables:

| Puntos | Condición |
|---:|---|
| +40 | Desbloquea 3 o más materias pendientes |
| +25 | Desbloquea 1 o 2 materias pendientes |
| +20 | Está en el año y cuatrimestre nominal |
| +15 | Es prerrequisito directo de una materia de un año posterior |
| +10 | Coincide con un interés del perfil |
| +10 | Es liviana (dificultad ≤ 2) y la carga ya es exigente |
| −15 | Dificultad ≥ 4 con promedio < 7 |
| −20 | Supera la carga máxima |
| +30 | Es una materia que el perfil recursa |

Ejemplos reales:

```text
adrian/aed2 = 90
  +40 desbloquea 21 materias
  +20 materia nominal (2.º año, 1.er cuatrimestre)
  +15 requisito directo de ia
  −15 dificultad 4 con promedio 6.5
  +30 recursada

carla/aed2 = 105   (sin la penalización por promedio)
carla/md2  = 75    (+40 desbloquea 6, +20 nominal, +15 requisito de lfc)
```

El detalle se reutiliza tal cual en `explicaciones:por_que/3`, de modo que la explicación nunca se desincroniza del puntaje.

### 6.4 Recomendador

`recomendar/3` ordena las elegibles y elige de forma greedy. En cada paso vuelve a puntuar los candidatos con los créditos ya comprometidos, para que entren en juego:

- el tope de carga;
- el bonus por materias livianas;
- la penalización por exceder el máximo.

La selección resultante:

| Perfil | Recomendación | Créditos |
|---|---|---:|
| Ana | `[is2]` | 10 |
| Adrian | `[aed2]` | 15 |
| Carla | `[aed2, md2]` | 25 |

### 6.5 Optativas y Trabajo Especial

`selector_optativas` recomienda una optativa para cada uno de los 9 períodos con
cupo (`1-2` a `5-2`). Para cada período:

1. si el perfil ya aprobó una optativa compatible con la oferta, se ubica como
   `cursada`;
2. si no, se elige la mejor candidata nueva según:
   - +15 por optativa afín a los intereses;
   - −10 por dificultad alta con promedio bajo;
   - +10 si continúa una cadena (la optativa previa ya está disponible);
   - +5 si habilita una optativa posterior;
3. la optativa elegida queda disponible para los períodos siguientes.

Ana ya cursó 7 optativas (de 1-2 a 4-2) y la recomendación cierra con
`IA-01` en 5-1 y `IA-02` en 5-2. El área sugerida para su Trabajo Especial es
**IA**: se pondera el área de las 9 optativas de referencia (aprobadas y
recomendadas), con un extra si coincide con sus intereses.

### 6.6 Planificador multsemestre

El planificador mantiene un estado simulado:

```prolog
estado(Anio, Cuatrimestre, Aprobadas, Cursando, Optativas, Te)
```

En cada período:

1. prepara el Trabajo Especial si el perfil ya está habilitado;
2. detecta si egresó (sin obligatorias pendientes, 9 optativas y TE);
3. selecciona obligatorias elegibles por puntaje hasta el tope;
4. agrega como máximo una optativa si queda carga;
5. avanza al cuatrimestre siguiente.

La optativa es un **punto de retroceso**: si la elección no permite cerrar el plan, Prolog prueba la siguiente. Un límite de 30 períodos evita la explosión combinatoria. El plan se devuelve como:

```prolog
periodo(5, 1, [is2, 'IA-01'], 20)
anual(5, [trabajo_especial], 0)
```

### 6.7 Alertas y fecha de egreso

| Alerta | Condición |
|---|---|
| `cuello_botella(C)` | `C` habilita directamente 3 o más cursos |
| `materia_critica_sin_aprobar(C)` | Cuello de botella que no entra en el primer período |
| `sobrecarga(Periodo, Creditos)` | Créditos del período > `max_creditos` |
| `riesgo_atraso(Perfil)` | Egreso proyectado > año nominal + 1 |
| `conflicto_oferta(C)` | Materia elegible que el plan posterga |

Las alertas se calculan sobre el plan proyectado, se ordenan y se deduplican. `fecha_egreso/2` devuelve el último período del plan.

---

## 7. Interfaz y persistencia

El menú (`ui/menu.pl`) ofrece:

| Opción | Acción |
|---|---|
| `perfil` | Datos del perfil |
| `avance` | Créditos, obligatorias, optativas y porcentaje |
| `recomendacion` | Materias recomendadas con puntaje y créditos |
| `optativas` | Una optativa recomendada por período, con nombre, área y estado |
| `explicacion` | Razones de una materia |
| `alertas` | Alertas y fecha estimada de egreso |
| `guardar` / `cargar` | Persistencia en `datos/` |
| `salir` | Fin de la sesión |

La persistencia guarda hechos Prolog legibles en `datos/perfil_<nombre>.pl`. `datos/` está ignorado por Git: son archivos de trabajo del usuario. En Windows, el borrado reintenta para tolerar bloqueos transitorios del antivirus o del indexador.

### 7.1 Interfaz web

`web.pl` levanta un servidor HTTP con `library(http/http_server)`:

```powershell
swipl web.pl           # http://localhost:8080
swipl web.pl 8090      # puerto alternativo
```

Es una página única con un formulario a la izquierda y el resultado a la derecha. Las acciones son: `perfil`, `avance`, `recomendacion`, `optativas`, `explicacion`, `alertas` y `plan` (esta última solo en la web). Se pasan por query string:

```
/?perfil=carla&accion=optativas
```

El módulo `ui/web.pl` no contiene lógica de negocio: llama a los mismos predicados de `core/` que la CLI. Las vistas devuelven términos HTML puros (`vista/4`), por lo que se prueban sin levantar el servidor. El CSS está embebido, sin archivos externos ni CDN. `guardar` y `cargar` no se exponen en la web porque `cargar/1` mutaría los hechos globales de `perfiles` para todos los visitantes.

---

## 8. Pruebas

### 8.1 Ejecución

```powershell
swipl run_tests.pl
```

`run_tests.pl` carga `load.pl`, descubre `tests/test_*.pl` y ejecuta PLUnit.

### 8.2 Cobertura

**160 pruebas en verde**, sin warnings:

| Unidad | Pruebas |
|---|---:|
| `avance` | 16 |
| `elegibilidad` | 15 |
| `explicaciones` | 9 |
| `formato` | 7 |
| `grafo` | 11 |
| `menu` | 2 |
| `persistencia` | 6 |
| `planificador` | 9 |
| `puntuacion` | 24 |
| `recomendador` | 10 |
| `riesgo` | 14 |
| `selector_optativas` | 16 |
| `trabajo_especial` | 6 |
| `web` | 15 |
| **Total** | **160** |

Las pruebas cubren:

- valores exactos de créditos, avance y elegibilidad para los tres perfiles;
- puntajes y explicaciones;
- recomendación de una optativa por período y área del Trabajo Especial;
- planes completos, tope de créditos, prerrequisitos, 9 optativas y Trabajo Especial;
- alertas, cuellos de botella y fecha de egreso;
- formato de tablas y persistencia;
- vistas HTML y rechazo de consultas desconocidas.

### 8.3 Hallazgo durante el cierre

Al revisar la suite se detectaron dos defectos de las propias pruebas:

1. un `\\+` en `tests/test_optativas.pl` que impedía registrar una prueba;
2. un conflicto de importación en `tests/test_formato.pl` entre `plan:creditos/2` y `formato:creditos/2`.

Ambos se corrigieron. La suite pasó de 150 a 151 pruebas. Luego se sumaron la
interfaz web y el rediseño de optativas. Al eliminar *what-if* y reemplazar el
par de optativas por la recomendación de 9 períodos, la suite quedó en
**160 pruebas actuales**.

---

## 9. Resultados

### 9.1 Avance

| Perfil | Créditos | Avance | Obligatorias | Optativas | Ítems |
|---|---:|---:|---:|---:|---:|
| Ana | 312 / 352 | 88.64 % | 23 / 25 | 7 / 9 | 30 / 35 |
| Adrian | 142 / 352 | 40.34 % | 10 / 25 | 3 / 9 | 13 / 35 |
| Carla | 132 / 352 | 37.50 % | 9 / 25 | 3 / 9 | 12 / 35 |

### 9.2 Planes proyectados

**Ana — egreso en 5-2**

```prolog
periodo(5, 1, [is2, 'IA-01'], 20)
periodo(5, 2, [compiladores, 'IA-02'], 20)
anual(5, [trabajo_especial], 0)
```

**Adrian — egreso en 9-1**

```prolog
periodo(3, 1, [aed2], 15)
periodo(3, 2, [so, sociedad], 20)
periodo(4, 1, [paradigmas, redes], 20)
periodo(4, 2, [is1, arq], 20)
periodo(5, 1, [md2, ia], 20)
periodo(5, 2, [logica, bd], 20)
periodo(6, 1, [lfc, ingles], 15)
periodo(6, 2, [compiladores, 'SIS-03'], 20)
periodo(7, 1, [is2, 'SIS-04'], 20)
periodo(7, 2, ['SIS-07'], 10)
periodo(8, 1, ['SIS-01'], 10)
periodo(8, 2, ['SIS-02'], 10)
periodo(9, 1, ['IA-03'], 10)
anual(6, [trabajo_especial], 0)
```

**Carla — egreso en 9-1**

```prolog
periodo(3, 1, [aed2, md2], 25)
periodo(3, 2, [prob, so], 20)
periodo(4, 1, [paradigmas, lfc, ingles], 25)
periodo(4, 2, [is1, logica], 20)
periodo(5, 1, [redes, ia], 20)
periodo(5, 2, [arq, bd], 20)
periodo(6, 1, [is2, 'SW-01'], 20)
periodo(6, 2, [sociedad, compiladores], 20)
periodo(7, 1, ['SW-03'], 10)
periodo(7, 2, ['DAT-04'], 10)
periodo(8, 1, ['IA-01'], 10)
periodo(8, 2, ['SW-02'], 10)
periodo(9, 1, ['SIS-01'], 10)
anual(5, [trabajo_especial], 0)
```

Los perfiles atrasados necesitan 6 optativas nuevas, una por período, por lo
que el egreso se corre hasta 9-1. El planificador no puede adelantar más de una
optativa por cuatrimestre: ese es el costo de mantener el cupo nominal.

### 9.3 Alertas

| Perfil | Egreso | Alertas |
|---|---|---|
| Ana | 5-2 | Ninguna |
| Adrian | 9-1 | 15: 7 cuellos, 6 materias críticas, `conflicto_oferta(md2)`, `riesgo_atraso` |
| Carla | 9-1 | 15: 8 cuellos, 6 materias críticas, `riesgo_atraso` |

En Adrian se destaca `cuello_botella(aed2)`: recursarla temprano desbloquea 21 materias. En Carla, `cuello_botella(prob)` y la carga máxima de 25 créditos explican su atraso.

### 9.4 Recomendación de optativas

La recomendación de Ana cubre los 9 períodos y combina lo ya cursado con lo
pendiente:

| Período | Optativa | Estado | Puntaje |
|---|---|---|---:|
| 1-2 | `SW-04` | cursada | 0 |
| 2-1 | `TEC-02` | cursada | 0 |
| 2-2 | `SIS-05` | cursada | 0 |
| 3-1 | `IA-03` | cursada | 15 |
| 3-2 | `SIS-03` | cursada | 0 |
| 4-1 | `SW-01` | cursada | 0 |
| 4-2 | `SW-02` | cursada | 0 |
| 5-1 | `IA-01` | recomendada | 20 |
| 5-2 | `IA-02` | recomendada | 25 |

El planificador elige esas dos últimas para completar el plan y respeta la
cadena `IA-01 → IA-02`.

---

## 10. Limitaciones

1. **Correlatividades no oficiales.** Fueron reconstruidas; un cambio en ellas altera todos los planes.
2. **Catálogo de optativas simulado.** No representa la oferta real ni los cupos.
3. **Selección greedy.** No garantiza el óptimo global, aunque el retroceso del planificador mitiga el problema.
4. **Sin fechas calendario.** El egreso se expresa en cuatrimestres académicos.
5. **Sin cursadas parciales.** No se modelan finales pendientes, desaprobados ni equivalencias.
6. **Tres perfiles.** Los casos cubren situaciones distintas, pero no reemplazan una validación con estudiantes reales.
7. **Estado global dinámico.** Los perfiles viven en el módulo `perfiles`; no hay concurrencia ni transacciones.
8. **Un cupo de optativa por período.** El plan no permite adelantar dos optativas en un mismo cuatrimestre, aunque la carga lo permita; eso alarga el egreso de los perfiles atrasados.

---

## 11. Trabajo futuro

- Reemplazar las correlatividades por las oficiales de FaMAF.
- Cargar la oferta real de optativas por cuatrimestre.
- Modelar finales pendientes y materias desaprobadas.
- Incorporar fechas calendario y ventanas de inscripción.
- Optimizar el planificador con búsqueda best-first o programación dinámica.
- Agregar más perfiles y validar con datos reales.
- Exportar el plan a CSV o PDF.
- Ampliar la interfaz web con edición de perfiles y autenticación.

---

## 12. Conclusiones

ARES demuestra que Prolog es adecuado para un problema académico con reglas, excepciones y decisiones condicionadas por el contexto. La separación entre conocimiento (`kb/`), inferencia (`core/`) e interfaz (`ui/`) mantiene el sistema legible, testeable y explicable.

El valor principal no está en una única recomendación, sino en el conjunto:

- una recomendación justificada,
- un plan completo con 9 optativas,
- una recomendación de optativas por período,
- y alertas que anticipan problemas.

La suite de 160 pruebas, la validación del grafo y las dos interfaces (CLI y web) dan una base sólida para defender el diseño y para extenderlo con datos oficiales.

---

## 13. Referencias

- `PlanEstudio.md` — plan de estudios FaMAF–UNC.
- `Roadmap.md` — documento local de planificación y registro de decisiones (no versionado).
- SWI-Prolog 10.x — <https://www.swi-prolog.org/>.
- Documentación de PLUnit — <https://www.swi-prolog.org/pldoc/package/plunit.html>.
- Documentación de `library(lists)` — <https://www.swi-prolog.org/pldoc/man?section=lists>.

---

## Apéndice A — Comandos

```powershell
# Cargar el proyecto
swipl load.pl

# Ejecutar la CLI
swipl main.pl

# Ejecutar la interfaz web (http://localhost:8080)
swipl web.pl

# Ejecutar la suite
swipl run_tests.pl
```

```prolog
% Elegibilidad y recomendación
?- elegibilidad:elegible(adrian, C).
?- recomendador:recomendar(adrian, Materias, Creditos).

% Explicación
?- explicaciones:explicar(adrian, aed2, Texto).

% Optativas y Trabajo Especial
?- selector_optativas:periodos_carrera(Periodos).
?- selector_optativas:recomendar_semestres(ana, Recomendaciones).
?- trabajo_especial:area_trabajo_especial(ana, Area).

% Planificación
?- planificador:plan_hasta_egreso(ana, Plan).
?- planificador:plan_cuatrimestre(ana, 5-1, Cursos).

% Riesgo
?- riesgo:fecha_egreso(ana, Fecha).
?- riesgo:alertas(adrian, Alertas).
?- riesgo:cuello_botella(aed2).
```
