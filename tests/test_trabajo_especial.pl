%% ARES - Pruebas del area de Trabajo Especial

:- begin_tests(trabajo_especial).

test(area_de_ana) :-
    trabajo_especial:area_trabajo_especial(ana, Area),
    Area == ia.

test(area_coincide_con_optativas_de_referencia) :-
    trabajo_especial:area_trabajo_especial(ana, Area),
    trabajo_especial:optativas_elegidas(ana, Optativas),
    memberchk('IA-01', Optativas),
    memberchk('IA-02', Optativas),
    forall(member(O, ['IA-01', 'IA-02']), optativas:area_optativa(O, Area)).

test(optativas_de_referencia_de_ana) :-
    trabajo_especial:optativas_elegidas(ana, Optativas),
    Optativas == ['SW-04', 'TEC-02', 'SIS-05', 'IA-03', 'SIS-03',
                  'SW-01', 'SW-02', 'IA-01', 'IA-02'].

test(adrian_sin_area, [fail]) :-
    trabajo_especial:area_trabajo_especial(adrian, _).

test(carla_sin_area, [fail]) :-
    trabajo_especial:area_trabajo_especial(carla, _).

test(adrian_sin_optativas_de_referencia, [fail]) :-
    trabajo_especial:optativas_elegidas(adrian, _).

:- end_tests(trabajo_especial).
