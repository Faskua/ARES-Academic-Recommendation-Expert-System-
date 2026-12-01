%% ARES - Interfaz web minimalista
%%
%% Una sola pagina con un formulario y el resultado de la accion elegida.
%% Este modulo NO contiene logica de negocio: delega en los mismos modulos
%% de core/ que usa la CLI (ui/menu.pl).
%%
%%   swipl web.pl            -> http://localhost:8080
%%
%% Las vistas son predicados puros que devuelven terminos HTML. Asi se
%% pueden probar con PLUnit sin levantar el servidor ni abrir un puerto.

:- module(web, [
    servidor/0,
    servidor/1,
    vista/5,
    parse_escenario/2,
    acciones/1,
    css/1
]).

:- use_module(library(http/http_server)).
:- use_module(library(http/http_parameters)).
:- use_module(library(http/html_write)).
:- use_module(library(readutil)).
:- use_module(library(lists)).

:- use_module('formato.pl').

:- http_handler(root(.), pagina, []).

%% ---------------------------------------------------------------------------
%% Servidor
%% ---------------------------------------------------------------------------

servidor :-
    servidor(8080).

servidor(Puerto) :-
    http_server(http_dispatch, [port(Puerto)]),
    format('ARES escuchando en http://localhost:~w~n', [Puerto]),
    format('Presiona Ctrl+C para detener.~n', []),
    flush_output,
    thread_get_message(web_detener).

%% ---------------------------------------------------------------------------
%% Handler
%% ---------------------------------------------------------------------------

pagina(Request) :-
    http_parameters(Request, [
        perfil(Perfil, [default(ana), atom]),
        accion(Accion, [default(perfil), atom]),
        curso(Curso, [default(''), atom]),
        escenario(TextoEscenario, [default(''), string])
    ]),
    vista(Accion, Perfil, Curso, TextoEscenario, Contenido),
    formulario(Perfil, Accion, Curso, TextoEscenario, Formulario),
    css(Estilo),
    reply_html_page(
        [title('ARES - Recomendacion academica'), style([], Estilo)],
        [ div([class=contenedor], [
            header([], [
                h1([], 'ARES'),
                p([class=bajada], 'Recomendacion academica - FaMAF-UNC')
            ]),
            div([class=layout], [
                nav([class=panel], [Formulario]),
                main([class=resultado], [Contenido])
            ]),
            footer([], 'Sistema experto en Prolog - Plan FaMAF-UNC')
        ])
        ]).

%% ---------------------------------------------------------------------------
%% Formulario
%% ---------------------------------------------------------------------------

formulario(Perfil, Accion, Curso, Texto, form([method=get, action='/'], Campos)) :-
    opciones_perfil(Perfil, Perfiles),
    opciones_accion(Accion, Acciones),
    Campos = [
        label([for=perfil], 'Perfil'),
        select([name=perfil, id=perfil], Perfiles),
        label([for=accion], 'Consulta'),
        select([name=accion, id=accion], Acciones),
        label([for=curso], 'Materia (para explicacion)'),
        input([type=text, name=curso, id=curso, value=Curso,
               placeholder='aed2'], []),
        label([for=escenario], 'Escenario (para what-if)'),
        input([type=text, name=escenario, id=escenario, value=Texto,
               placeholder='max_creditos(20)'], []),
        p([class=ayuda],
          'Escenarios: max_creditos(N), promedio(N), aprobar(C), desaprobar(C), cursar(C), recursar(C), postergar(C), interes(A), agregar_interes(A), sin_interes(A). Tambien se acepta una lista: [max_creditos(25), aprobar(md2)].'),
        button([type=submit, class=boton], 'Consultar')
    ].

opciones_perfil(Seleccion, Opciones) :-
    findall(Perfil, perfiles:estudiante(Perfil), Encontrados),
    sort(Encontrados, Perfiles),
    maplist(opcion_simple(Seleccion), Perfiles, Opciones).

opciones_accion(Seleccion, Opciones) :-
    acciones(Acciones),
    maplist(opcion_accion(Seleccion), Acciones, Opciones).

