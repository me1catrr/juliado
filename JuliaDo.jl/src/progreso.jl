# Registro de aprendizaje compartido entre equipos.
#
# Dos estados, bien distintos:
#   estudiada    has hecho la sesión (sus 30 minutos)         -> hecho("J1.5.1")
#   comprendida  has superado su «Verificar» sin ayuda        -> comprendida("J1.5.1")
#
# Cómo se guarda. Cada equipo anota en SU PROPIO fichero de eventos, solo añadiendo líneas,
# dentro de una carpeta de iCloud Drive (`iCloud Drive/Claude/juliado/progreso/`). Como dos
# Mac nunca escriben el mismo fichero, iCloud no puede pisar el trabajo de otro; si aun así
# crea una copia en conflicto («eventos-imac 2.tsv»), se lee igual y las líneas repetidas se
# descartan. El estado no se guarda: se reconstruye cada vez a partir de todos los eventos,
# así que siempre se puede consultar, corregir (deshacer) y recuperar.

using Dates

"""
    SESIONES

Sesiones del curso, en orden: `(id, titulo, ruta)`, con `ruta` relativa a la raíz de la web.
Debe coincidir con `temario.yml` (lo comprueba `scripts/generar_estructura.jl --comprobar`).
"""
const SESIONES = [
    (id = "J1.1.3", titulo = "Del REPL al script",
     ruta = "j1-esencial/j1-1-entorno/sesiones/j1-1-3-del-repl-al-script.html"),
    (id = "J1.2.2", titulo = "Project.toml, Manifest.toml y reproducibilidad",
     ruta = "j1-esencial/j1-2-paquetes/sesiones/j1-2-2-reproducibilidad.html"),
    (id = "J1.5.1", titulo = "Dimensiones de una señal EEG",
     ruta = "j1-esencial/j1-5-arrays/sesiones/j1-5-1-dimensiones-eeg.html"),
    (id = "J1.8.1", titulo = "Un tipo para tu registro de EEG",
     ruta = "j1-esencial/j1-8-tipos-propios/sesiones/j1-8-1-registro-eeg.html"),
    (id = "J2.2.1", titulo = "Una semana de actigrafía con DataFrames",
     ruta = "j2-datos/j2-2-dataframes/sesiones/j2-2-1-actigrafia.html"),
    (id = "J3.2.3", titulo = "Pruebas que vigilan tu análisis",
     ruta = "j3-computacion/j3-2-paquetes/sesiones/j3-2-3-pruebas.html"),
    (id = "J3.8.4", titulo = "El espectro de un EEG",
     ruta = "j3-computacion/j3-8-senales/sesiones/j3-8-4-espectro-eeg.html"),
]

const WEB = "https://me1catrr.github.io/juliado/"
const TIPOS = ("estudiada", "comprendida", "deshacer")

"""
    ruta_progreso() -> String

Carpeta del registro. Por orden: la variable de entorno `JULIADO_PROGRESO`; si existe iCloud
Drive, `~/Library/Mobile Documents/com~apple~CloudDocs/Claude/juliado/progreso`; si no,
`~/.juliado/progreso`. Nunca está dentro del repositorio.
"""
function ruta_progreso()
    haskey(ENV, "JULIADO_PROGRESO") && return ENV["JULIADO_PROGRESO"]
    icloud = joinpath(homedir(), "Library", "Mobile Documents", "com~apple~CloudDocs")
    isdir(icloud) && return joinpath(icloud, "Claude", "juliado", "progreso")
    return joinpath(homedir(), ".juliado", "progreso")
end

"Nombre del equipo, apto para un nombre de fichero (`MacBook-Pro.local` → `macbook-pro`)."
nombre_equipo(h::AbstractString) =
    lowercase(replace(first(split(h, '.')), r"[^A-Za-z0-9_-]" => "-"))

"""
    nombre_equipo() -> String

Identificador estable de ESTE equipo: `JULIADO_EQUIPO` si está definida; si no, el nombre
del Mac más un sufijo aleatorio que se crea una vez y se guarda en `~/.juliado/equipo`
(fuera de iCloud), para que dos Mac con el mismo nombre no compartan fichero de eventos.
"""
function nombre_equipo()
    haskey(ENV, "JULIADO_EQUIPO") && return nombre_equipo(ENV["JULIADO_EQUIPO"])
    f = joinpath(homedir(), ".juliado", "equipo")
    isfile(f) && return strip(read(f, String))
    nombre = nombre_equipo(gethostname()) * "-" * string(rand(UInt16); base = 16, pad = 4)
    mkpath(dirname(f)); write(f, nombre)
    return nombre
