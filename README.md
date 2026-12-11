<p align="center">
  <img src="recursos/identidad/fig/banner.svg" alt="JuliaDo: aprende Julia haciendo. Computación científica." width="760">
</p>

# JuliaDo

**Aprende Julia haciendo.**

JuliaDo es una web independiente de autoformación en programación y computación científica con
[Julia](https://julialang.org/). Su filosofía: **comprende, ejecuta, experimenta y verifica**;
más aprendizaje y menos gestión del aprendizaje. Los ejemplos son problemas científicos reales
reproducidos con datos sintéticos: EEG, actigrafía, procesamiento de señales, estadística,
métodos numéricos y dinámica estructural.

Web: <https://me1catrr.github.io/juliado/>

## Secciones

| Sección | Qué es | Dónde |
|---|---|---|
| **Hoy** | la siguiente sesión, con su bloque «Empieza aquí», y la primera semana | `index.qmd` |
| **Aprender** | la Biblioteca (25 unidades, 125 píldoras) y el mapa del itinerario | `aprender.qmd`, `mapa.qmd`, `j1-…/`, `j2-…/`, `j3-…/` |
| **¿Cómo hago…?** | recetas breves, independientes y verificadas para problemas concretos | `necesidades.qmd` |
| **Laboratorio** | ejemplos autocontenidos para entender y mejorar patrones de los códigos de investigación | `laboratorio/` |
| **Julia al día** | novedades, paquetes y recursos con fuente, autoría y nivel de comprobación | `al-dia/` |
| **Mi progreso** | estudiada y comprendida, común a todos los equipos | `progreso.qmd` |

Las **sesiones** (15–30 min: Comprender, Ejecutar, Experimentar, Verificar) viven en
`<unidad>/sesiones/` y se declaran en `temario.yml`. Cada una nace de una píldora y lleva su
mismo identificador. Se escriben conforme avanza el aprendizaje: el mapa muestra cuáles están
disponibles y cuáles previstas.

## Progreso y copia de seguridad

En el REPL, abierto en la carpeta del curso con `julia --project=.`:

```julia
using JuliaDo
hoy()                  # qué toca, su enlace y cuántas llevas
hecho("J1.1.3")        # la he estudiado
comprendida("J1.1.3")  # he superado su Verificar sin ayuda
progreso()             # tabla: cuándo y en qué equipo
deshacer("J1.1.3")     # corrige la última anotación
```

El registro vive en `iCloud Drive/Claude/juliado/progreso/` (un fichero de eventos por equipo),
nunca en el repositorio. `sh scripts/copia.sh` guarda el repositorio completo y el registro en
`iCloud Drive/Claude/juliado/copias/<fecha>/` y comprueba que se pueden restaurar.

## Niveles

| Nivel | Carpeta | Unidades |
|---|---|---|
| **J1** · Julia esencial | `j1-esencial/` | J1.1–J1.8 |
| **J2** · Datos y estadística | `j2-datos/` | J2.1–J2.8 |
| **J3** · Computación científica | `j3-computacion/` | J3.1–J3.9 |

Las páginas con código Julia se renderizan en el equipo del autor; la web las lee de
`_freeze/`.

Ficheros clave:

- `temario.yml`: fuente de verdad de identificadores, títulos, carpetas, prerrequisitos, perfiles y duraciones.
- `scripts/generar_estructura.jl`: genera `_navegacion.yml` y las tablas de índice a partir del temario.
- `JuliaDo.jl/`: paquete local con las funciones que reutilizan las unidades.
- `datos/sinteticos/`: datos sintéticos (EEG 10-20 en BrainVision, una semana de actigrafía, el edificio de tres plantas y los casos de empresa), cada uno con su ficha `.meta.toml`.

## Compilar en local

Requisitos: [Julia](https://julialang.org/) 1.12 (se recomienda `juliaup`) y
[Quarto](https://quarto.org/) 1.10.

```sh
julia --project=. -e 'using Pkg; Pkg.instantiate()'   # entorno de Julia
quarto preview                                       # vista previa
quarto render                                        # sitio completo en _site/
```

Las páginas que ejecutan Julia guardan sus resultados en `_freeze/` (`freeze: auto`), así que
la publicación no necesita Julia. Si cambias una página con código, compílala en local y
confirma también los cambios de `_freeze/`.

## Pruebas

```sh
julia --project=. JuliaDo.jl/test/runtests.jl               # paquete
deno test --no-check --allow-read recursos/js/               # JavaScript de la web
uv run pytest                                                # pestañas Python y enlaces
julia --project=. scripts/compilar_tikz.jl --comprobar       # figuras TikZ
julia --project=. scripts/generar_estructura.jl --comprobar  # cabeceras frente al temario
julia --project=. scripts/generar_bibliografia.jl --comprobar
```

## Licencias

- **Código y JuliaDo.jl:** MIT, véase [`LICENSE`](LICENSE).
- **Textos, diapositivas y figuras:** CC BY-SA 4.0, véase [`LICENSE-CONTENIDO`](LICENSE-CONTENIDO).
- **Datos:** cada conjunto de datos lleva la licencia indicada en su ficha `.meta.toml`.

## Errores, preguntas y sugerencias

Usa los [issues del repositorio](https://github.com/me1catrr/juliado/issues).

## Aviso

JuliaDo es un proyecto docente independiente, sin afiliación con Anthropic ni con el proyecto Julia.
