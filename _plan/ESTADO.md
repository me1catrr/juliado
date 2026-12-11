# Estado de la vía J (Julia para ingeniería)

Última actualización: 2026-12-11 (prototipo de la fase 1 del rediseño, sin commit). Las secciones posteriores a
«Puesta al día» son del 26-10-2026: contrástalas con `git log` antes de fiarte de ellas.

## Rediseño, fase 1 (11-12-2026, rama local `claude/project-thread-fhd5g1`, sin commit)
Prototipo aprobado en el Proyecto JuliaDo: «más aprendizaje y menos gestión del aprendizaje».
- **Navegación:** Hoy · Aprender · Laboratorio · Julia al día · Mi progreso. La portada
  `index.qmd` es «Hoy» (siguiente sesión según el registro, Etapa 1, «Resolver una necesidad»
  sobre `search.json`, novedades); el índice de unidades pasó a `aprender.qmd` (Biblioteca).
- **Sesiones de 30 min** (`<unidad>/sesiones/`, en `temario.yml` → `sesiones:`): J1.5.1
  Dimensiones de una señal EEG, J2.2.1 Una semana de actigrafía, J3.8.4 El espectro de un EEG.
  Fases Comprender 5 · Ejecutar 10 · Experimentar 10 · Verificar 5. `estado: borrador`.
- **Datos sintéticos:** `datos/sinteticos/eeg-10-20/` (BrainVision, 31 canales, 500 Hz,
  convención habitual en EEG) y `actigrafia-7d/` (ENMO/MAD en mg, epochs de 60 s).
  Generadores en `scripts/datos/`. Ningún dato real.
- **JuliaDo.jl 0.10.0:** `leer_brainvision` (muestras × canales, µV) con 15 pruebas.
- **Registro mínimo:** `recursos/js/progreso.js` (claves `juliado:v1:sesion:<id>`), botones
  «Marcar como estudiada» / «La he comprendido». Ejercicios migrados a `juliado:v1:ej:`.
- **Julia al día:** `al-dia/novedades.yml` (5 fichas fechadas con fuente; cifras de Julia 1.13
  sin medir aún) y la categoría «Paquete por descubrir», sin contenido todavía.
- **Estética:** modo claro y oscuro (`marca-oscuro.scss`), tokens en `styles.css`, iPad.
  Fuentes Source Sans 3 y JuliaMono declaradas con respaldo del sistema; no se han descargado.
- `temario.yml`: J1.2–J1.8 declaran ya su `requiere` (coincide con las unidades).
- **Familia Do (aprobado por el autor el 11-12-2026):** el pie enlaza a ClaudeDo y ToolsDo;
  CLAUDE.md recoge la excepción (y proyectos públicos en el Laboratorio; nunca nada privado).
- **Antes de publicar:** revisión conjunta del prototipo (portada y tres sesiones) a partir
  de capturas. No se desarrollan más sesiones ni infraestructura hasta validarlo.
- **Revisión 2 (11-12-2026):**
  - Progreso común, con dos estados: **estudiada** (`hecho("J1.5.1")`) y **comprendida**
    (`comprendida("J1.5.1")`, superado su Verificar). `hoy()`, `progreso()` y `deshacer(id)`
    consultan y corrigen. Un fichero de eventos por equipo, solo añadir, en
    `iCloud Drive/Claude/juliado/progreso/`; el estado se reconstruye de todos ellos y las
    copias en conflicto de iCloud se fusionan. Identificador de equipo en `~/.juliado/equipo`
    (`JULIADO_EQUIPO` lo cambia). Probado con tres equipos simulados. La web publicada no
    puede leer iCloud: su registro en el navegador es solo una comodidad.
  - «¿Cómo hago…?» (`necesidades.qmd`): 8 recetas ejecutadas; entrada nueva en la barra y
    búsqueda de la portada que las antepone.
  - Portada de una sola pantalla que se autoajusta en vivo a la ventana (escala `--ajuste`
    0,72–1,5; en ventanas muy bajas, modo `.hoy-compacta` sin lo secundario). Comprobada de
    1366×600 a 2560×1440 y en iPad en las dos orientaciones; solo el móvil estrecho se desplaza.
  - Tipografía del sistema para el texto; JuliaMono 0.63.2 (OFL) alojada en
    `recursos/fuentes/` solo para código, REPL y resultados (subconjunto latino de 27 kB; el
    completo solo si hace falta).
  - Recetas con «Verifica», referencia y formato para añadir nuevas (solo ante problemas reales).
  - Julia al día contrastado con NEWS.md y el CHANGELOG de Pkg (campo `contraste`), con la
    línea de descubrimientos (primera: Unfold.jl).
  - Capturas en `_capturas/revision-2/` y en `iCloud Drive/Claude/juliado/capturas/`.
  - Pendiente: autorización expresa del autor para el push a `main`.