end

"""
    eventos(; ruta = ruta_progreso()) -> Vector{NamedTuple}

Todos los eventos de todos los equipos, sin repetidos y en orden temporal:
`(momento::DateTime, equipo, tipo, id)`. Lee cualquier `.tsv` de la carpeta, también las
copias en conflicto que crea iCloud. Las líneas que no se entienden se ignoran con un aviso.
"""
function eventos(; ruta::AbstractString = ruta_progreso())
    isdir(ruta) || return NamedTuple{(:momento, :equipo, :tipo, :id),Tuple{DateTime,String,String,String}}[]
    vistas = Set{String}()
    ev = NamedTuple{(:momento, :equipo, :tipo, :id),Tuple{DateTime,String,String,String}}[]
    for f in sort(readdir(ruta; join = true))
        if endswith(f, ".tsv.icloud")      # iCloud aún no ha descargado el fichero de otro equipo
            @warn "iCloud no ha descargado todavía $(basename(f)): ábrelo en el Finder y repite."
            continue
        end
        endswith(f, ".tsv") && isfile(f) || continue
        lineas = try
            readlines(f)
        catch err                          # fichero ilegible: se avisa y se siguen leyendo los demás
            @warn "No se puede leer $(basename(f)): $(sprint(showerror, err))"
            continue
        end
        for l in lineas
            isvalid(l) || (@warn "Línea dañada ignorada en $(basename(f))"; continue)
            l = strip(l)
            (isempty(l) || startswith(l, '#') || l in vistas) && continue
            push!(vistas, l)
            c = split(l, '\t')
            m = length(c) == 4 ? tryparse(DateTime, c[1]) : nothing
            if m === nothing || !(c[3] in TIPOS)
                @warn "Línea ignorada en $(basename(f)): $l"
                continue
            end
            push!(ev, (momento = m, equipo = String(c[2]), tipo = String(c[3]), id = String(c[4])))
        end
    end
    sort!(ev; by = e -> (e.momento, e.equipo, e.tipo, e.id))
end

"""
    estado(; ruta = ruta_progreso()) -> Dict{String,NamedTuple}

Estado de cada sesión, reconstruido a partir de los eventos:
`id => (estudiada, comprendida)`, cada uno `nothing` o `(fecha, equipo)`. Un `deshacer`
anula el último evento de esa sesión.
"""
function estado(; ruta::AbstractString = ruta_progreso())
    pila = Dict{String,Vector{Any}}()
    for e in eventos(; ruta)
        p = get!(pila, e.id, Any[])
        e.tipo == "deshacer" ? (isempty(p) || pop!(p)) : push!(p, e)
    end
    estado = Dict{String,NamedTuple}()
    for (id, p) in pila
        est = findfirst(e -> e.tipo in ("estudiada", "comprendida"), p)
        com = findlast(e -> e.tipo == "comprendida", p)
        marca(i) = i === nothing ? nothing : (fecha = Date(p[i].momento), equipo = p[i].equipo)
        isempty(p) || (estado[id] = (estudiada = marca(est), comprendida = marca(com)))
    end
    return estado
end

"""
    progreso(; ruta = ruta_progreso())

Muestra, sesión a sesión, cuándo y en qué equipo la estudiaste y la comprendiste, y de
dónde sale el registro. Para corregir una anotación, [`deshacer`](@ref).
"""
function progreso(; ruta::AbstractString = ruta_progreso())
    tabla(estado(; ruta))
    n = count(f -> endswith(f, ".tsv"), isdir(ruta) ? readdir(ruta) : String[])
    println("\nRegistro: ", ruta, " (", n, n == 1 ? " fichero de eventos)" : " ficheros de eventos)")
    return nothing
end

estado_de(p, id) = !haskey(p, id) ? "pendiente" :
    p[id].comprendida !== nothing ? "comprendida" :
    p[id].estudiada !== nothing ? "estudiada" : "pendiente"

fmt(m) = m === nothing ? "—" : Dates.format(m.fecha, "dd-mm-yyyy") * " (" * m.equipo * ")"

function tabla(p)
    println(rpad("Sesión", 8), rpad("Estudiada", 28), rpad("Comprendida", 28), "Título")
    for s in SESIONES
        e = get(p, s.id, (estudiada = nothing, comprendida = nothing))
        println(rpad(s.id, 8), rpad(fmt(e.estudiada), 28), rpad(fmt(e.comprendida), 28), s.titulo)
    end
end

