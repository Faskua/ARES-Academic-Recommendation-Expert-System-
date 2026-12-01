%% ARES - Punto de entrada de la interfaz web
%%
%% Uso:
%%   swipl web.pl                 -> http://localhost:8080
%%   swipl web.pl 8090            -> http://localhost:8090
%%
%% Carga el mismo motor que la CLI y levanta el servidor HTTP. El proceso
%% queda esperando hasta que se interrumpe con Ctrl+C.

:- ensure_loaded('load.pl').
:- use_module('ui/web.pl').

:- initialization(main, main).

main :-
    current_prolog_flag(argv, Argumentos),
    (   Argumentos = [Texto],
        atom_number(Texto, Puerto)
    ->  true
    ;   Puerto = 8080
    ),
    web:servidor(Puerto),
    halt.
