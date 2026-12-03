# ARES — Diapositivas

**12 diapositivas** para una exposición de 10 minutos.  
Sugerencia visual: fondo claro, una sola idea por diapositiva, código en fuente monoespaciada.

---

## 1. Título

**ARES**  
Academic Recommendation Expert System

Sistema experto en Prolog para recomendar asignaturas y planificar el avance académico.

- FaMAF–UNC · Ciencias de la Computación
- Noviembre de 2026

> Nota: incluir nombres de los integrantes y materia.

---

## 2. El problema

Un estudiante sabe qué aprobó, pero no siempre sabe:

- qué le conviene cursar;
- en qué orden;
- con qué carga;
- qué optativas elegir;
- cuándo va a egresar;
- cómo se reparten las optativas entre períodos.

**Idea:** el plan es fijo; la trayectoria no.

---

## 3. Propuesta

ARES responde cinco preguntas:

1. ¿Qué puedo cursar?
2. ¿Qué me conviene priorizar?
3. ¿Qué optativas y qué Trabajo Especial?
4. ¿Cuándo egreso y qué riesgos tengo?
5. ¿Qué optativa conviene en cada uno de los 9 períodos?

**Salida:** recomendación + explicación + plan + optativas por período + alertas.

---

## 4. Arquitectura

```
main.pl
  └── ui/        menú, formato, persistencia
        │
        ▼
      core/      reglas, recomendación, planificación
        │
        ▼
      kb/        plan, optativas, perfiles
```

- `kb/`: hechos del dominio.
- `core/`: inferencia sin entrada/salida.
- `ui/`: interacción y archivos.

**Ventaja:** el motor se prueba sin pasar por el menú.

---

## 5. Base de conocimiento

| Elemento | Cantidad |
|---|---:|
| Asignaturas | 27 |
| Obligatorias | 25 |
| Correlatividades | 24 |
| Optativas simuladas | 27 |
| Cupos de optativas | 9 |
| Créditos totales | 352 |
| Cursos en el grafo | 54 |

Cada materia registra año, cuatrimestre, créditos, horas, área y dificultad.

> Aclarar: correlatividades reconstruidas, no oficiales.

---

## 6. Elegibilidad y puntuación

**Elegible:** año ≤ actual, oferta del cuatrimestre, prerrequisitos aprobados, no aprobada ni en curso.

**Puntaje:**

| Puntos | Regla |
|---:|---|
| +40 | Desbloquea ≥ 3 materias |
| +25 | Desbloquea 1–2 materias |
| +20 | Año/cuatrimestre nominal |
| +15 | Requisito de un año posterior |
| +10 | Afinidad con intereses |
| +10 | Materia liviana con carga exigente |
| −15 | Dificultad alta y promedio bajo |
| −20 | Excede la carga máxima |
| +30 | Recursada |

**Ejemplo:** Adrian + AED II = **90 puntos**.

---

## 7. Recomendación explicable

```
adrian/aed2 = 90
  +40 desbloquea 21 materias
  +20 materia nominal
  +15 requisito de ia
  −15 dificultad 4 con promedio 6.5
  +30 recursada
```

Selección greedy que se repuntúa con los créditos ya comprometidos.

| Perfil | Recomendación |
|---|---|
| Ana | `is2` (10 cr) |
| Adrian | `aed2` (15 cr) |
| Carla | `aed2 + md2` (25 cr) |

**La explicación usa el mismo detalle que el puntaje.**

---

## 8. Optativas y Trabajo Especial

Una optativa por período, de `1-2` a `5-2` (9 cupos):

- +15 por afinidad con los intereses;
- −10 por dificultad alta con promedio bajo;
- +10 por continuar una cadena;
- +5 por habilitar una optativa posterior;
- la elegida queda disponible para los períodos siguientes.

Ana → 7 cursadas + `IA-01` → `IA-02`
Área del Trabajo Especial → **IA**

**El sistema no elige solo materias: elige una dirección.**

---

## 9. Planificador multsemestre

Estado simulado:

```
estado(Anio, Cuatrimestre, Aprobadas, Cursando, Optativas, Te)
```

Cada período:

1. prepara el Trabajo Especial;
2. selecciona obligatorias por puntaje;
3. agrega como máximo una optativa;
4. avanza de cuatrimestre.

La optativa es un punto de retroceso. Límite: 30 períodos.

| Perfil | Egreso |
|---|---|
| Ana | 5-2 |
| Adrian | 9-1 |
| Carla | 9-1 |

---

## 10. Optativas por período y alertas

```
Periodo  Optativa  Estado
1-2      SW-04     cursada
...
5-1      IA-01     recomendada
5-2      IA-02     recomendada
```

La recomendación cubre los 9 cupos y respeta oferta, prerrequisitos y cadenas.

**Alertas:** cuello de botella, materia crítica, sobrecarga, riesgo de atraso, conflicto de oferta.

Ana: sin alertas.
Adrian: 15 alertas.
Carla: 15 alertas.

---

## 11. Pruebas y resultados

**160 pruebas PLUnit en verde.**

| Área | Pruebas |
|---|---:|
| Puntuación | 24 |
| Optativas | 16 |
| Avance / elegibilidad | 31 |
| Grafo | 11 |
| Planificador | 9 |
| Riesgo | 14 |
| Resto | 55 |
| **Total** | **160** |

Validación del grafo: **0 errores** sobre 54 cursos.

**Hallazgo:** dos defectos en las pruebas se detectaron y corrigieron durante el cierre.

---

## 12. Conclusiones

- Prolog expresa naturalmente reglas, relaciones y alternativas.
- La separación `kb/` · `core/` · `ui/` hace el sistema testeable y explicable.
- La misma lógica se expone en dos interfaces: CLI (`swipl main.pl`) y web (`swipl web.pl`).
- El valor está en el conjunto: recomendación, plan, optativas por período y alertas.
- Con datos oficiales, el mismo motor puede usarse en producción.

**El plan es fijo. La trayectoria se decide.**

¿Preguntas?

---

## Apéndice A — Demo (si se proyecta en vivo)

```text
Opcion: perfil.          → ana
Opcion: avance.          → 88.64 %
Opcion: recomendacion.   → is2
Opcion: explicacion.     → is2
Opcion: optativas.       → SW-04 … IA-01, IA-02
Opcion: alertas.         → adrian
```

Respaldo:

```prolog
?- selector_optativas:recomendar_semestres(ana, R).
?- planificador:plan_hasta_egreso(ana, P).
?- riesgo:alertas(adrian, A).
```

---

## Apéndice B — Frases clave

- “El plan es fijo; la trayectoria no.”
- “La recomendación es local; el plan es global.”
- “La explicación sale del mismo puntaje.”
- “Nueve optativas, una por período: el plan también elige la dirección.”
- “No alcanza con recomendar: hay que anticipar el riesgo.”
