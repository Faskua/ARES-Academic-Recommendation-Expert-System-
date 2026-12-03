%% ARES - Catalogo de optativas (simulado y plausible)
%%
%% Las optativas NO son el listado oficial de FaMAF: se construyeron como
%% un catalogo coherente con las areas del plan. Ver Roadmap.md, seccion 10.
%%
%% optativa(Codigo, Nombre, Area, Dificultad, Oferta, Prerrequisitos)
%%   Oferta: i | ii (cuatrimestre en que se dicta)
%%   Prerrequisitos: codigos de materias del plan o de otras optativas
%%
%% El catalogo tiene 27 optativas. Con una por periodo, las 9 materias
%% optativas del plan se reparten entre 1-2 y 5-2. Las optativas tempranas
%% y las relajadas permiten que todos los periodos tengan candidatas:
%%
%%   1-2: SW-04, DAT-04, TEO-04
%%   2-1: TEC-02, SIS-04, INV-04
%%   2-2: SIS-05, MAT-04, SW-05
%%   3-1: IA-03, SW-03, ...
%%   3-2: INV-02, TEO-03, ...
%%   4-1: SW-01, INV-01, INV-03, ...
%%   4-2: SW-02, TEO-02, IA-05, ...
%%   5-1: IA-01, IA-03, SIS-01, TEO-01, ...
%%   5-2: IA-02, SIS-02, SIS-03, SIS-07, ...

:- module(optativas, [
    optativa/6,
    es_optativa/1,
    area_optativa/2,
    dificultad_optativa/2,
    oferta/2,
    prerrequisito_optativa/2,
    cadena/2,
    creditos_optativa/1
]).

:- use_module(library(lists)).

%% ---------------------------------------------------------------------------
%% IA y Datos
%% ---------------------------------------------------------------------------
optativa('IA-01', 'Aprendizaje Automático', ia, 4, i, [ia, prob]).
optativa('IA-02', 'Aprendizaje Profundo', ia, 5, ii, [ia, 'IA-01']).
%% Relajada: antes [bd, prob]; ahora alcanza con Probabilidad.
optativa('IA-03', 'Minería de Datos', ia, 3, i, [prob]).
optativa('IA-05', 'Aprendizaje Profundo Aplicado', ia, 4, ii, [ia]).
optativa('DAT-04', 'Datos y Sociedad', datos, 1, ii, [intro_alg]).

%% ---------------------------------------------------------------------------
%% Sistemas, Redes y Seguridad
%% ---------------------------------------------------------------------------
optativa('SIS-01', 'Sistemas Distribuidos', sistemas, 4, i, [so, redes]).
optativa('SIS-02', 'Computación en la Nube', sistemas, 3, ii, [redes, 'SIS-01']).
optativa('SIS-03', 'Seguridad Informática', sistemas, 3, ii, [so, redes]).
optativa('SIS-04', 'Introducción a los Sistemas', sistemas, 2, i, [alg_lineal]).
optativa('SIS-05', 'Administración de Sistemas', sistemas, 3, ii, [org]).
optativa('SIS-07', 'Computación Distribuida', sistemas, 4, ii, [arq, redes]).

%% ---------------------------------------------------------------------------
%% Ingenieria de Software
%% ---------------------------------------------------------------------------
optativa('SW-01', 'Arquitectura de Software', software, 3, i, [is1]).
optativa('SW-02', 'Testing y Calidad', software, 2, ii, [is1]).
%% Relajada: antes [bd, is1]; ahora alcanza con AED II.
optativa('SW-03', 'Desarrollo Web', software, 2, i, [aed2]).
optativa('SW-04', 'Introducción al Desarrollo de Software', software, 2, ii,
         [intro_alg, md1]).
optativa('SW-05', 'Gestión de Proyectos', software, 2, ii, [aed2]).

%% ---------------------------------------------------------------------------
%% Teoria y Verificacion
%% ---------------------------------------------------------------------------
optativa('TEO-01', 'Verificación Formal', teoria, 5, i, [logica, lfc]).
optativa('TEO-02', 'Criptografía', teoria, 4, ii, [md2, prob]).
%% Relajada: antes [lfc]; ahora alcanza con Matemática Discreta II.
optativa('TEO-03', 'Teoría de la Computación Avanzada', teoria, 5, ii, [md2]).
optativa('TEO-04', 'Lógica y Argumentación', teoria, 1, ii, [md1]).
optativa('TEO-05', 'Sistemas Formales', teoria, 4, i, [logica, lfc]).

%% ---------------------------------------------------------------------------
%% Computacion Cientifica e Investigacion
%% ---------------------------------------------------------------------------
optativa('INV-01', 'Computación Gráfica', cientifica, 4, i, [alg_lineal, aed2]).
%% Relajada: antes [ia, prob]; ahora alcanza con Probabilidad.
optativa('INV-02', 'Bioinformática', cientifica, 4, ii, [prob]).
%% Relajada: antes [is1, lfc]; ahora alcanza con Ingeniería del Software I.
optativa('INV-03', 'Introducción a la Investigación', cientifica, 2, i, [is1]).
optativa('INV-04', 'Métodos Numéricos Aplicados', cientifica, 3, i, [calc2]).

%% ---------------------------------------------------------------------------
%% Programacion y Matematica aplicada
%% ---------------------------------------------------------------------------
optativa('TEC-02', 'Algoritmos Avanzados', programacion, 3, i, [aed1]).
optativa('MAT-04', 'Matemática Aplicada', matematica, 3, ii, [anum]).

%% Todas las optativas del catalogo otorgan la misma cantidad de creditos.
creditos_optativa(10).

%% ---------------------------------------------------------------------------
%% Derivados
%% ---------------------------------------------------------------------------
es_optativa(Cod) :-
    optativa(Cod, _, _, _, _, _).

area_optativa(Cod, Area) :-
    optativa(Cod, _, Area, _, _, _).

dificultad_optativa(Cod, Nivel) :-
    optativa(Cod, _, _, Nivel, _, _).

oferta(Cod, Cuatrimestre) :-
    optativa(Cod, _, _, _, Cuatrimestre, _).

prerrequisito_optativa(Optativa, Requisito) :-
    optativa(Optativa, _, _, _, _, Requisitos),
    member(Requisito, Requisitos).

%% Una cadena es una optativa que requiere otra optativa.
cadena(Previa, Posterior) :-
    prerrequisito_optativa(Posterior, Previa).
