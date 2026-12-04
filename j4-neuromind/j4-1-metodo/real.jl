# J4.1 con un registro real. Lo lanzas tú, en tu equipo; no forma parte de la web.
#
#   julia --project=j4-neuromind j4-neuromind/j4-1-metodo/real.jl VHDR SUJETO SESION TAREA [SALIDA]
#
#   VHDR     ruta a la cabecera BrainVision del registro
#   SUJETO   identificador sin el prefijo «sub-»; SESION, sin «ses-»
#   TAREA    p. ej. eyesclosed
#   SALIDA   carpeta de resultados; por defecto ../NeuroMIND/resultados/juliado-j4/j4-1
#
# Repite las prácticas 2 y 5 de la unidad y escribe un resumen de texto, una tabla por
# canal y una figura. Se niega a escribir dentro de JuliaDo: los resultados sobre datos
# reales se quedan en el entorno privado.
using NeuroMIND, Statistics, CairoMakie, Printf

const JULIADO = normpath(joinpath(@__DIR__, "..", ".."))

function main(args)
    length(args) in (4, 5) || error("Uso: real.jl VHDR SUJETO SESION TAREA [SALIDA]")
    vhdr, sujeto, sesion, tarea = args[1:4]
    salida = abspath(length(args) == 5 ? args[5] :
                     joinpath(JULIADO, "..", "NeuroMIND", "resultados", "juliado-j4", "j4-1"))
    startswith(salida, rstrip(JULIADO, '/') * "/") &&
        error("La carpeta de salida está dentro de JuliaDo. Elige una fuera del repositorio público.")
    mkpath(salida)

    reg = load_eeg_brainvision(vhdr, sujeto, sesion, tarea)
    m = reg.meta
    n_can, n_mue = size(reg.data)
    sigma = vec(std(reg.data; dims=2))
    amplitud = vec(maximum(abs, reg.data; dims=2))

    open(joinpath(salida, "resumen.txt"), "w") do io
        println(io, "Tipo:              ", typeof(reg))
        println(io, "Canales × muestras: ", n_can, " × ", n_mue)
        println(io, "fs (Hz):           ", m.fs)
        println(io, "Duración (s):      ", n_mue / m.fs)
        println(io, "Condición:         ", m.condition)
        println(io, "Memoria (MB):      ", round(Base.summarysize(reg) / 1e6, digits=2))
        println(io, "n_channels coincide con la matriz: ", m.n_channels == n_can)
        println(io, "σ mediana (µV):    ", round(median(sigma), digits=1))
        println(io, "Canal de mayor σ:  ", m.channel_names[argmax(sigma)])
    end

    open(joinpath(salida, "canales.csv"), "w") do io
        println(io, "canal,sigma_uV,max_abs_uV")
        for (c, s, a) in zip(m.channel_names, sigma, amplitud)
            @printf(io, "%s,%.2f,%.2f\n", c, s, a)
        end
    end

    # Cuatro segundos de los tres canales con menor, mediana y mayor σ.
    orden = sortperm(sigma)
    elegidos = orden[[1, cld(n_can, 2), n_can]]
    tramo = 1:min(n_mue, round(Int, 4 * m.fs))
    fig = Figure(size=(900, 560))
    for (k, i) in enumerate(elegidos)
        ax = Axis(fig[k, 1]; ylabel="µV", xlabel=k == 3 ? "tiempo (s)" : "",
                  title="$(m.channel_names[i]) · σ = $(round(sigma[i], digits=1)) µV", titlealign=:left)
        lines!(ax, reg.times[tramo], reg.data[i, tramo]; linewidth=1)
    end
    save(joinpath(salida, "senal.png"), fig)

    println("Escrito en ", salida, ": resumen.txt, canales.csv, senal.png")
end

main(ARGS)