acciones([
    perfil, avance, recomendacion, optativas,
    explicacion, alertas, whatif, plan
]).

accion_etiqueta(perfil, 'Perfil').
accion_etiqueta(avance, 'Avance academico').
accion_etiqueta(recomendacion, 'Recomendacion del cuatrimestre').
accion_etiqueta(optativas, 'Par de optativas').
accion_etiqueta(explicacion, 'Explicar una materia').
accion_etiqueta(alertas, 'Alertas y egreso').
accion_etiqueta(whatif, 'Comparar escenario what-if').
accion_etiqueta(plan, 'Plan hasta el egreso').

opcion_simple(Seleccion, Valor, option(Atributos, Valor)) :-
    atributos_opcion(Seleccion, Valor, Atributos).

opcion_accion(Seleccion, Accion, option(Atributos, Etiqueta)) :-
    accion_etiqueta(Accion, Etiqueta),
    atributos_opcion(Seleccion, Accion, Atributos).

atributos_opcion(Seleccion, Valor, Atributos) :-
    (   Valor == Seleccion
    ->  Atributos = [value=Valor, selected]
    ;   Atributos = [value=Valor]
    ).

%% ---------------------------------------------------------------------------
%% Despacho de vistas
%% ---------------------------------------------------------------------------

vista(Accion, Perfil, Curso, Texto, Contenido) :-
    (   \+ perfiles:estudiante(Perfil)
    ->  aviso(error, 'Perfil desconocido',
              'Elegi uno de los perfiles disponibles.', Contenido)
    ;   acciones(Acciones), \+ memberchk(Accion, Acciones)
    ->  aviso(error, 'Consulta desconocida',
              'Elegi una consulta del menu.', Contenido)
    ;   once(vista_accion(Accion, Perfil, Curso, Texto, Crudo))
    ->  once(html_contenido(Crudo, Contenido))
    ;   aviso(error, 'Sin resultados',
              'No hay datos para esa combinacion. Revisa el perfil, la materia o el escenario.',
              Contenido)
    ).

%% Las vistas devuelven terminos cortos (seccion/2, aviso/3). Este paso los
%% traduce a terminos HTML antes de entregarlos a reply_html_page/3.
html_contenido(seccion(Titulo, Cuerpo), Html) :-
    !,
    html_contenido(Cuerpo, CuerpoHtml),
    seccion(Titulo, CuerpoHtml, Html).
html_contenido(aviso(Tipo, Titulo, Texto), Html) :-
    !,
    aviso(Tipo, Titulo, Texto, Html).
html_contenido(Lista, Html) :-
    is_list(Lista),
    !,
    maplist(html_contenido, Lista, Html).
html_contenido(Termino, Html) :-
    compound(Termino),
    !,
    Termino =.. [Nombre|Argumentos],
    maplist(html_contenido, Argumentos, ArgumentosHtml),
    Html =.. [Nombre|ArgumentosHtml].
html_contenido(Atom, Atom).

vista_accion(perfil, Perfil, _, _, Contenido) :-
    perfiles:anio_actual(Perfil, Anio),
    perfiles:cuatrimestre_actual(Perfil, Cuatrimestre),
    perfiles:promedio(Perfil, Promedio),
    perfiles:max_creditos(Perfil, Maximo),
    perfiles:objetivo(Perfil, Objetivo),
    findall(Interes, perfiles:interes(Perfil, Interes), Intereses),
    formato:lista(Intereses, InteresesTexto),
    formato:creditos(Maximo, MaximoTexto),
    formato_fecha(Anio-Cuatrimestre, Ubicacion),
    pares_tabla([
        'Perfil'-Perfil,
        'Ubicacion'-Ubicacion,
        'Promedio'-Promedio,
        'Carga maxima'-MaximoTexto,
        'Objetivo'-Objetivo,
        'Intereses'-InteresesTexto
    ], Tabla),
    Contenido = seccion('Perfil', [Tabla]).

