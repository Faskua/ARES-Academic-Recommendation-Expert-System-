%% ARES - Seleccion de optativas por semestre
%%
%% El catalogo vive en kb/optativas.pl (modulo optativas). Este modulo
%% decide que optativa conviene cursar en cada uno de los 9 periodos
%% optativos del plan (1-2 a 5-2), segun las reglas del Roadmap:
%%
%%   +15 por optativa afin a los intereses del perfil
%%   -10 por optativa de dificultad alta con promedio bajo
%%   +10 si continua una cadena (ya curso la optativa previa)
%%    +5 si habilita una optativa posterior
%%
%% La recomendacion es secuencial: al elegir una optativa, queda disponible
%% para los periodos siguientes (por ejemplo, IA-01 habilita IA-02).
%%
%%   recomendar_semestres(Perfil, Recomendaciones)
%%   candidatas_periodo(Perfil, Cuatrimestre, Aprobadas, Candidatas)
%%   optativas_elegibles(Perfil, Optativas)

:- module(selector_optativas, [
    puntaje_optativa/3,
    puntaje_contexto/4,
    periodos_carrera/1,
    recomendar_semestres/2,
    candidatas_periodo/4,
    optativas_elegibles/2,
    sin_optativa/4
]).

:- use_module(library(lists)).

%% ---------------------------------------------------------------------------
%% Periodos con cupo de optativa
%% ---------------------------------------------------------------------------

periodos_carrera([
    1-2, 2-1, 2-2, 3-1, 3-2, 4-1, 4-2, 5-1, 5-2
]).

%% ---------------------------------------------------------------------------
%% Candidatas en el periodo actual del perfil
%% ---------------------------------------------------------------------------

optativas_elegibles(Perfil, Optativas) :-
    findall(Optativa, elegibilidad:elegible_optativa(Perfil, Optativa), Lista),
    sort(Lista, Optativas).

%% ---------------------------------------------------------------------------
%% Puntaje individual
%% ---------------------------------------------------------------------------

puntaje_optativa(Perfil, Optativa, Puntos) :-
    findall(P, regla_optativa(Perfil, Optativa, P), Lista),
    sum_list(Lista, Puntos).

regla_optativa(Perfil, Optativa, 15) :-
    optativas:area_optativa(Optativa, Area),
    perfiles:interes(Perfil, Area).

regla_optativa(Perfil, Optativa, -10) :-
    optativas:dificultad_optativa(Optativa, Dificultad),
    Dificultad >= 4,
    perfiles:promedio(Perfil, Promedio),
    Promedio < 7.

%% ---------------------------------------------------------------------------
%% Puntaje de contexto
%% ---------------------------------------------------------------------------

%% Bonus por continuar una cadena o por habilitar una optativa posterior.
puntaje_contexto(Perfil, Optativa, Aprobadas, Puntos) :-
    findall(P, regla_contexto(Perfil, Optativa, Aprobadas, P), Lista),
    sum_list(Lista, Puntos).

regla_contexto(_, Optativa, Aprobadas, 10) :-
    optativas:prerrequisito_optativa(Optativa, Previa),
    optativas:es_optativa(Previa),
    memberchk(Previa, Aprobadas).

regla_contexto(_, Optativa, Aprobadas, 5) :-
    optativas:cadena(Optativa, Posterior),
    \+ memberchk(Posterior, Aprobadas).

regla_contexto(_, _, _, 0).

puntaje_total(Perfil, Optativa, Aprobadas, Puntos) :-
    puntaje_optativa(Perfil, Optativa, Base),
    puntaje_contexto(Perfil, Optativa, Aprobadas, Contexto),
    Puntos is Base + Contexto.

%% ---------------------------------------------------------------------------
%% Candidatas para un periodo concreto
%% ---------------------------------------------------------------------------

%% Aprobadas incluye las materias del plan y las optativas ya cursadas.
candidatas_periodo(Perfil, Cuatrimestre, Aprobadas, Candidatas) :-
    findall(Puntaje-Optativa,
            ( optativas:optativa(Optativa, _, _, _, Oferta, Requisitos),
              oferta_del_cuatrimestre(Cuatrimestre, Oferta),
              \+ memberchk(Optativa, Aprobadas),
              forall(member(Requisito, Requisitos),
                     memberchk(Requisito, Aprobadas)),
              puntaje_total(Perfil, Optativa, Aprobadas, Puntaje)
            ),
            Puntuadas),
    predsort(compare_candidata, Puntuadas, Candidatas).

oferta_del_cuatrimestre(1, i).
oferta_del_cuatrimestre(2, ii).

