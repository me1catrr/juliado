<p align="center">
  <img src="recursos/identidad/fig/banner.svg" alt="JuliaDo: aprende Julia haciendo. Computación científica." width="760">
</p>

# JuliaDo

**Aprende Julia haciendo.**

JuliaDo es una web independiente de autoformación en programación y computación científica con
[Julia](https://julialang.org/), en cuatro niveles. Cada unidad tiene teoría breve,
práctica guiada con código que se ejecuta, ejercicios de autoevaluación, un
apartado «Pídeselo a Claude» con su comprobación y diapositivas. Los ejemplos
son problemas de ingeniería: vibraciones de estructuras, señales de sensores y datos
de una planta industrial.

Web: <https://me1catrr.github.io/juliado/>

## Niveles

| Nivel | Carpeta | Unidades |
|---|---|---|
| **J1** · Julia esencial | `j1-esencial/` | J1.1–J1.8 |
| **J2** · Datos y estadística | `j2-datos/` | J2.1–J2.8 |
| **J3** · Computación científica | `j3-computacion/` | J3.1–J3.9 |
| **J4** · Un motor de EEG por dentro | `j4-neuromind/` | J4.1 (de 19 previstas) |

J4 recorre rutina a rutina un programa real, el motor de análisis de EEG de NeuroMIND.
Tiene su propio entorno de Julia (`j4-neuromind/Project.toml`), que incorpora el motor
por ruta desde `../NeuroMIND/motor`, y solo publica resultados sobre datos sintéticos.
Sus páginas se renderizan en el equipo del autor; la web las lee de `_freeze/`.

Ficheros clave:

- `temario.yml`: fuente de verdad de identificadores, títulos, carpetas, prerrequisitos, perfiles y duraciones.
- `scripts/generar_estructura.jl`: genera `_navegacion.yml` y las tablas de índice a partir del temario.
- `JuliaDo.jl/`: paquete local con las funciones que reutilizan las unidades.
- `datos/sinteticos/`: datos sintéticos del edificio de tres plantas y de los casos de empresa.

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
uv run pytest j1-esencial j2-datos                           # pestañas Python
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