## Puesta al día (10-12-2026)
Hecho desde el 26-10-2026, según el historial de Git:
- **Sitio autónomo (2 y 3-11):** la vía J se separó de Resonancia como sitio Quarto propio;
  el paquete `Resonancia.jl` pasó a llamarse `JuliaDo.jl` (ahora en 0.9.0); nuevo diseño
  visual, portada sin itinerarios y colofón de créditos de Claude Code.
- **J3.6 (EDO)** existe y `OrdinaryDiffEq` ya está en `Project.toml`: lo que más abajo figura
  como pendiente de J3.6 está superado. Todas las unidades de J3 siguen en `estado: borrador`.
- **J4 no forma parte de JuliaDo** (decisión del autor, 10-12-2026). Se retiró de `main` el
  5-12-2026 y no se contempla en este proyecto.
- **Trabajo en varios equipos (10-12-2026):** hook de sincronización al empezar, satélite en
  `iCloud Drive/Claude/juliado/` (`docs/` y `_bandeja.md`) y rutina de cierre; ver CLAUDE.md.

Siguiente paso propuesto: revisar este documento contra el estado real de cada unidad y
decidir la ruta hacia `estado: revisado`.

## Formato adoptado
Unidades de 60, 90 o 120 min (plantilla de `CLAUDE.md`): objetivos, teoría en 4–5 píldoras, práctica
guiada con pestañas Julia/Python, «Pídeselo a Claude» con *Verifica*, ejercicios y «La doy por superada si…».
Cada unidad: `index.qmd`, `slides.qmd`, `fig/*.tex` y `.svg`, `python/` con su prueba y `_freeze/`.

## Avance
| Nivel | Estado |
|---|---|
| J1 (J1.1–J1.8) | redactado, `estado: borrador` |
| J2 | redactadas J2.1–J2.8 (J2.8 sin MLJ: modelos propios en `JuliaDo.jl`) |
| J3 | redactadas J3.1–J3.5, J3.7, J3.8 y J3.9; **pendiente J3.6 (EDO, requiere `OrdinaryDiffEq`)** |

Todas con diapositivas, figuras TikZ, `_freeze/`, cuadro de historia con fuente, errores frecuentes y lecturas citadas
(J2 con espejo Python probado). `JuliaDo.jl` está en 0.6.0 (clasificación, raíces, viga, sensibilidades, optimización y grafos).

## Orden previsto
J1 → J3.8, J3.3, J3.1–J3.2 → J2 → resto de J3.

## Decisiones tomadas
- Pluto, Plots.jl, Revise y Unitful se mencionan, pero **no están en el entorno del curso**;
  sus bloques de código no se ejecutan.
- Entorno ampliado (2026-10-26, con aprobación): `FFTW` y `DSP` (J3.8). `JuliaDo` 0.4.0 alineado en el Manifest.
- El tipo `Registro` vive en J1.8; se moverá a `JuliaDo.jl` (con docstring y test) cuando lo usen otras páginas.
- Datos de los ejemplos: `datos/sinteticos/edificio-3-plantas` y `datos/sinteticos/curso-claude`.
- Convención de registro multicanal: matriz `N × c` (muestras × canales).

## Pendiente de decidir o revisar
- **MLJ (J2.8) — resuelto sin MLJ (2026-10-27):** `Pkg.add(["MLJ", "MLJDecisionTreeInterface", "DecisionTree", "MLJLinearModels", "NearestNeighborModels"])`
  **degrada** `CSV` 1.1.0 → 0.10.17 y `Parsers` 3.0.0 → 2.8.8 (retira `DataStrings` y `Durations`). No se aplicó.
  Decisión: J2.8 con k-NN, LDA y regresión logística propios; la unidad lo explica y dice qué cambiaría con MLJ.
- Falta añadir al entorno, para J3.6: `OrdinaryDiffEq` (decisión de 2026-10-27, en lugar de `DifferentialEquations`). Antes de `Pkg.add`, comprobar la versión que resuelve y que no degrada `CSV`/`Parsers`.
- J2 y el resto de J3 necesitarán paquetes que no están en `Project.toml` (Distributions, HypothesisTests, GLM, MLJ,
  Roots, Optim, DifferentialEquations, BenchmarkTools…). Ampliar el entorno solo con aprobación.
- Simulaciones interactivas (OJS) en J1: no incluidas; valorar en J2.4 y J3.
- La publicación en GitHub Pages solo se lanza con push a `main` (`.github/workflows/publish.yml`), no con la rama de trabajo.
- En el sandbox, `uv run` necesita `UV_CACHE_DIR` en un directorio temporal y `--offline`.
