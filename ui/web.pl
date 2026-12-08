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
    vista/4,
    acciones/1,
    css/1
]).

:- use_module(library(http/http_server)).
:- use_module(library(http/http_parameters)).
:- use_module(library(http/html_write)).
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
        curso(Curso, [default(''), atom])
    ]),
    vista(Accion, Perfil, Curso, Contenido),
    formulario(Perfil, Accion, Curso, Formulario),
    css(Estilo),
    reply_html_page(
        [title('ARES - Recomendacion academica'), style([], Estilo)],
        [ div([class=contenedor], [
            header([], [
                h1([], 'ARES'),
                p([class=bajada], 'Recomendacion academica - Ciencias de la Computacion')
            ]),
            div([class=layout], [
                nav([class=panel], [Formulario]),
                main([class=resultado], [Contenido])
            ]),
            footer([], 'Sistema experto en Prolog - Plan de estudios')
        ])
        ]).

%% ---------------------------------------------------------------------------
%% Formulario
%% ---------------------------------------------------------------------------

formulario(Perfil, Accion, Curso, form([method=get, action='/'], Campos)) :-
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
    explicacion, alertas, plan
]).

accion_etiqueta(perfil, 'Perfil').
accion_etiqueta(avance, 'Avance academico').
accion_etiqueta(recomendacion, 'Recomendacion del semestre').
accion_etiqueta(optativas, 'Optativas por semestre').
accion_etiqueta(explicacion, 'Explicar una materia').
accion_etiqueta(alertas, 'Alertas y egreso').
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

vista(Accion, Perfil, Curso, Contenido) :-
    (   \+ perfiles:estudiante(Perfil)
    ->  aviso(error, 'Perfil desconocido',
              'Elegi uno de los perfiles disponibles.', Contenido)
    ;   acciones(Acciones), \+ memberchk(Accion, Acciones)
    ->  aviso(error, 'Consulta desconocida',
              'Elegi una consulta del menu.', Contenido)
    ;   once(vista_accion(Accion, Perfil, Curso, Crudo))
    ->  once(html_contenido(Crudo, Contenido))
    ;   aviso(error, 'Sin resultados',
              'No hay datos para esa combinacion. Revisa el perfil y la materia.',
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

vista_accion(perfil, Perfil, _, Contenido) :-
    perfiles:anio_actual(Perfil, Anio),
    perfiles:semestre_actual(Perfil, Semestre),
    perfiles:promedio(Perfil, Promedio),
    perfiles:max_creditos(Perfil, Maximo),
    perfiles:objetivo(Perfil, Objetivo),
    findall(Interes, perfiles:interes(Perfil, Interes), Intereses),
    formato:lista(Intereses, InteresesTexto),
    formato:creditos(Maximo, MaximoTexto),
    formato_fecha(Anio-Semestre, Ubicacion),
    pares_tabla([
        'Perfil'-Perfil,
        'Ubicacion'-Ubicacion,
        'Promedio'-Promedio,
        'Carga maxima'-MaximoTexto,
        'Objetivo'-Objetivo,
        'Intereses'-InteresesTexto
    ], Tabla),
    Contenido = seccion('Perfil', [Tabla]).

vista_accion(avance, Perfil, _, Contenido) :-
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
        'Optativas'-Optativas/9,
        'Items'-Items/ItemsTotales
    ], Tabla),
    Contenido = seccion('Avance academico', [
        p([class=destacado], ['Avance: ', Texto]),
        Tabla
    ]).

vista_accion(recomendacion, Perfil, _, Contenido) :-
    recomendador:recomendar(Perfil, Seleccion, Creditos),
    findall([Curso, Puntaje, CreditosCurso],
            ( member(Curso, Seleccion),
              puntuacion:puntaje(Perfil, Curso, Puntaje),
              puntuacion:creditos_de(Curso, CreditosCurso)
            ),
            Filas),
    tabla_html(['Materia', 'Puntaje', 'Creditos'], Filas, Tabla),
    formato:creditos(Creditos, CreditosTexto),
    Contenido = seccion('Recomendacion del semestre', [
        Tabla,
        p([class=destacado], ['Total: ', CreditosTexto])
    ]).

