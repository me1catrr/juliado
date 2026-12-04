# Árbol de llamadas del motor de NeuroMIND para el nivel J4.
#
#   julia --project=. scripts/arbol_j4.jl              escribe j4-neuromind/arbol.json
#   julia --project=. scripts/arbol_j4.jl --comprobar  no escribe; sale con 1 si el árbol
#                                                      guardado ya no corresponde al motor
#                                                      o si alguna función no tiene unidad
#
# Lee el motor SOLO EN LECTURA (carpetas src/ y scripts/) y analiza su árbol sintáctico
# con Meta.parseall. El resultado es evidencia ESTÁTICA: qué funciones nombra el código de
# cada función. No dice qué se ejecuta de verdad (eso lo dan la cobertura de líneas y las
# trazas) ni qué método elige el despacho múltiple.
#
# La asignación de cada función a una unidad de J4, su relevancia (científica,
# computacional o auxiliar) y el itinerario salen de j4-neuromind/_mapa.toml.
# La salida no lleva fecha: el mismo commit del motor y el mismo mapa dan los mismos bytes.

using TOML

const RAIZ = normpath(joinpath(@__DIR__, ".."))
const MOTOR = normpath(get(ENV, "JULIADO_MOTOR", joinpath(RAIZ, "..", "NeuroMIND", "motor")))
const SALIDA = joinpath(RAIZ, "j4-neuromind", "arbol.json")
const MAPA = joinpath(RAIZ, "j4-neuromind", "_mapa.toml")
const COMPROBAR = "--comprobar" in ARGS

# ─── Ámbitos ────────────────────────────────────────────────────────────────
# Un ámbito es el conjunto de ficheros que comparten nombres: el módulo NeuroMIND
# («nucleo»), los módulos Transversal y Longitudinal, y cada script o visor suelto.

function ambito(f)
    startswith(f, "scripts/") && return "script:" * splitext(basename(f))[1]
    occursin("/interactive/", f) && return "visor:" * splitext(basename(f))[1]
    occursin("/webapp/", f) && return "webapp"
    occursin("/transversal/", f) && return "transversal"
    occursin("/longitudinal/", f) && return "longitudinal"
    return "nucleo"
end

const MODULO_A_AMBITO = Dict(:NeuroMIND => "nucleo", :Transversal => "transversal",
                             :Longitudinal => "longitudinal")

orden_ambito(a) = startswith(a, "script:") ? 1 : a == "nucleo" ? 2 : a == "transversal" ? 3 :
                  a == "longitudinal" ? 4 : a == "webapp" ? 6 : 5

# ─── Árbol sintáctico ───────────────────────────────────────────────────────

"Nombre de la función de una expresión de llamada o de firma: `f`, `M.f`, `f{T}`, `f(x)::T`…"
nombre_de(ex) = ex isa Symbol ? ex :
    ex isa Expr && ex.head == :. && ex.args[end] isa QuoteNode ? ex.args[end].value :
    ex isa Expr && ex.head in (:curly, :(::), :where, :call) ? nombre_de(ex.args[1]) : nothing

"Módulo que califica la llamada (`Transversal.run` → :Transversal), o `nothing`."
modulo_de(ex) = ex isa Expr && ex.head == :. && ex.args[1] isa Symbol ? ex.args[1] : nothing

es_definicion(ex) = ex.head == :function ||
    (ex.head == :(=) && ex.args[1] isa Expr && ex.args[1].head in (:call, :where, :(::)) &&
     nombre_de(ex.args[1]) isa Symbol && _es_firma(ex.args[1]))
_es_firma(ex) = ex.head == :call || (ex.head in (:where, :(::)) && ex.args[1] isa Expr && _es_firma(ex.args[1]))

"Llamadas de una expresión, en orden de aparición y sin repetir: (módulo o nothing, nombre)."
function llamadas!(v, ex)
    ex isa Expr || return v
    es_llamada = ex.head == :call ||
        (ex.head == :. && length(ex.args) == 2 && ex.args[2] isa Expr && ex.args[2].head == :tuple)
    if es_llamada
        n = nombre_de(ex.args[1])
        if n isa Symbol
            par = (modulo_de(ex.args[1]), n)
            par in v || push!(v, par)
        end
    end
    foreach(a -> llamadas!(v, a), ex.args)
    return v
end

"Última línea que aparece dentro de una expresión."
function ultima_linea(ex, l)
    ex isa LineNumberNode && return max(l, ex.line)
    ex isa Expr || return l
    for a in ex.args
        l = ultima_linea(a, l)
    end
    return l
end

"Primera línea anotada dentro de una expresión (la de su definición)."
function primera_linea(ex, l)
    ex isa Expr || return l
    for a in ex.args
        a isa LineNumberNode && return a.line
    end
    return l
end

"Firma legible en una línea."
function firma(ex)
    s = replace(string(ex), r"#=.*?=#\s*"s => "", r"\s+" => " ")
    return length(s) > 220 ? first(s, 217) * "…" : s
end

