# JuliaDo — instrucciones para Claude Code

## Qué es este proyecto
Web de autoformación en Quarto: *JuliaDo — Aprende Julia haciendo*, programación y
computación científica con Julia. Responsable único: Rafael Castro Triguero
(GitHub `me1catrr`). Se publica en https://me1catrr.github.io/juliado/.

Tres niveles en la raíz: `j1-esencial/` (J1.1–J1.8), `j2-datos/` (J2.1–J2.8) y
`j3-computacion/` (J3.1–J3.9). Un cuarto, `j4-neuromind/` (J4.1 en adelante), tiene
reglas propias: véase «Nivel J4» al final.

Es un proyecto independiente: las páginas hablan solo de JuliaDo y no enlazan ni remiten
a otros cursos o sitios del autor (Resonancia, matematicado, ClaudeDo). Si una unidad
necesita teoría, se resume en la propia unidad o se cita bibliografía.

## Fuente de verdad
`temario.yml` define identificadores, títulos, carpetas, prerrequisitos, perfiles y
duraciones. No inventes unidades ni identificadores. Si algo falta o cambia, propón
primero el cambio en `temario.yml` y espera aprobación.

## Convenciones de contenido
- Español de España. Término técnico inglés entre paréntesis la primera vez.
- Unidades SI. Notación: f (Hz), ω (rad/s), ζ (amortiguamiento), M, C, K.
- Julia primero. Pestaña Python paralela solo en unidades con `python: true`.
- Toda página que ejecute Julia lleva `engine: julia` en su cabecera.
  Nunca uses Jupyter ni IJulia.
- El código Python de las pestañas no se ejecuta en la web: su versión
  probada vive en la carpeta `python/` de la unidad, con test pytest.
- Figuras con CairoMakie y el tema de `recursos/_tema.jl`. Datos aleatorios siempre con semilla fija.
- No reproduzcas texto de libros ni de fuentes con copyright: redacta con
  palabras propias y cita con `recursos/bibliografia.bib`.

## Plantilla de unidad (orden fijo de secciones)
1. Objetivos y prerrequisitos
2. Teoría breve
3. Práctica guiada (pestañas Julia/Python cuando proceda)
4. «Pídeselo a Claude»: `.callout-tip` con el prompt y un apartado *Verifica*
5. Ejercicios
6. «La doy por superada si…»
Diapositivas: `slides.qmd` (reveal.js) en la misma carpeta de la unidad.

## Metadatos obligatorios en la cabecera de cada unidad
`id`, `title`, `via: J`, `nivel`, `requiere`, `perfil`, `estado` (borrador | revisado |
publicado) y `verificado` (versión de Julia con la que se comprobó).

## Código y entornos
- Un único entorno Julia en la raíz (`Project.toml` + `Manifest.toml`).
- `JuliaDo.jl/` es el paquete local del curso, incorporado con `Pkg.develop` por ruta.
  Toda función que se reutiliza en varias páginas vive allí, con docstring y test
  (`julia --project=. JuliaDo.jl/test/runtests.jl`). No copies funciones entre páginas.
- Python: entorno gestionado con `uv` (`pyproject.toml`). No uses conda.
- `_freeze/`: toda página con código Julia se commitea junto con su `_freeze/`. Tras
  editarla, `quarto render <fichero>` y, en el mismo commit, la página y los ficheros
  que cambien en `_freeze/`. La publicación en GitHub Actions no tiene Julia y lee
  `_freeze/`. No ignores `_freeze/` en `.gitignore`.

## Estilos
- `marca.scss`: variables del tema (verde `#166136`, barra superior clara, colores de
  los callouts). `styles.css`: tokens CSS (`--sitio-acento…`, `--julia-…`) y componentes;
  se carga después del tema, así que los tokens se definen ahí y no en `marca.scss`.
- Colores oficiales de Julia (verde, morado, rojo, azul) solo como acentos de bordes,
  filetes y puntos; si llevan texto, sus variantes `--julia-…-texto` (≥ 4,5:1).
  J1 verde, J2 morado, J3 rojo. Código Julia con filete morado; resultados con rótulo
  «Resultado».