vista_accion(optativas, Perfil, _, Contenido) :-
    selector_optativas:recomendar_semestres(Perfil, Recomendaciones),
    findall([Periodo, Optativa, Nombre, Area, Puntaje, Estado],
            ( member(optativa_periodo(Anio, Semestre, Codigo,
                                      Puntaje, _), Recomendaciones),
              formato_fecha(Anio-Semestre, Periodo),
              fila_optativa(Perfil, Codigo, Optativa, Nombre, Area, Estado)
            ),
            Filas),
    tabla_html(['Periodo', 'Optativa', 'Nombre', 'Area', 'Puntaje', 'Estado'],
               Filas, Tabla),
    Contenido = seccion('Optativas por semestre', [Tabla]).

vista_accion(explicacion, _, '', aviso(info, 'Elegi una materia',
    'Escribi un codigo como aed2 en el campo "Materia" y volve a consultar.')) :- !.
vista_accion(explicacion, Perfil, Curso, Contenido) :-
    explicaciones:estado_materia(Perfil, Curso, Estado),
    formato:texto_estado(Estado, EstadoTexto),
    explicaciones:por_que(Perfil, Curso, Razones),
    (   Razones == []
    ->  Detalle = [p([], ['No hay razones de puntaje para esta materia.'])]
    ;   findall(li([], Texto),
                ( member(Razon, Razones),
                  explicaciones:texto(Razon, Texto)
                ),
                Items),
        Detalle = [p([], ['Razones de puntaje:']),
                   ul([class=razones], Items)]
    ),
    format(atom(Titulo), 'Por que ~w', [Curso]),
    Contenido = seccion(Titulo, [
        p([], ['Perfil: ', Perfil]),
        p([class=destacado], ['Estado: ', EstadoTexto])
        | Detalle
    ]).

vista_accion(alertas, Perfil, _, Contenido) :-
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

vista_accion(plan, Perfil, _, Contenido) :-
    planificador:plan_hasta_egreso(Perfil, Plan),
    findall(Fila,
            ( member(Elemento, Plan),
              fila_plan(Elemento, Fila)
            ),
            Filas),
    tabla_html(['Periodo', 'Materias', 'Creditos'], Filas, Tabla),
    Contenido = seccion('Plan hasta el egreso', [Tabla]).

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

fila_optativa(_, sin_optativa, '-', '-', '-', 'sin candidata') :- !.
fila_optativa(Perfil, Codigo, Codigo, Nombre, Area, Estado) :-
    optativas:optativa(Codigo, Nombre, Area, _, _, _),
    (   perfiles:aprobo(Perfil, Codigo)
    ->  Estado = cursada
    ;   Estado = recomendada
    ).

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

formato_fecha(Anio-Semestre, Texto) :-
    format(atom(Texto), '~w-~w', [Anio, Semestre]).

nombre_curso(Curso, Nombre) :-
    (   plan:asignatura(Curso, Nombre, _, _, _, _, _, _, _)
    ->  true
    ;   optativas:optativa(Curso, Nombre, _, _, _, _)
    ->  true
    ;   Nombre = Curso
    ).