vista_accion(avance, Perfil, _, _, Contenido) :-
    avance:avance(Perfil, Porcentaje),
    avance:creditos_aprobados(Perfil, Creditos),
    avance:creditos_totales(Totales),
    avance:obligatorias_aprobadas(Perfil, Obligatorias),
    avance:optativas_aprobadas(Perfil, Optativas),
    avance:items_aprobados(Perfil, Items),
    avance:items_totales(ItemsTotales),
    formato:porcentaje(Porcentaje, Texto),
    pares_tabla([
        'Avance'-Texto,
        'Creditos'-Creditos/Totales,
        'Obligatorias'-Obligatorias/25,
        'Optativas'-Optativas/2,
        'Items'-Items/ItemsTotales
    ], Tabla),
    Contenido = seccion('Avance academico', [
        p([class=destacado], ['Avance: ', Texto]),
        Tabla
    ]).

vista_accion(recomendacion, Perfil, _, _, Contenido) :-
    recomendador:recomendar(Perfil, Seleccion, Creditos),
    findall([Curso, Puntaje, CreditosCurso],
            ( member(Curso, Seleccion),
              puntuacion:puntaje(Perfil, Curso, Puntaje),
              puntuacion:creditos_de(Curso, CreditosCurso)
            ),
            Filas),
    tabla_html(['Materia', 'Puntaje', 'Creditos'], Filas, Tabla),
    formato:creditos(Creditos, CreditosTexto),
    Contenido = seccion('Recomendacion del cuatrimestre', [
        Tabla,
        p([class=destacado], ['Total: ', CreditosTexto])
    ]).

vista_accion(optativas, Perfil, _, _, Contenido) :-
    selector_optativas:recomendar_par(Perfil, [O1, O2]),
    selector_optativas:puntaje_par(Perfil, O1, O2, Puntaje),
    findall([Optativa, Nombre, Area],
            ( member(Optativa, [O1, O2]),
              optativas:optativa(Optativa, Nombre, Area, _, _, _)
            ),
            Filas),
    tabla_html(['Optativa', 'Nombre', 'Area'], Filas, Tabla),
    Contenido = seccion('Par de optativas', [
        Tabla,
        p([class=destacado], ['Puntaje del par: ', Puntaje])
    ]).

vista_accion(explicacion, _, '', _, aviso(info, 'Elegi una materia',
    'Escribi un codigo como aed2 en el campo "Materia" y volve a consultar.')) :- !.
vista_accion(explicacion, Perfil, Curso, _, Contenido) :-
    explicaciones:por_que(Perfil, Curso, Razones),
    Razones \= [],
    findall(li([], Texto),
            ( member(Razon, Razones),
              explicaciones:texto(Razon, Texto)
            ),
            Items),
    format(atom(Titulo), 'Por que ~w', [Curso]),
    Contenido = seccion(Titulo, [
        p([], ['Razones para ', Perfil, ':']),
        ul([class=razones], Items)
    ]).

vista_accion(alertas, Perfil, _, _, Contenido) :-
    riesgo:fecha_egreso(Perfil, Fecha),
    riesgo:alertas(Perfil, Alertas),
    formato_fecha(Fecha, FechaTexto),
    (   Alertas == []
    ->  Detalle = p([class=ok], 'Sin alertas: el plan no muestra riesgos.')
    ;   findall(li([class=Clase], Texto),
                ( member(Alerta, Alertas),
                  once(alerta_texto(Alerta, Texto)),
                  alerta_clase(Alerta, Clase)
                ),
                Items),
        Detalle = ul([class=alertas], Items)
    ),
    Contenido = seccion('Alertas y egreso', [
        p([class=destacado], ['Egreso estimado: ', FechaTexto]),
        Detalle
    ]).

vista_accion(whatif, _, _, Texto, aviso(info, 'Escenario invalido',
    'Ejemplo valido: max_creditos(20). Tambien: [max_creditos(25), aprobar(md2)].')) :-
    \+ parse_escenario(Texto, _), !.
vista_accion(whatif, Perfil, _, Texto, Contenido) :-
    parse_escenario(Texto, Escenario),
    what_if:comparar_planes(Perfil, Escenario, Comparacion),
    comparacion_html(Perfil, Escenario, Comparacion, Contenido).

