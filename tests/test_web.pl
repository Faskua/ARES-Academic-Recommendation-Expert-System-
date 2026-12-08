%% ARES - Pruebas de la interfaz web
%%
%% Se prueban las vistas puras. El servidor HTTP no se levanta: ninguna
%% prueba abre puertos ni hace peticiones.

:- use_module('../ui/web.pl').

:- begin_tests(web).

%% ---------------------------------------------------------------------------
%% Acciones
%% ---------------------------------------------------------------------------

test(acciones_disponibles) :-
    web:acciones(Acciones),
    length(Acciones, 7),
    memberchk(perfil, Acciones),
    memberchk(alertas, Acciones),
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
%% Vistas
%% ---------------------------------------------------------------------------

test(vista_perfil_ana) :-
    web:vista(perfil, ana, '', Html),
    contiene(Html, 'section'),
    contiene(Html, 'ana'),
    contiene(Html, '8.5').

test(vista_avance_ana) :-
    web:vista(avance, ana, '', Html),
    contiene(Html, '88.64%'),
    contiene(Html, '312/352').

test(vista_recomendacion_adrian) :-
    web:vista(recomendacion, adrian, '', Html),
    contiene(Html, 'aed2'),
    contiene(Html, '90'),
    contiene(Html, '15 creditos').

test(vista_optativas_ana) :-
    web:vista(optativas, ana, '', Html),
    contiene(Html, 'IA-01'),
    contiene(Html, 'IA-03'),
    contiene(Html, 'cursada'),
    contiene(Html, '5-2').

test(vista_explicacion_adrian) :-
    web:vista(explicacion, adrian, aed2, Html),
    contiene(Html, 'Por que aed2'),
    contiene(Html, 'recursas').

test(vista_explicacion_muestra_estado_aprobada) :-
    web:vista(explicacion, ana, md1, Html),
    contiene(Html, 'Estado:'),
    contiene(Html, 'aprobada').

test(vista_explicacion_muestra_estado_no_aprobada) :-
    web:vista(explicacion, adrian, bd, Html),
    contiene(Html, 'Estado:'),
    contiene(Html, 'no aprobada'),
    contiene(Html, 'No hay razones de puntaje').

test(vista_explicacion_sin_curso) :-
    web:vista(explicacion, adrian, '', Html),
    contiene(Html, 'Elegi una materia').

test(vista_alertas_carla) :-
    web:vista(alertas, carla, '', Html),
    contiene(Html, '9-1'),
    contiene(Html, 'Riesgo de atraso').

test(vista_alertas_ana_sin_riesgos) :-
    web:vista(alertas, ana, '', Html),
    contiene(Html, 'Sin alertas'),
    contiene(Html, '5-2').

test(vista_plan_ana) :-
    web:vista(plan, ana, '', Html),
    contiene(Html, 'IA-01'),
    contiene(Html, 'trabajo_especial'),
    contiene(Html, '5-2').

test(vista_perfil_desconocido) :-
    web:vista(avance, inexistente, '', Html),
    contiene(Html, 'Perfil desconocido').

test(vista_consulta_desconocida) :-
    web:vista(no_existe, ana, '', Html),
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
    contiene(Estilo, '#5f6f3a'),
    contiene(Estilo, '#7a5c43'),
    contiene(Estilo, '@media').

:- end_tests(web).

%% Convierte cualquier termino en texto para buscar subcadenas sin depender
%% de la representacion interna exacta del HTML.
contiene(Termino, Texto) :-
    with_output_to(atom(Representacion), writeq(Termino)),
    once(sub_string(Representacion, _, _, _, Texto)).
