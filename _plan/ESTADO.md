# Estado de la vía J (Julia para ingeniería)

Última actualización: 2026-12-11 (renovación completada y publicada en `main`). Las secciones
posteriores a «Puesta al día» son del 26-10-2026: contrástalas con `git log` antes de fiarte.

## Renovación de 2026-12 (cerrada el 11-12-2026)
Filosofía: comprende, ejecuta, experimenta y verifica; más aprendizaje y menos gestión.
- **Seis secciones:** Hoy · Aprender (Biblioteca de 25 unidades y 125 píldoras + `mapa.qmd`)
  · ¿Cómo hago…? · Laboratorio · Julia al día · Mi progreso.
- **Primera semana (7 sesiones):** J1.1.3 Del REPL al script · J1.2.2 Project.toml y
  Manifest.toml · J1.5.1 Dimensiones de una señal EEG · J1.8.1 Un tipo para tu registro de EEG
  · J2.2.1 Una semana de actigrafía · J3.2.3 Pruebas que vigilan tu análisis · J3.8.4 El
  espectro de un EEG. Identificador de sesión = el de su píldora (J3.8.1 pasó a J3.8.4).
  Las siguientes sesiones se escriben conforme avance el aprendizaje.
- **Datos sintéticos:** `datos/sinteticos/eeg-10-20/` (BrainVision, 31 canales, 500 Hz) y
  `actigrafia-7d/` (ENMO/MAD en mg, epochs de 60 s), con generadores en `scripts/datos/`.
- **JuliaDo.jl:** `leer_brainvision` y el registro de progreso (`hecho`, `comprendida`, `hoy`,
  `progreso`, `deshacer`): un fichero de eventos por equipo en iCloud, tolerante a copias en
  conflicto, ficheros dañados y sin descargar (29 pruebas). Copia verificable con
  `sh scripts/copia.sh`.
- **Recetas:** 8, independientes, con resultado esperado, explicación, limitaciones y enlace;
  buscador con raíces y sinónimos compartido con la portada.
- **Laboratorio:** red de 50 Hz en todos los canales; del CSV al perfil circadiano (L5/M10).
- **Julia al día:** 9 fichas con autoría y nivel (anunciado · documentado · ejecutado ·
  verificado); DimensionalData.jl y OhMyThreads.jl ejecutados en un entorno aparte.
- **Estética:** tipografía del sistema y JuliaMono 0.63.2 (OFL) para el código; portada de una
  pantalla equilibrada; sesiones más anchas de 768 a 1279 px; modo oscuro revisado.
- **Pendiente, sin urgencia:** pasar las sesiones de `borrador` a `revisado` cuando se usen;
  escribir la siguiente sesión cuando el autor termine la primera semana; revisar fichas de
  Julia al día en cada revisión del proyecto.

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