- La portada (`index.qmd`) usa `.acciones`, `.niveles`/`.nivel`, `.piezas`
  y `.creditos`; sus estilos se activan con `body:has(.niveles)`. Las cifras de las
  tarjetas (unidades, horas, ejercicios) salen de `temario.yml` y de las unidades: se
  actualizan a mano si cambian.
- `recursos/js/navbar-activo.html` marca en la barra superior el nivel de la página
  (Quarto marcaba siempre «Inicio»).

## Figuras, cajas y bibliografía
- **Reparto de figuras.** TikZ para esquemas y diagramas; Makie u OJS para datos y
  simulaciones. Nada de capturas de páginas como sustituto del texto.
- **TikZ.** Fuente `fig/nombre.tex` (`\documentclass[tikz,border=4pt]{standalone}` y
  `\usepackage{juliado}`). Se compila con `julia --project=. scripts/compilar_tikz.jl`
  y se commitean el `.tex` y el `.svg`. `--comprobar` detecta SVG ausentes o desactualizados.
- **Figuras en la página.** Pie, `{#fig-…}` y `fig-alt` obligatorios. El color nunca es la única señal.
- **Cajas** (`styles.css`): `{#def-…}`, `{#thm-…}`/`{#prp-…}`, `{#exm-…}`, demostración
  plegable, `.idea-clave`, `.callout-warning`, `.caso-real`, `.curiosidad`, `.reto`,
  `.historia` y `.noticia` (solo hechos comprobados con fuente enlazada).
- **Bibliografía.** Una sola fuente, `recursos/bibliografia.bib`, con `keywords` y `verificado`. Las páginas que citan llevan
  `citation-location: margin`. El informe `recursos/_bibliografia.qmd` (no se publica) se
  regenera con `julia --project=. scripts/generar_bibliografia.jl` (`--comprobar` para verificar).
- **Portada de cada unidad.** `fig/portada.tex` (TikZ) y `![](fig/portada.svg){.portada fig-alt="…"}`.
- **Licencias.** Contenido CC BY-SA 4.0; código MIT.

## Ejercicios intercalados
`::: {.ejercicio tipo="…" id="…" respuesta="…" tol="1%" unidad="…"}` con hijos `.pista`,
`.solucion`, `.opciones`, `.retro`, `.rubrica` y `.criterios`. Tipos: `vf`, `opcion`,
`numerico`, `abierta`, `programacion`, `investigacion` y `encuesta`. Los activan
`scripts/ejercicios.lua` y `recursos/js/ejercicios.js`; todo ocurre en el navegador y se
guarda en `localStorage`. Toda respuesta numérica se comprueba antes en Julia. Pruebas:
`deno test --no-check --allow-read recursos/js/`.

## Datos
- `datos/sinteticos/`: en git, públicos, con su ficha `.meta.toml`. Se regeneran con
  `scripts/datos/generar_edificio.jl` y `scripts/datos/generar_casos.jl`.
- `datos/privados/`: NUNCA lo leas, listes, copies ni menciones su contenido.

## Apuntes de consulta (solo locales)
`docs/` (ignorada por Git) puede guardar PDF de consulta. Consulta solo los necesarios
cuando el usuario lo pida; cita título y página; no enlaces ni copies los PDF.
`scripts/no_publicar_docs.ts` comprueba tras el render que `docs/` no llegue a la web.

## Forma de trabajar
- Antes de cambios que afecten a varios ficheros, presenta un plan y espera aprobación.
- Tras editar una página, compruébala con `quarto render <fichero>`.
- Nunca ejecutes `git push`, `quarto publish`, `gh repo create` ni cambies
  la configuración de GitHub sin petición explícita.
