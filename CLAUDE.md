# JuliaDo — instrucciones para Claude Code

## Qué es este proyecto
Web de autoformación en Quarto: *JuliaDo — Aprende Julia haciendo*, programación y
computación científica con Julia. Responsable único: Rafael Castro Triguero
(GitHub `me1catrr`). Se publica en https://me1catrr.github.io/juliado/.

Tres niveles en la raíz: `j1-esencial/` (J1.1–J1.8), `j2-datos/` (J2.1–J2.8) y
`j3-computacion/` (J3.1–J3.9).

Es un proyecto independiente: las páginas hablan solo de JuliaDo y no enlazan ni remiten
a otros cursos o sitios del autor (Resonancia, matematicado…). Si una unidad necesita
teoría, se resume en la propia unidad o se cita bibliografía.
Excepciones aprobadas por el autor (11-12-2026):
- El pie «Familia Do» de la portada puede enlazar a ClaudeDo y ToolsDo.
- El Laboratorio puede nombrar proyectos públicos de investigación del autor.
Nunca se publican rutas, código, datos ni resultados privados de esos proyectos.

## Trabajo en varios equipos
El responsable trabaja en varios Mac (despacho, portátil, casa). GitHub es la fuente de verdad
de `main`; cada equipo tiene su clon en `~/Proyectos/juliado`.
- **Al empezar.** El hook `SessionStart` (`.claude/hooks/comprobar-sincronizacion.sh`) hace
  `git fetch` e informa. Si la copia va por detrás, tiene commits sin subir o cambios sin
  commit, díselo al usuario antes de editar nada y propón cómo resolverlo.
- **Memoria.** Lo que haya que recordar del proyecto se escribe en `_plan/ESTADO.md`, no en la
  memoria automática de Claude, que es local de cada equipo.
- **Al cerrar.** Actualiza `_plan/ESTADO.md`, propón el commit y recuerda que, antes de
  cambiar de equipo, hace falta el push (que sigue requiriendo petición explícita).
- **Satélite en iCloud.** Lo que Git no lleva pero debe estar en todos los equipos vive en
  `iCloud Drive/Claude/juliado/` y se enlaza desde aquí: `docs/` (apuntes de consulta) y
  `_bandeja.md` (ideas apuntadas desde el iPhone o el iPad). Al empezar una sesión, si
  `_bandeja.md` tiene entradas, resúmelas y propón dónde llevarlas (`_plan/ESTADO.md`,
  `temario.yml`…); vacía solo las que el usuario dé por tramitadas.
- **Lo que no sale de su equipo.** `datos/privados/` no va a iCloud ni a GitHub; `_capturas/`
  se regenera con las pruebas.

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
- Tipografía: la del sistema para el texto; JuliaMono (`recursos/fuentes/`, OFL 1.1) solo
  para código, REPL y resultados (`--codigo-fuente` en `styles.css`).
- La portada «Hoy» (`index.qmd`, `.portada-hoy`) cabe en una pantalla y se autoajusta a la
  ventana (`--ajuste` y `.hoy-compacta`, script al final de `index.qmd`): tarjeta de la
  sesión con su objetivo y su bloque «Empieza aquí», la primera semana, «Resolver una
  necesidad», `.hoy-al-dia` y `.hoy-pie`. Las salidas de «Empieza aquí» son reales: compruébalas si
  cambian los datos. La Biblioteca (índice de unidades) está en `aprender.qmd`.
- Sesiones y Laboratorio en pantallas intermedias (768–1279 px): sin columna de margen, el
  cuerpo ocupa el ancho y las referencias pasan al texto (`styles.css`).
- Modo claro y oscuro: `marca.scss` y `marca-oscuro.scss`; en `styles.css` el modo oscuro
  (`body.quarto-dark`) solo cambia variables.
- Sesiones (15–30 min, Comprender · Ejecutar · Experimentar · Verificar):
  `<unidad>/sesiones/<slug>.qmd`, declaradas en `temario.yml` (`sesiones:`) y en
  `JuliaDo.SESIONES`, en el mismo orden (lo comprueba `generar_estructura.jl --comprobar`).
  Cada sesión nace de una píldora y lleva **su mismo identificador** (la sesión de la píldora
  J3.8.4 es J3.8.4). Se escriben conforme avanza el aprendizaje, no por adelantado; el pie
  `.siguiente` las encadena en el orden del temario. `mapa.qmd` lee `temario.yml` y las
  píldoras al compilar y marca cuáles tienen sesión.
- Progreso: `hecho`, `comprendida`, `hoy`, `progreso` y `deshacer` (`JuliaDo.jl/src/progreso.jl`):
  un fichero de eventos por equipo en `iCloud Drive/Claude/juliado/progreso/`, nunca en el
  repositorio; tolera copias en conflicto, ficheros dañados y ficheros aún sin descargar. En la
  web, `recursos/js/progreso.js` (claves `juliado:v1:…`, insertado por `scripts/progreso.lua`)
  es solo una comodidad de cada navegador. Sin servidores, bases de datos ni dependencias.
- Copia de seguridad: `sh scripts/copia.sh` (repositorio con `git bundle` y registro de
  progreso, verificados, en `iCloud Drive/Claude/juliado/copias/<fecha>/`; conserva 10).
- «¿Cómo hago…?» (`necesidades.qmd`): recetas **independientes** (cada bloque carga sus
  paquetes y datos) con Problema, código, Resultado esperado, Por qué, Limitaciones,
  referencia y enlace; añadidas solo cuando aparece un problema real. El buscador
  (`recursos/js/necesidad.js`, compartido con la portada) admite raíces y sinónimos.
- Laboratorio (`laboratorio/`): ejemplos autocontenidos que reproducen un patrón de los
  códigos de investigación con datos sintéticos y terminan en una verificación numérica.
  No es un motor de análisis ni duplica los de los proyectos de investigación.
- «Julia al día» (`al-dia/novedades.yml`): cada ficha con fecha, autoría, fuente primaria,
  utilidad y `nivel` (anunciado · documentado · ejecutado · verificado). Los paquetes se
  prueban en un entorno aparte, nunca en el del curso. Claude prepara las fichas al revisar.
- `recursos/js/navbar-activo.html` marca en la barra superior la sección de la página
  («Aprender» en niveles, unidades y sesiones).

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

## Comandos útiles
- Vista previa: `quarto preview`
- Compilar una página: `quarto render j3-computacion/j3-8-senales/index.qmd`
- Julia del proyecto: `julia --project=.`
- Estructura: `julia --project=. scripts/generar_estructura.jl [--comprobar]`
