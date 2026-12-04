# Utilidades comunes de las páginas de J4. Cada unidad las carga con
#   include("../_comun.jl")
# No están en JuliaDo.jl porque dependen del motor de NeuroMIND, que solo existe en el
# sub-entorno de este nivel (j4-neuromind/Project.toml).
#
# Regla de publicación: ninguna salida de una página puede contener rutas del equipo.
# Por eso las páginas no imprimen directamente lo que devuelven `@which`, `methods` o
# `pkgdir`, sino a través de `ver`, que sustituye la carpeta del motor por «motor».
using NeuroMIND, JSON

"Carpeta del motor en este equipo. No se imprime nunca tal cual."
const MOTOR = pkgdir(NeuroMIND)

"Raíz de JuliaDo vista desde la carpeta de una unidad de J4."
const RAIZ = "../../"

"Carpeta BIDS del registro sintético, relativa a la carpeta de la unidad."
const BIDS_SINTETICO = joinpath(RAIZ, "datos", "sinteticos", "mindem-mini", "bids")

"Cabecera BrainVision del único registro sintético del Bloque 0."
const VHDR_SINTETICO = joinpath(BIDS_SINTETICO, "sub-SINT01", "ses-T1", "eeg",
                                "sub-SINT01_ses-T1_task-eyesclosed_run-01_eeg.vhdr")

"""
    sanear(texto)

Sustituye en `texto` la carpeta del motor por `motor` y la carpeta personal por `~`,
en sus dos escrituras (absoluta y abreviada con `~`).
"""
function sanear(texto::AbstractString)
    casa = homedir()
    abreviada = replace(MOTOR, casa => "~")
    juliado = normpath(joinpath(@__DIR__, ".."))
    s = replace(texto, MOTOR => "motor", abreviada => "motor",
                rstrip(juliado, '/') => "juliado")
    return replace(s, casa => "~")
end

"""
    ver(x)

Muestra `x` como lo haría el REPL, con las rutas saneadas. Úsalo en las páginas para
`methods(f)`, `@which f(x)` y cualquier valor cuya representación lleve una ruta.
"""
ver(x) = println(sanear(sprint(show, MIME"text/plain"(), x)))

"Árbol de llamadas del motor (`j4-neuromind/arbol.json`) como diccionario."
arbol() = JSON.parsefile(joinpath(@__DIR__, "arbol.json"))

"Nodo del árbol con ese nombre; con `ambito`, el de ese ámbito."
function nodo(nombre::AbstractString; ambito::AbstractString="nucleo")
    for n in arbol()["nodos"]
        n["nombre"] == nombre && n["ambito"] == ambito && return n
    end
    error("No hay ninguna función «$nombre» en el ámbito «$ambito» del árbol.")
end

"""
    fuente(fichero, lineas)
    fuente(nombre; ambito="nucleo", max=40)

Imprime, numeradas, líneas del código del motor: un intervalo de un fichero, o la
definición completa de la función `nombre` según el árbol (como mucho `max` líneas).
"""
function fuente(fichero::AbstractString, lineas::UnitRange{Int})
    todas = readlines(joinpath(MOTOR, fichero))
    println("# motor/", fichero)
    for i in lineas
        i in eachindex(todas) && println(lpad(i, 5), "  ", todas[i])
    end
    return nothing
end

function fuente(nombre::AbstractString; ambito::AbstractString="nucleo", max::Int=40)
    n = nodo(nombre; ambito)
    fin = min(n["fin"], n["linea"] + max - 1)
    fuente(n["fichero"], n["linea"]:fin)
    fin < n["fin"] && println("    ⋮  (", n["fin"] - fin, " líneas más, hasta la ", n["fin"], ")")
    return nothing
end