- Commits pequeños, mensaje en español en imperativo: «Añade unidad J3.10».
- Créditos de IA: al cerrar una revisión de la web hecha con Claude Code, actualiza
  `_variables.yml` (`revision.fecha` y `revision.claude-code`) en el mismo commit.
  La versión es la de la sesión (`/status`), que en la extensión de VS Code puede no
  coincidir con `claude --version`. `creacion` no se toca. Lo muestra el colofón de la portada.

## Nivel J4 (`j4-neuromind/`)
Itinerario personal del autor para dominar Julia y el procesamiento de EEG recorriendo,
en el orden de procedencia de los datos, el motor de NeuroMIND (`../NeuroMIND/motor`,
solo lectura). Es la única excepción a dos reglas generales: nombra un proyecto externo
(NeuroMIND) y tiene su propio entorno (`j4-neuromind/Project.toml` + `Manifest.toml`, con
el motor por ruta y sus mismas versiones). El resto de convenciones se mantiene.

- **Solo sintéticos en público.** Páginas, `_freeze/` y figuras de J4 se calculan sobre
  `datos/sinteticos/mindem-mini/`. Nunca códigos de sujetos reales, fechas de registro ni
  rutas del equipo: en los ejemplos, `sub-XX`. Las salidas no imprimen rutas: usa `ver` y
  `fuente` de `j4-neuromind/_comun.jl`. Lo vigila `scripts/guardia_j4.ts` (post-render).
- **Datos reales.** Cada unidad trae un `real.jl` genérico que el autor lanza por su
  cuenta y que escribe fuera de JuliaDo. Claude no lo ejecuta sobre registros reales ni
  abre `../NeuroMIND/datos` o `../NeuroMIND/resultados`.
- **Claude es tutor.** Pistas antes que soluciones. Lo que el autor debe programar va
  como esqueleto en `practica/` con tests contra un oráculo independiente; no se
  commitea la solución. El motor no se da por correcto: una discrepancia se anota.
- **Ficheros solo del autor.** `j4-neuromind/progreso.csv` y los `cuaderno.qmd` de cada
  unidad: Claude no los edita (salvo crearlos vacíos) y ningún guion los sobrescribe.
  «Preparada» (existe la página) y «estudiada» (lo decide el autor) son estados distintos.
- **De una en una.** `temario.yml` lista solo las unidades preparadas; el itinerario
  completo, la unidad y la relevancia de cada rutina están en `j4-neuromind/_mapa.toml`.
  No se prepara la siguiente hasta que el autor dé por estudiada la anterior.
- **Árbol.** `julia --project=. scripts/arbol_j4.jl [--comprobar]` genera
  `j4-neuromind/arbol.json` por análisis estático. Es una de cuatro evidencias (estática,
  despacho, cobertura de líneas, traza): no las confundas ni las presentes como una.
- **Sello.** Cada unidad lleva `motor:` (commit) y `sello:` en la cabecera, además de los
  metadatos habituales. `julia --project=. scripts/sello_j4.jl --comprobar | --actualizar`;
  si cambia, hay que volver a renderizar la unidad.
- **Plantilla.** Las seis secciones de siempre, con fichas `.practica` (dónde, qué abrir,
  orden, qué hace, qué debe salir, errores probables, «puedes seguir si…»), cajas
  `.prediccion` antes de cada resultado y un bloque `.tu-turno`. Dentro de una ficha no se
  sangran bloques de código (el motor de Julia de Quarto se saltaría las celdas siguientes).
- **Web.** La portada del nivel y `arbol.qmd` se dibujan con `recursos/js/j4-arbol.js`
  (sin dependencias; pruebas en `recursos/js/j4-arbol.test.mjs`).
- **Render.** `quarto render j4-neuromind/j4-1-metodo/index.qmd` (usa el entorno de J4
  porque es el `Project.toml` más cercano).

## Comandos útiles
- Vista previa: `quarto preview`
- Compilar una página: `quarto render j3-computacion/j3-8-senales/index.qmd`
- Julia del proyecto: `julia --project=.`
- Estructura: `julia --project=. scripts/generar_estructura.jl [--comprobar]`