struct Metodo
    fichero::String
    linea::Int
    fin::Int
    firma::String
    doc::Bool
    llamadas::Vector{Tuple{Union{Nothing,Symbol},Symbol}}
end

es_doc(m) = m isa GlobalRef ? m.name == Symbol("@doc") : m == Symbol("@doc")

function recorrer!(metodos, sueltas, exportados, ex, fichero, linea; doc=false)
    ex isa Expr || return
    for a in ex.args
        if a isa LineNumberNode
            linea[] = a.line
        elseif a isa Expr
            if es_definicion(a) && nombre_de(a.args[1]) isa Symbol
                n = nombre_de(a.args[1])
                cuerpo = length(a.args) > 1 ? a.args[2] : nothing
                # Línea de la definición, la misma que dan `methods` y `@which`: con
                # docstring, `linea[]` apunta a la cadena y no a la función.
                l = primera_linea(cuerpo, linea[])
                m = Metodo(fichero, l, ultima_linea(a, l), firma(a.args[1]), doc,
                           llamadas!(Tuple{Union{Nothing,Symbol},Symbol}[], cuerpo))
                push!(get!(metodos, n, Metodo[]), m)
            elseif a.head == :export
                append!(exportados, Symbol[s for s in a.args if s isa Symbol])
            elseif a.head == :macrocall && !isempty(a.args) && es_doc(a.args[1])
                recorrer!(metodos, sueltas, exportados, a, fichero, linea; doc=true)
            elseif a.head in (:module, :block, :toplevel, :macrocall, :if, :elseif, :let, :for,
                              :while, :try, :const, :global)
                recorrer!(metodos, sueltas, exportados, a, fichero, linea)
            else
                llamadas!(sueltas, a)   # código de nivel superior (scripts)
            end
        end
    end
end

# ─── Lectura del motor ──────────────────────────────────────────────────────

function ficheros_motor()
    fs = String[]
    for carpeta in ("src", "scripts"), (r, _, nombres) in walkdir(joinpath(MOTOR, carpeta))
        for n in nombres
            endswith(n, ".jl") && push!(fs, relpath(joinpath(r, n), MOTOR))
        end
    end
    return sort!(fs)
end

git(a...) = readchomp(Cmd(["git", "-C", MOTOR, a...]))

function analizar()
    isdir(joinpath(MOTOR, "src")) || error("No encuentro el motor en la carpeta hermana NeuroMIND/motor " *
                                           "(o en JULIADO_MOTOR).")
    porambito = Dict{String,Dict{Symbol,Vector{Metodo}}}()
    sueltas = Dict{String,Vector{Tuple{Union{Nothing,Symbol},Symbol}}}()
    exportados = Symbol[]
    lineas = Dict{String,Int}()
    for f in ficheros_motor()
        texto = read(joinpath(MOTOR, f), String)
        lineas[f] = count(==('\n'), texto)
        a = ambito(f)
        recorrer!(get!(porambito, a, Dict{Symbol,Vector{Metodo}}()),
                  get!(sueltas, f, Tuple{Union{Nothing,Symbol},Symbol}[]),
                  exportados, Meta.parseall(texto; filename=f), f, Ref(1))
    end
    return porambito, sueltas, Set(exportados), lineas
end

"Ámbito en el que se resuelve una llamada hecha desde `desde`; `nothing` si no es del motor."
function resolver(porambito, desde, modulo, nombre)
    if modulo !== nothing
        a = get(MODULO_A_AMBITO, modulo, nothing)
        return a !== nothing && haskey(get(porambito, a, Dict()), nombre) ? a : nothing
    end
    haskey(porambito[desde], nombre) && return desde
    desde != "nucleo" && haskey(porambito["nucleo"], nombre) && return "nucleo"
    return nothing
end

# ─── Mapa: unidad y relevancia de cada nodo ─────────────────────────────────

casa(regla, fichero, nombre) =
    (!haskey(regla, "fichero") || startswith(fichero, regla["fichero"])) &&
    (!haskey(regla, "nombre") || occursin(Regex(regla["nombre"]), nombre))

function primera(reglas, clave, fichero, nombre, defecto)
    for r in reglas
        casa(r, fichero, nombre) && return r[clave]
    end
    return defecto
end

# ─── JSON sin dependencias ──────────────────────────────────────────────────

function json(io, x::AbstractString)
    print(io, '"')
    for c in x
        c == '"' ? print(io, "\\\"") : c == '\\' ? print(io, "\\\\") : c == '\n' ? print(io, "\\n") :
        c < ' ' ? print(io, ' ') : print(io, c)
    end
    print(io, '"')
end
json(io, x::Bool) = print(io, x)
json(io, x::Integer) = print(io, x)
json(io, ::Nothing) = print(io, "null")
json(io, x::Symbol) = json(io, String(x))
function json(io, v::AbstractVector)
    print(io, '[')
    for (i, x) in enumerate(v)
        i > 1 && print(io, ',')
        json(io, x)
    end
    print(io, ']')