vista_accion(plan, Perfil, _, _, Contenido) :-
    planificador:plan_hasta_egreso(Perfil, Plan),
    findall(Fila,
            ( member(Elemento, Plan),
              fila_plan(Elemento, Fila)
            ),
            Filas),
    tabla_html(['Periodo', 'Materias', 'Creditos'], Filas, Tabla),
    Contenido = seccion('Plan hasta el egreso', [Tabla]).

%% ---------------------------------------------------------------------------
%% Comparacion what-if
%% ---------------------------------------------------------------------------

comparacion_html(Perfil, Escenario,
                 comparacion(Base, Alternativo,
                             duracion(DuracionBase, DuracionAlternativa),
                             diferencia(Diferencia),
                             materias_afectadas(Afectadas)),
                 seccion('Comparacion what-if', Contenido)) :-
    periodo_final(Base, EgresoBase),
    periodo_final(Alternativo, EgresoAlternativo),
    texto_diferencia(Diferencia, TextoDiferencia),
    term_to_atom(Escenario, EscenarioTexto),
    pares_tabla([
        'Escenario'-EscenarioTexto,
        'Egreso base'-EgresoBase,
        'Egreso alternativo'-EgresoAlternativo,
        'Periodos'-DuracionBase/DuracionAlternativa,
        'Diferencia'-TextoDiferencia
    ], Resumen),
    afectadas_html(Base, Alternativo, Afectadas, AfectadasHtml),
    Contenido = [p([], ['Comparacion para ', Perfil]), Resumen, AfectadasHtml].

afectadas_html(_, _, [], p([], 'Materias afectadas: ninguna.')) :- !.
afectadas_html(Base, Alternativo, Afectadas, Contenido) :-
    findall([Curso, Nombre, PeriodoBase, PeriodoAlternativo],
            ( member(Curso, Afectadas),
              nombre_curso(Curso, Nombre),
              periodo_texto(Base, Curso, PeriodoBase),
              periodo_texto(Alternativo, Curso, PeriodoAlternativo)
            ),
            Filas),
    tabla_html(['Materia', 'Nombre', 'Base', 'Alternativo'], Filas, Tabla),
    Contenido = seccion('Materias afectadas', [Tabla]).

%% ---------------------------------------------------------------------------
%% Parseo seguro de escenarios
%% ---------------------------------------------------------------------------

parse_escenario(Texto, Escenario) :-
    atom_string(Atom, Texto),
    catch(read_term_from_atom(Atom, Term, [syntax_errors(error)]), _, fail),
    validar_escenario(Term),
    Escenario = Term,
    !.

validar_escenario(Lista) :-
    is_list(Lista),
    !,
    Lista \== [],
    maplist(validar_cambio, Lista).
validar_escenario(Cambio) :-
    validar_cambio(Cambio).

validar_cambio(Term) :-
    compound(Term),
    functor(Term, Nombre, 1),
    memberchk(Nombre, [max_creditos, promedio, anio_actual,
                       cuatrimestre_actual, objetivo, interes,
                       agregar_interes, sin_interes, aprobar, desaprobar,
                       cursar, recursar, postergar]),
    arg(1, Term, Valor),
    validar_valor(Nombre, Valor),
    !.

validar_valor(Nombre, Valor) :-
    (   Nombre == max_creditos
    ->  number(Valor), Valor > 0
    ;   Nombre == promedio
    ->  number(Valor), Valor >= 0, Valor =< 10
    ;   Nombre == anio_actual
    ->  integer(Valor), Valor >= 0, Valor =< 20
    ;   Nombre == cuatrimestre_actual
    ->  integer(Valor), memberchk(Valor, [1, 2])
    ;   Nombre == objetivo
    ->  memberchk(Valor, [especializarse, equilibrar, graduarse])
    ;   memberchk(Nombre, [aprobar, desaprobar, cursar, recursar, postergar])
    ->  catch(grafo:es_curso(Valor), _, fail)
    ;   atom(Valor), Valor \== ''
    ).