%% Mayor puntaje primero; a igual puntaje, orden alfabetico del codigo.
compare_candidata(Orden, P1-O1, P2-O2) :-
    (   P1 > P2
    ->  Orden = (<)
    ;   P1 < P2
    ->  Orden = (>)
    ;   compare(Orden, O1, O2)
    ).

%% ---------------------------------------------------------------------------
%% Recomendacion de los 9 periodos
%% ---------------------------------------------------------------------------

%% Devuelve siempre 9 entradas optativa_periodo/5. Si un periodo no tiene
%% candidata, el codigo es sin_optativa.
recomendar_semestres(Perfil, Recomendaciones) :-
    perfiles:estudiante(Perfil),
    findall(Optativa,
            ( optativas:es_optativa(Optativa),
              perfiles:aprobo(Perfil, Optativa)
            ),
            AprobadasOptativas),
    periodos_carrera(Periodos),
    recomendar_periodos(Perfil, Periodos, AprobadasOptativas, [],
                        Recomendaciones).

recomendar_periodos(_, [], _, _, []).
recomendar_periodos(Perfil, [Anio-Cuatrimestre|Resto],
                    AprobadasOptativas, Asignadas,
                    [Entrada|Entradas]) :-
    cursos_nominales_hasta(Anio-Cuatrimestre, CursosPlan),
    append(CursosPlan, Asignadas, Disponibles0),
    sort(Disponibles0, Disponibles),
    elegir_optativa(Perfil, Anio-Cuatrimestre, Disponibles,
                    AprobadasOptativas, Asignadas, Eleccion),
    (   Eleccion = optativa(Optativa, Puntaje, Razones)
    ->  Entrada = optativa_periodo(Anio, Cuatrimestre, Optativa,
                                   Puntaje, Razones),
        Asignadas1 = [Optativa|Asignadas]
    ;   sin_optativa(Anio, Cuatrimestre, Puntaje, Razones),
        Entrada = optativa_periodo(Anio, Cuatrimestre, sin_optativa,
                                   Puntaje, Razones),
        Asignadas1 = Asignadas
    ),
    recomendar_periodos(Perfil, Resto, AprobadasOptativas, Asignadas1,
                        Entradas).

%% Entrada de relleno para un periodo que no tiene candidata.
sin_optativa(Anio, Cuatrimestre, 0, [sin_candidata]) :-
    periodos_carrera(Periodos),
    memberchk(Anio-Cuatrimestre, Periodos).

%% Primero se ubican las optativas que el perfil ya aprobo (estado cursada);
%% si no hay ninguna elegible, se recomienda la mejor candidata nueva.
elegir_optativa(Perfil, _-Cuatrimestre, Disponibles,
                AprobadasOptativas, Asignadas, Eleccion) :-
    findall(Puntaje-Optativa,
            ( member(Optativa, AprobadasOptativas),
              \+ memberchk(Optativa, Asignadas),
              optativas:optativa(Optativa, _, _, _, Oferta, Requisitos),
              oferta_del_cuatrimestre(Cuatrimestre, Oferta),
              forall(member(Requisito, Requisitos),
                     memberchk(Requisito, Disponibles)),
              puntaje_total(Perfil, Optativa, Disponibles, Puntaje)
            ),
            AprobadasPuntuadas),
    predsort(compare_candidata, AprobadasPuntuadas, OrdenadasAprobadas),
    (   mejor_candidata(OrdenadasAprobadas, Puntaje, Optativa)
    ->  Eleccion = optativa(Optativa, Puntaje, [cursada])
    ;   candidatas_periodo(Perfil, Cuatrimestre, Disponibles, Candidatas),
        mejor_candidata(Candidatas, Puntaje, Optativa)
    ->  Eleccion = optativa(Optativa, Puntaje, [recomendada])
    ;   Eleccion = sin_optativa
    ).

mejor_candidata(Puntuadas, Puntaje, Optativa) :-
    Puntuadas \= [],
    Puntuadas = [Puntaje-Optativa|_].

%% Materias del plan que ya estarian disponibles en el periodo nominal.
%% Se usa el avance nominal para que la tabla sea util tambien para los
%% perfiles atrasados; el planificador, en cambio, usa el estado real.
cursos_nominales_hasta(Anio-Cuatrimestre, Cursos) :-
    findall(Curso,
            ( plan:asignatura(Curso, _, AnioCurso, CuatCurso, _, _, _, _, _),
              (   AnioCurso < Anio
              ;   AnioCurso =:= Anio,
                  CuatCurso =< Cuatrimestre
              )
            ),
            Cursos).