"""
    siguiente(p) -> Union{NamedTuple,Nothing}

Primera sesión pendiente; si no queda ninguna, la primera estudiada pero aún no comprendida;
si todas están comprendidas, `nothing`. Es la misma regla que usa la portada de la web.
"""
function siguiente(p)
    i = findfirst(s -> estado_de(p, s.id) == "pendiente", SESIONES)
    i === nothing && (i = findfirst(s -> estado_de(p, s.id) != "comprendida", SESIONES))
    i === nothing ? nothing : SESIONES[i]
end

# Añade un evento al fichero de ESTE equipo, de forma atómica (temporal + rename).
function anotar(tipo, id; ruta, momento)
    any(s -> s.id == id, SESIONES) ||
        throw(ArgumentError("sesión desconocida: $id (hay: $(join(getfield.(SESIONES, :id), ", ")))"))
    mkpath(ruta)
    f = joinpath(ruta, "eventos-$(nombre_equipo()).tsv")
    previo = isfile(f) ? read(f, String) : "# JuliaDo · eventos de un equipo: momento, equipo, tipo, sesión\n"
    isempty(previo) || endswith(previo, '\n') || (previo *= "\n")
    tmp = f * ".tmp"
    write(tmp, previo, join((Dates.format(momento, "yyyy-mm-ddTHH:MM:SS.sss"), nombre_equipo(), tipo, id), '\t'), '\n')
    mv(tmp, f; force = true)
    return f
end

function contar(id, p)
    s = siguiente(p)
    s === nothing ? "Has comprendido todas las sesiones publicadas." : "Siguiente: $(s.id) · $(s.titulo)"
end

"""
    hecho(id; comprendida = false, ruta = ruta_progreso(), momento = now())

Anota que has **estudiado** la sesión `id` (hecha la sesión de 30 minutos) y dice cuál toca
después. Con `comprendida = true` equivale a [`comprendida`](@ref).

```julia
julia> hecho("J1.5.1")
J1.5.1 estudiada el 11-12-2026. Siguiente: J2.2.1 · Una semana de actigrafía con DataFrames
```
"""
function hecho(id::AbstractString; comprendida::Bool = false,
               ruta::AbstractString = ruta_progreso(), momento::DateTime = now())
    tipo = comprendida ? "comprendida" : "estudiada"
    anotar(tipo, id; ruta, momento)
    println("$id $tipo el $(Dates.format(Date(momento), "dd-mm-yyyy")). ", contar(id, estado(; ruta)))
    return nothing
end

"""
    comprendida(id; ruta = ruta_progreso(), momento = now())

Anota que has **comprendido** la sesión `id`: has resuelto su «Verificar» sin ayuda y sabrías
aplicarlo a tu propio problema. Implica que está estudiada.
"""
comprendida(id::AbstractString; ruta::AbstractString = ruta_progreso(), momento::DateTime = now()) =
    hecho(id; comprendida = true, ruta, momento)

"""
    deshacer(id; ruta = ruta_progreso(), momento = now())

Anula la última anotación de la sesión `id` (por ejemplo, un `hecho` puesto por error). No
borra nada: añade un evento `deshacer`, así que también se puede volver atrás anotando de nuevo.
"""
function deshacer(id::AbstractString; ruta::AbstractString = ruta_progreso(), momento::DateTime = now())
    anotar("deshacer", id; ruta, momento)
    p = estado(; ruta)
    println("$id queda $(estado_de(p, id)). ", contar(id, p))
    return nothing
end

"""
    hoy(; ruta = ruta_progreso()) -> Union{NamedTuple,Nothing}

Dice qué sesión toca, con su enlace, y cuántas llevas estudiadas y comprendidas. Devuelve
`(id, titulo, ruta)` o `nothing` si están todas comprendidas. Lee los eventos de todos los
equipos, así que da lo mismo desde qué Mac se mire.
"""
function hoy(; ruta::AbstractString = ruta_progreso())
    p = estado(; ruta)
    s = siguiente(p)
    n = length(SESIONES)
    est = count(x -> estado_de(p, x.id) != "pendiente", SESIONES)
    com = count(x -> estado_de(p, x.id) == "comprendida", SESIONES)
    if s === nothing
        println("Has comprendido las $n sesiones publicadas. Repasa la que quieras.")
    else
        que = estado_de(p, s.id) == "estudiada" ? "  (estudiada: falta comprenderla)" : ""
        println("Hoy: $(s.id) · $(s.titulo)$que\n", WEB, s.ruta,
                "\nEstudiadas $est de $n · comprendidas $com de $n")
    end
    return s
end