%% ---------------------------------------------------------------------------
%% Ayudas de presentacion
%% ---------------------------------------------------------------------------

seccion(Titulo, Cuerpo, section([class=seccion], [h2([], Titulo)|Cuerpo])).

aviso(Tipo, Titulo, Texto, div([class=['aviso', Tipo]], [
    h2([], Titulo),
    p([], Texto)
])).

pares_tabla(Pares, Tabla) :-
    findall([Clave, Valor], member(Clave-Valor, Pares), Filas),
    tabla_html(['Campo', 'Valor'], Filas, Tabla).

tabla_html(Encabezados, Filas, table([class=tabla], [
    thead(Cabecera),
    tbody(Cuerpo)
])) :-
    fila_html(th, Encabezados, CeldasCabecera),
    Cabecera = tr(CeldasCabecera),
    maplist(fila_tabla, Filas, Cuerpo).

fila_tabla(Celdas, tr(Fila)) :-
    fila_html(td, Celdas, Fila).

fila_html(Tag, Celdas, Elemento) :-
    maplist(celda_html(Tag), Celdas, Elemento).

celda_html(Tag, Valor, Elemento) :-
    format(atom(Texto), '~w', [Valor]),
    Elemento =.. [Tag, [], Texto].

alerta_texto(cuello_botella(Curso), Texto) :-
    nombre_curso(Curso, Nombre),
    format(atom(Texto), 'Cuello de botella: ~w (~w) desbloquea 3 o mas materias.',
           [Curso, Nombre]).
alerta_texto(materia_critica_sin_aprobar(Curso), Texto) :-
    nombre_curso(Curso, Nombre),
    format(atom(Texto),
           'Materia critica sin aprobar: ~w (~w) no entra en el primer periodo.',
           [Curso, Nombre]).
alerta_texto(sobrecarga(Periodo, Creditos), Texto) :-
    formato_fecha(Periodo, PeriodoTexto),
    format(atom(Texto), 'Sobrecarga en ~w: ~w creditos.',
           [PeriodoTexto, Creditos]).
alerta_texto(riesgo_atraso(Perfil), Texto) :-
    format(atom(Texto),
           'Riesgo de atraso: el egreso de ~w supera el ano nominal + 1.',
           [Perfil]).
alerta_texto(conflicto_oferta(Curso), Texto) :-
    nombre_curso(Curso, Nombre),
    format(atom(Texto),
           'Conflicto de oferta: ~w (~w) es elegible pero el plan la posterga.',
           [Curso, Nombre]).
alerta_texto(Alerta, Texto) :-
    format(atom(Texto), '~w', [Alerta]).

alerta_clase(riesgo_atraso(_), alerta).
alerta_clase(sobrecarga(_, _), alerta).
alerta_clase(_, aviso).

texto_diferencia(0, 'sin cambios') :- !.
texto_diferencia(Diferencia, Texto) :-
    Diferencia > 0,
    !,
    format(atom(Texto), '+~w periodo(s)', [Diferencia]).
texto_diferencia(Diferencia, Texto) :-
    format(atom(Texto), '~w periodo(s)', [Diferencia]).

periodo_final(Plan, Texto) :-
    findall(Anio-Cuatrimestre,
            member(periodo(Anio, Cuatrimestre, _, _), Plan),
            Fechas),
    (   Fechas == []
    ->  Texto = '-'
    ;   last(Fechas, Anio-Cuatrimestre),
        formato_fecha(Anio-Cuatrimestre, Texto)
    ).

periodo_texto(Plan, Curso, Texto) :-
    (   periodos_de_curso(Plan, Curso, [Anio-Cuatrimestre|_])
    ->  formato_fecha(Anio-Cuatrimestre, Texto)
    ;   Texto = '-'
    ).

periodos_de_curso(Plan, Curso, Fechas) :-
    findall(Anio-Cuatrimestre,
            ( member(periodo(Anio, Cuatrimestre, Cursos, _), Plan),
              memberchk(Curso, Cursos)
            ),
            Fechas).