end
function json(io, d::Vector{<:Pair})   # objeto con las claves en el orden dado
    print(io, '{')
    for (i, (k, x)) in enumerate(d)
        i > 1 && print(io, ',')
        json(io, String(k)); print(io, ':'); json(io, x)
    end
    print(io, '}')
end

# ─── Construcción ───────────────────────────────────────────────────────────

function construir()
    porambito, sueltas, exportados, lineas = analizar()
    mapa = TOML.parsefile(MAPA)
    reglas_u, reglas_r = mapa["regla"], mapa["relevancia"]
    atlas = get(mapa, "atlas", Dict())
    atlas_f, atlas_n = get(atlas, "ficheros", String[]), Set(get(atlas, "funciones", String[]))

    id(a, n) = a * "::" * String(n)
    nodos = Vector{Pair}[]
    sin_unidad = String[]
    claves = [(a, n) for a in keys(porambito) for n in keys(porambito[a])]
    sort!(claves; by = c -> (orden_ambito(c[1]), porambito[c[1]][c[2]][1].fichero,
                             porambito[c[1]][c[2]][1].linea, String(c[2])))
    for (a, n) in claves
        ms = porambito[a][n]
        m1 = ms[1]
        llama = String[]
        for m in ms, (mod, c) in m.llamadas
            c == n && mod === nothing && continue
            r = resolver(porambito, a, mod, c)
            r === nothing && continue
            i = id(r, c)
            i in llama || push!(llama, i)
        end
        unidad = primera(reglas_u, "unidad", m1.fichero, String(n), "")
        isempty(unidad) && push!(sin_unidad, id(a, n) * "  (" * m1.fichero * ")")
        en_atlas = any(f -> m1.fichero == f, atlas_f) || (m1.fichero * "#" * String(n)) in atlas_n
        push!(nodos, Pair[
            "id" => id(a, n), "nombre" => n, "ambito" => a,
            "fichero" => m1.fichero, "linea" => m1.linea, "fin" => m1.fin,
            "firma" => m1.firma, "doc" => any(m -> m.doc, ms),
            "exportada" => a == "nucleo" && n in exportados,
            "metodos" => [Pair["fichero" => m.fichero, "linea" => m.linea, "firma" => m.firma] for m in ms],
            "unidad" => unidad,
            "relevancia" => primera(reglas_r, "clase", m1.fichero, String(n), "computacional"),
            "atlas" => en_atlas,
            "llama" => llama,
        ])
    end

    entradas = Vector{Pair}[]
    for f in sort!(collect(keys(sueltas)))
        startswith(f, "scripts/") || continue
        a = ambito(f)
        llama = String[]
        for (mod, c) in sueltas[f]
            r = resolver(porambito, a, mod, c)
            r === nothing && continue
            i = id(r, c)
            i in llama || push!(llama, i)
        end
        push!(entradas, Pair["script" => f, "ambito" => a, "lineas" => lineas[f], "llama" => llama])
    end

    unidades = Vector{Pair}[]
    for u in mapa["unidad"]
        ruta = get(u, "ruta", "")
        preparada = !isempty(ruta) && isfile(joinpath(RAIZ, "j4-neuromind", ruta))
        push!(unidades, Pair[
            "id" => u["id"], "titulo" => u["titulo"], "rama" => u["rama"], "grupo" => u["grupo"],
            "julia" => get(u, "julia", String[]), "eeg" => get(u, "eeg", String[]),
            "requiere" => get(u, "requiere", String[]),
            "ruta" => preparada ? replace(ruta, r"\.qmd$" => ".html") : "", "preparada" => preparada,
        ])
    end

    rutas = ["src", "scripts"]
    motor = Pair[
        "commit" => git("rev-parse", "--short", "HEAD"),
        "limpio" => isempty(git("status", "--porcelain", "--untracked-files=no", "--", rutas...)),
        "ficheros" => length(lineas), "lineas" => sum(values(lineas)),
    ]
    io = IOBuffer()
    json(io, Pair["motor" => motor, "evidencia" => "estática (árbol sintáctico)",
                  "unidades" => unidades, "entradas" => entradas, "nodos" => nodos])
    println(io)
    return String(take!(io)), sin_unidad, length(nodos)
end

function main()
    texto, sin_unidad, n = construir()
    if !isempty(sin_unidad)
        println("Funciones sin unidad asignada en j4-neuromind/_mapa.toml (", length(sin_unidad), "):")
        foreach(s -> println("  ", s), sin_unidad)
    end
    if COMPROBAR
        igual = isfile(SALIDA) && read(SALIDA, String) == texto
        igual || println("El árbol guardado no corresponde al motor o al mapa actuales: " *
                         "ejecuta scripts/arbol_j4.jl y revisa las unidades afectadas.")
        (igual && isempty(sin_unidad)) || exit(1)
        println("Árbol al día: ", n, " funciones, todas con unidad.")
    else
        isempty(sin_unidad) || exit(1)
        write(SALIDA, texto)
        println("Escrito ", relpath(SALIDA, RAIZ), ": ", n, " funciones.")
    end
end

main()