fila_plan(periodo(Anio, Semestre, Cursos, Creditos), [Fecha, Materias, Creditos]) :-
    formato_fecha(Anio-Semestre, Fecha),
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
        ':root {',
        '  --crema: #f4efe2;',
        '  --crema-clara: #fffdf7;',
        '  --crema-media: #ede2cf;',
        '  --marron: #7a5c43;',
        '  --marron-oscuro: #4e382b;',
        '  --marron-suave: #a98a6b;',
        '  --olivo: #5f6f3a;',
        '  --olivo-oscuro: #4b592d;',
        '  --olivo-suave: #7b8a4d;',
        '  --texto: #3a2f24;',
        '  --texto-suave: #77695a;',
        '  --borde: #d9cdbb;',
        '  --borde-fuerte: #c7b7a2;',
        '}',
        'body { margin: 0; background: var(--crema); color: var(--texto);',
        '       font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;',
        '       line-height: 1.5; }',
        '::selection { background: #e3d5c0; color: var(--marron-oscuro); }',
        '.contenedor { max-width: 1040px; margin: 0 auto; padding: 40px 24px; }',
        'header { margin-bottom: 24px; padding-bottom: 18px;',
        '         border-bottom: 2px solid var(--marron-suave); }',
        'h1 { margin: 0; font-size: 34px; letter-spacing: -0.8px;',
        '     font-family: Georgia, "Times New Roman", serif;',
        '     color: var(--marron-oscuro); }',
        '.bajada { margin: 6px 0 0; color: var(--marron); font-size: 15px; }',
        '.layout { display: flex; gap: 24px; align-items: flex-start; }',
        '.panel, .resultado { background: var(--crema-clara);',
        '  border: 1px solid var(--borde); border-radius: 14px; padding: 22px;',
        '  box-shadow: 0 10px 28px rgba(78, 56, 43, 0.08); }',
        '.panel { width: 310px; flex: 0 0 310px; border-top: 4px solid var(--olivo); }',
        '.resultado { flex: 1; min-width: 0; overflow-x: auto;',
        '             border-top: 4px solid var(--marron); }',
        'label { display: block; margin: 14px 0 5px; font-size: 13px;',
        '        font-weight: 600; color: var(--marron-oscuro); }',
        'select, input[type=text] { width: 100%; padding: 9px 11px;',
        '  border: 1px solid var(--borde-fuerte); border-radius: 8px;',
        '  background: #fffdf8; color: var(--texto); font-size: 14px; }',
        'select:focus, input[type=text]:focus {',
        '  outline: 3px solid rgba(95, 111, 58, 0.22);',
        '  border-color: var(--olivo); }',
        '.ayuda { font-size: 11px; line-height: 1.5; color: var(--texto-suave); }',
        '.boton { margin-top: 14px; width: 100%; padding: 11px; border: 0;',
        '  border-radius: 8px; background: var(--olivo); color: #fffdf7;',
        '  font-size: 14px; font-weight: 600; cursor: pointer;',
        '  box-shadow: 0 2px 0 var(--olivo-oscuro);',
        '  transition: background 0.18s ease, transform 0.18s ease; }',
        '.boton:hover { background: var(--olivo-oscuro); transform: translateY(-1px); }',
        '.boton:focus-visible { outline: 3px solid rgba(95, 111, 58, 0.35);',
        '  outline-offset: 2px; }',
        'h2 { margin: 0 0 14px; font-size: 19px; color: var(--marron-oscuro);',
        '     font-family: Georgia, "Times New Roman", serif; }',
        '.seccion h2 { border-bottom: 2px solid var(--crema-media); padding-bottom: 10px; }',
        '.tabla { border-collapse: collapse; width: 100%; font-size: 14px; }',
        '.tabla th, .tabla td { border: 1px solid var(--borde);',
        '  padding: 8px 10px; text-align: left; }',
        '.tabla th { background: var(--crema-media); color: var(--marron-oscuro);',
        '  font-weight: 600; }',
        '.tabla tbody tr:nth-child(even) { background: #fbf8ef; }',
        '.destacado { font-size: 16px; font-weight: 600; color: var(--marron); }',
        '.ok { color: var(--olivo-oscuro); font-weight: 600; }',
        '.razones li, .alertas li { margin: 6px 0; }',
        '.aviso { padding: 14px 16px; border-radius: 8px; border-left: 4px solid; }',
        '.aviso.info { background: #eef1e2; border-color: var(--olivo-suave); }',
        '.aviso.error { background: #f5e6e0; border-color: #9c5546; }',
        '.aviso.aviso { background: #f4ead2; border-color: var(--marron-suave); }',
        '.alertas li.aviso { color: #755126; }',
        '.alertas li.alerta { color: #8c3d32; font-weight: 600; }',
        'footer { margin-top: 24px; padding-top: 16px;',
        '         border-top: 1px solid var(--borde); font-size: 12px;',
        '         color: var(--texto-suave); text-align: center; }',
        '@media (max-width: 700px) { .layout { flex-direction: column; }',
        '  .panel { width: 100%; flex: auto; } }'
    ],
    atomic_list_concat(Lineas, '\n', Estilo).
