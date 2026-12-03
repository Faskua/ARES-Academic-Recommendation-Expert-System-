%% ARES - Pruebas de seleccion de optativas

:- use_module(library(lists)).

:- begin_tests(selector_optativas).

%% ---------------------------------------------------------------------------
%% Periodos y candidatas
%% ---------------------------------------------------------------------------

test(periodos_de_la_carrera) :-
    selector_optativas:periodos_carrera(Periodos),
    Periodos == [1-2, 2-1, 2-2, 3-1, 3-2, 4-1, 4-2, 5-1, 5-2].

test(elegibles_de_ana) :-
    selector_optativas:optativas_elegibles(ana, Optativas),
    Optativas == ['IA-01', 'INV-01', 'INV-03', 'INV-04',
                  'SIS-01', 'SIS-04', 'SW-03', 'TEO-01', 'TEO-05'].

test(adrian_optativas_elegibles) :-
    selector_optativas:optativas_elegibles(adrian, Optativas),
    Optativas == ['IA-03', 'INV-04', 'SIS-04'].

test(carla_optativas_elegibles) :-
    selector_optativas:optativas_elegibles(carla, Optativas),
    Optativas == ['INV-04', 'SIS-04'].

%% ---------------------------------------------------------------------------
%% Puntaje individual
%% ---------------------------------------------------------------------------

test(optativa_afin) :-
    selector_optativas:puntaje_optativa(ana, 'IA-01', Puntos),
    Puntos =:= 15.

test(optativa_sin_afinidad) :-
    selector_optativas:puntaje_optativa(ana, 'TEO-01', Puntos),
    Puntos =:= 0.

test(optativa_riesgosa_para_adrian) :-
    selector_optativas:puntaje_optativa(adrian, 'SIS-01', Puntos),
    Puntos =:= 5.

%% ---------------------------------------------------------------------------
%% Puntaje de contexto
%% ---------------------------------------------------------------------------

test(contexto_continua_una_cadena) :-
    selector_optativas:puntaje_contexto(ana, 'IA-02', ['IA-01'], Puntos),
    Puntos =:= 10.

test(contexto_habilita_una_posterior) :-
    selector_optativas:puntaje_contexto(ana, 'IA-01', [], Puntos),
    Puntos =:= 5.

test(contexto_sin_cadena) :-
    selector_optativas:puntaje_contexto(ana, 'TEO-01', [], Puntos),
    Puntos =:= 0.

%% ---------------------------------------------------------------------------
%% Recomendacion de los 9 periodos
%% ---------------------------------------------------------------------------

test(recomendacion_de_ana) :-
    selector_optativas:recomendar_semestres(ana, Recomendaciones),
    codigos(Recomendaciones, Codigos),
    Codigos == ['SW-04', 'TEC-02', 'SIS-05', 'IA-03', 'SIS-03',
                'SW-01', 'SW-02', 'IA-01', 'IA-02'].

test(ana_cierra_con_ia) :-
    selector_optativas:recomendar_semestres(ana, Recomendaciones),
    last(Recomendaciones, optativa_periodo(5, 2, 'IA-02', 25, [recomendada])).

test(recomendacion_de_adrian) :-
    selector_optativas:recomendar_semestres(adrian, Recomendaciones),
    codigos(Recomendaciones, Codigos),
    Codigos == ['SW-04', 'TEC-02', 'SIS-05', 'SIS-04', 'SIS-03',
                'SIS-01', 'SIS-02', 'IA-03', 'SIS-07'].

test(recomendacion_de_carla) :-
    selector_optativas:recomendar_semestres(carla, Recomendaciones),
    codigos(Recomendaciones, Codigos),
    Codigos == ['SW-04', 'TEC-02', 'SIS-05', 'SW-03', 'DAT-04',
                'SW-01', 'SW-02', 'IA-01', 'SW-05'].

test(todos_los_periodos_tienen_optativa) :-
    forall(member(Perfil, [ana, adrian, carla]),
           ( selector_optativas:recomendar_semestres(Perfil, Recomendaciones),
             length(Recomendaciones, 9),
             \+ member(optativa_periodo(_, _, sin_optativa, _, _),
                       Recomendaciones)
           )).

test(recomendaciones_respetan_la_oferta) :-
    forall(member(Perfil, [ana, adrian, carla]),
           ( selector_optativas:recomendar_semestres(Perfil, Recomendaciones),
             forall(member(optativa_periodo(_, Cuatrimestre, Codigo, _, _),
                           Recomendaciones),
                    ( optativas:oferta(Codigo, Oferta),
                      oferta_del_cuatrimestre(Cuatrimestre, Oferta)
                    ))
           )).

%% ---------------------------------------------------------------------------
%% Utilidades
%% ---------------------------------------------------------------------------

codigos(Recomendaciones, Codigos) :-
    findall(Codigo,
            member(optativa_periodo(_, _, Codigo, _, _), Recomendaciones),
            Codigos).

oferta_del_cuatrimestre(1, i).
oferta_del_cuatrimestre(2, ii).

:- end_tests(selector_optativas).