formato_fecha(Anio-Cuatrimestre, Texto) :-
    format(atom(Texto), '~w-~w', [Anio, Cuatrimestre]).

nombre_curso(Curso, Nombre) :-
    (   plan:asignatura(Curso, Nombre, _, _, _, _, _, _, _)
    ->  true
    ;   optativas:optativa(Curso, Nombre, _, _, _, _)
    ->  true
    ;   Nombre = Curso
    ).

fila_plan(periodo(Anio, Cuatrimestre, Cursos, Creditos), [Fecha, Materias, Creditos]) :-
    formato_fecha(Anio-Cuatrimestre, Fecha),
    atomic_list_concat(Cursos, ', ', Materias).
fila_plan(anual(Anio, Cursos, Creditos), [Fecha, Materias, Creditos]) :-
    atom_concat(Anio, ' (anual)', Fecha),
    atomic_list_concat(Cursos, ', ', Materias).

%% ---------------------------------------------------------------------------
%% Estilos embebidos (sin archivos externos ni CDN)
%% ---------------------------------------------------------------------------

css(Estilo) :-
    Lineas = [
        '* { box-sizing: border-box; }',
        'body { margin: 0; background: #f5f6f8; color: #20242a;',
        '       font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; }',
        '.contenedor { max-width: 1000px; margin: 0 auto; padding: 32px 20px; }',
        'h1 { margin: 0; font-size: 30px; letter-spacing: -0.5px; }',
        '.bajada { margin: 4px 0 24px; color: #6b7280; }',
        '.layout { display: flex; gap: 20px; align-items: flex-start; }',
        '.panel, .resultado { background: #fff; border: 1px solid #e5e7eb;',
        '  border-radius: 10px; padding: 20px; }',
        '.panel { width: 300px; flex: 0 0 300px; }',
        '.resultado { flex: 1; min-width: 0; overflow-x: auto; }',
        'label { display: block; margin: 14px 0 4px; font-size: 13px;',
        '        font-weight: 600; color: #374151; }',
        'select, input[type=text] { width: 100%; padding: 8px 10px;',
        '  border: 1px solid #d1d5db; border-radius: 6px; font-size: 14px; }',
        '.ayuda { font-size: 11px; line-height: 1.5; color: #6b7280; }',
        '.boton { margin-top: 10px; width: 100%; padding: 10px; border: 0;',
        '  border-radius: 6px; background: #2563eb; color: white;',
        '  font-size: 14px; font-weight: 600; cursor: pointer; }',
        '.boton:hover { background: #1d4ed8; }',
        'h2 { margin: 0 0 14px; font-size: 19px; }',
        '.seccion h2 { border-bottom: 1px solid #e5e7eb; padding-bottom: 8px; }',
        '.tabla { border-collapse: collapse; width: 100%; font-size: 14px; }',
        '.tabla th, .tabla td { border: 1px solid #e5e7eb;',
        '  padding: 7px 10px; text-align: left; }',
        '.tabla th { background: #f9fafb; font-weight: 600; }',
        '.destacado { font-size: 16px; font-weight: 600; color: #1d4ed8; }',
        '.ok { color: #15803d; font-weight: 600; }',
        '.razones li, .alertas li { margin: 6px 0; }',
        '.aviso { padding: 14px 16px; border-radius: 8px; border-left: 4px solid; }',
        '.aviso.info { background: #eff6ff; border-color: #3b82f6; }',
        '.aviso.error { background: #fef2f2; border-color: #ef4444; }',
        '.aviso.aviso { background: #fffbeb; border-color: #f59e0b; }',
        '.alertas li.aviso { color: #92400e; }',
        '.alertas li.alerta { color: #b91c1c; font-weight: 600; }',
        'footer { margin-top: 20px; font-size: 12px; color: #9ca3af; }',
        '@media (max-width: 700px) { .layout { flex-direction: column; }',
        '  .panel { width: 100%; flex: auto; } }'
    ],
    atomic_list_concat(Lineas, '\n', Estilo).
