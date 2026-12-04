# Sello de reproducibilidad de las unidades de J4.
#
#   julia --project=. scripts/sello_j4.jl --comprobar   sale con 1 si alguna unidad está desfasada
#   julia --project=. scripts/sello_j4.jl --actualizar  reescribe `motor:` y `sello:` en las cabeceras
#
# Quarto solo vuelve a ejecutar una página cuando cambia su texto (`_freeze/` guarda el
# md5 del .qmd). Pero los resultados de J4 dependen también de tres cosas que no están en
# la página: el commit del motor, las versiones de los paquetes (Manifest de J4) y el
# registro sintético. El sello resume las tres; al cambiar, `--actualizar` modifica la
# cabecera de cada unidad, y con ello Quarto la vuelve a ejecutar en el siguiente render.
using SHA, TOML

const RAIZ = normpath(joinpath(@__DIR__, ".."))
const J4 = joinpath(RAIZ, "j4-neuromind")
const MOTOR = normpath(get(ENV, "JULIADO_MOTOR", joinpath(RAIZ, "..", "NeuroMIND", "motor")))

commit_motor() = readchomp(Cmd(["git", "-C", MOTOR, "rev-parse", "--short", "HEAD"]))
sha_fichero(f) = bytes2hex(open(sha256, f))

"Las tres entradas del sello y su resumen de 12 cifras."
function sello_actual()
    motor = commit_motor()
    entorno = sha_fichero(joinpath(J4, "Manifest.toml"))
    datos = TOML.parsefile(joinpath(RAIZ, "datos", "sinteticos", "mindem-mini",
                                    "mindem-mini.meta.toml"))["huella"]["eeg_sha256"]
    return (; motor, entorno, datos, sello=first(bytes2hex(sha256(motor * entorno * datos)), 12))
end

"Páginas de unidad de J4 que ejecutan Julia."
function unidades()
    us = String[]
    for d in sort(readdir(J4))
        f = joinpath(J4, d, "index.qmd")
        isfile(f) && occursin(r"^engine:\s*julia"m, read(f, String)) && push!(us, f)
    end
    return us
end

campo(texto, clave) = (m = match(Regex("^$clave:\\s*\"?([^\"\\n]*)\"?\\s*\$", "m"), texto);
                       m === nothing ? nothing : String(m[1]))

function poner(texto, clave, valor)
    linea = "$clave: \"$valor\""
    re = Regex("^$clave:.*\$", "m")
    occursin(re, texto) && return replace(texto, re => linea; count=1)
    # Sin el campo: se añade justo antes de `engine:`.
    return replace(texto, r"^engine:"m => linea * "\nengine:"; count=1)
end

function main()
    s = sello_actual()
    desfasadas = String[]
    for f in unidades()
        texto = read(f, String)
        al_dia = campo(texto, "motor") == s.motor && campo(texto, "sello") == s.sello
        al_dia && continue
        push!(desfasadas, relpath(f, RAIZ))
        "--actualizar" in ARGS && write(f, poner(poner(texto, "motor", s.motor), "sello", s.sello))
    end
    println("Motor ", s.motor, " · entorno ", first(s.entorno, 8), "… · datos ", first(s.datos, 8),
            "… → sello ", s.sello)
    if isempty(desfasadas)
        println("Unidades de J4 al día: ", length(unidades()))
    elseif "--actualizar" in ARGS
        println("Cabecera actualizada (hay que volver a renderizar): ", join(desfasadas, ", "))
    else
        println("Unidades con un sello que no corresponde al estado actual: ", join(desfasadas, ", "))
        println("Revisa qué ha cambiado, ejecuta scripts/sello_j4.jl --actualizar y vuelve a renderizarlas.")
        exit(1)
    end
end

main()
