%% ARES - Pruebas de avance academico

:- begin_tests(avance).

test(creditos_totales_del_plan) :-
    avance:creditos_totales(Total),
    Total =:= 352.

test(items_totales_del_plan) :-
    avance:items_totales(35).

test(creditos_ana) :-
    avance:creditos_aprobados(ana, Creditos),
    Creditos =:= 312.

test(creditos_adrian) :-
    avance:creditos_aprobados(adrian, Creditos),
    Creditos =:= 142.

test(creditos_carla) :-
    avance:creditos_aprobados(carla, Creditos),
    Creditos =:= 132.

test(obligatorias_ana) :-
    avance:obligatorias_aprobadas(ana, N),
    N =:= 23.

test(obligatorias_adrian) :-
    avance:obligatorias_aprobadas(adrian, N),
    N =:= 10.

test(obligatorias_carla) :-
    avance:obligatorias_aprobadas(carla, N),
    N =:= 9.

test(optativas_aprobadas_ana) :-
    avance:optativas_aprobadas(ana, N),
    N =:= 7.

test(optativas_aprobadas_adrian) :-
    avance:optativas_aprobadas(adrian, N),
    N =:= 3.

test(optativas_aprobadas_carla) :-
    avance:optativas_aprobadas(carla, N),
    N =:= 3.

test(sin_trabajo_especial_aprobado) :-
    forall(member(Perfil, [ana, adrian, carla]),
           \+ avance:trabajo_especial_aprobado(Perfil)).

test(items_aprobados_ana) :-
    avance:items_aprobados(ana, N),
    N =:= 30.

test(avance_ana) :-
    avance:avance(ana, Porcentaje),
    Porcentaje > 88.0,
    Porcentaje < 89.0.

test(avance_adrian) :-
    avance:avance(adrian, Porcentaje),
    Porcentaje > 40.0,
    Porcentaje < 41.0.

test(avance_carla) :-
    avance:avance(carla, Porcentaje),
    Porcentaje > 37.0,
    Porcentaje < 38.0.

:- end_tests(avance).
