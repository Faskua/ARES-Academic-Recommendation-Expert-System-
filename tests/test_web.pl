%% ARES - Pruebas de la interfaz web
%%
%% Se prueban las vistas puras y el parser de escenarios. El servidor HTTP
%% no se levanta: ninguna prueba abre puertos ni hace peticiones.

:- use_module('../ui/web.pl').

:- begin_tests(web).

%% ---------------------------------------------------------------------------
%% Acciones
%% ---------------------------------------------------------------------------

test(acciones_disponibles) :-
    web:acciones(Acciones),
    length(Acciones, 8),
    memberchk(perfil, Acciones),
    memberchk(alertas, Acciones),
    memberchk(whatif, Acciones),
    memberchk(plan, Acciones).

test(acciones_cubren_la_cli_excepto_persistencia) :-
    menu:opciones(Opciones),
    web:acciones(Acciones),
    forall(member(Clave-_, Opciones),
           ( memberchk(Clave, [guardar, cargar, salir])
           -> true
           ;  memberchk(Clave, Acciones)
           )).

%% ---------------------------------------------------------------------------
%% Parser de escenarios
%% ---------------------------------------------------------------------------

test(parse_max_creditos) :-
    web:parse_escenario("max_creditos(20)", Escenario),
    Escenario == max_creditos(20).

test(parse_lista_de_cambios) :-
    web:parse_escenario("[max_creditos(25), aprobar(md2)]", Escenario),
    Escenario == [max_creditos(25), aprobar(md2)].

test(parse_acepta_atomo) :-
    web:parse_escenario('promedio(8.5)', Escenario),
    Escenario == promedio(8.5).

test(parse_rechaza_termino_peligroso, [fail]) :-
    web:parse_escenario("halt(0)", _).

test(parse_rechaza_functor_desconocido, [fail]) :-
    web:parse_escenario("borrar_todo(x)", _).

test(parse_rechaza_sintaxis_invalida, [fail]) :-
    web:parse_escenario("max_creditos(", _).

test(parse_rechaza_valor_negativo, [fail]) :-
    web:parse_escenario("max_creditos(-5)", _).

test(parse_rechaza_promedio_fuera_de_rango, [fail]) :-
    web:parse_escenario("promedio(15)", _).

test(parse_rechaza_curso_inexistente, [fail]) :-
    web:parse_escenario("aprobar(no_existe)", _).

%% ---------------------------------------------------------------------------
%% Vistas
%% ---------------------------------------------------------------------------

test(vista_perfil_ana) :-
    web:vista(perfil, ana, '', '', Html),
    contiene(Html, 'section'),
    contiene(Html, 'ana'),
    contiene(Html, '8.5').

test(vista_avance_ana) :-
    web:vista(avance, ana, '', '', Html),
    contiene(Html, '85.82%'),
    contiene(Html, '242/282').

test(vista_recomendacion_adrian) :-
    web:vista(recomendacion, adrian, '', '', Html),
    contiene(Html, 'aed2'),
    contiene(Html, '90'),
    contiene(Html, '15 creditos').

test(vista_optativas_ana) :-
    web:vista(optativas, ana, '', '', Html),
    contiene(Html, 'IA-01'),
    contiene(Html, 'IA-03'),
    contiene(Html, '40').

test(vista_explicacion_adrian) :-
    web:vista(explicacion, adrian, aed2, '', Html),
    contiene(Html, 'Por que aed2'),
    contiene(Html, 'recursas').

test(vista_explicacion_sin_curso) :-
    web:vista(explicacion, adrian, '', '', Html),
    contiene(Html, 'Elegi una materia').

test(vista_alertas_carla) :-
    web:vista(alertas, carla, '', '', Html),
    contiene(Html, '7-1'),
    contiene(Html, 'Riesgo de atraso').

test(vista_alertas_ana_sin_riesgos) :-
    web:vista(alertas, ana, '', '', Html),
    contiene(Html, 'Sin alertas'),
    contiene(Html, '5-2').

test(vista_whatif_carla) :-
    web:vista(whatif, carla, '', 'max_creditos(20)', Html),
    contiene(Html, '7-2'),
    contiene(Html, 'md2'),
    contiene(Html, '+1 periodo(s)').

test(vista_whatif_escenario_invalido) :-
    web:vista(whatif, carla, '', 'borrar_todo(x)', Html),
    contiene(Html, 'Escenario invalido').

test(vista_plan_ana) :-
    web:vista(plan, ana, '', '', Html),
    contiene(Html, 'IA-01'),
    contiene(Html, 'trabajo_especial'),
    contiene(Html, '5-2').

test(vista_perfil_desconocido) :-
    web:vista(avance, inexistente, '', '', Html),
    contiene(Html, 'Perfil desconocido').

test(vista_consulta_desconocida) :-
    web:vista(no_existe, ana, '', '', Html),
    contiene(Html, 'Consulta desconocida').

%% ---------------------------------------------------------------------------
%% Estructura HTML y estilos
%% ---------------------------------------------------------------------------

test(tabla_tiene_encabezado_y_filas) :-
    web:tabla_html(['A', 'B'], [[1, 2], [3, 4]], Tabla),
    Tabla == table([class=tabla], [
        thead(tr([th([], 'A'), th([], 'B')])),
        tbody([tr([td([], '1'), td([], '2')]),
               tr([td([], '3'), td([], '4')])])
    ]).

test(css_embebido) :-
    web:css(Estilo),
    contiene(Estilo, '.tabla'),
    contiene(Estilo, '#2563eb'),
    contiene(Estilo, '@media').

:- end_tests(web).

%% Convierte cualquier termino en texto para buscar subcadenas sin depender
%% de la representacion interna exacta del HTML.
contiene(Termino, Texto) :-
    with_output_to(atom(Representacion), writeq(Termino)),
    once(sub_string(Representacion, _, _, _, Texto)).
