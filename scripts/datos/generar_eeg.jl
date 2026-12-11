# Genera el EEG sintético de 31 canales del curso en formato BrainVision.
#   julia --project=. scripts/datos/generar_eeg.jl
#
# Imita las convenciones de adquisición habituales en investigación con EEG (31 electrodos
# del sistema 10-20 ampliado, 500 Hz, µV, BrainVision MULTIPLEXED en IEEE_FLOAT_32 con la
# resolución declarada en la cabecera), pero la señal es completamente inventada:
#   - ruido de fondo 1/f (rosa), con una parte común a todos los canales;
#   - ritmo alfa de 10 Hz modulado lentamente, más intenso en los electrodos occipitales;
#   - interferencia de red de 50 Hz en todos los canales;
#   - dos parpadeos (a los 8 y a los 19 s), máximos en Fp1 y Fp2.
# Semilla fija. Escribe .vhdr, .vmrk, .eeg y la ficha .meta.toml con valores de control
# calculados al releer el fichero con JuliaDo.leer_brainvision.
using JuliaDo, FFTW, Random, Statistics, Printf

const SALIDA = joinpath(@__DIR__, "..", "..", "datos", "sinteticos", "eeg-10-20")
const BASE = "eeg-10-20"
const SEMILLA = 20261211
const FS = 500                 # Hz
const DURACION = 30            # s
const RESOLUCION = 0.0488281   # µV por unidad del fichero
const CANALES = ["Fp1", "Fp2", "F7", "F3", "Fz", "F4", "F8", "FC5", "FC1", "FC2", "FC6",
    "T7", "C3", "Cz", "C4", "T8", "TP9", "CP5", "CP1", "CP2", "CP6", "TP10",
    "P7", "P3", "Pz", "P4", "P8", "PO9", "O1", "Oz", "O2"]

const ALFA_HZ = 10.0
const ALFA_OCCIPITAL_UV = 14.0      # amplitud de pico en O1, Oz y O2
const RED_HZ = 50.0
const RED_UV = 3.0
const FONDO_UV = 6.0                # desviación típica del ruido 1/f
const PARPADEOS_S = (8.0, 19.0)
const PARPADEO_UV = 150.0           # amplitud en Fp1 y Fp2

"Peso del ritmo alfa por canal: máximo en occipitales, decreciente hacia delante."
function peso_alfa(c)
    c in ("O1", "Oz", "O2") && return 1.0
    c in ("PO9", "Pz", "P3", "P4") && return 0.7
    c in ("P7", "P8", "CP1", "CP2") && return 0.5
    (startswith(c, "C") || startswith(c, "T")) && return 0.3
    return 0.15
end

"Peso del parpadeo por canal: máximo en los frontopolares, residual en los frontales."
function peso_parpadeo(c)
    c in ("Fp1", "Fp2") && return 1.0
    c in ("F7", "F3", "Fz", "F4", "F8") && return 0.35
    startswith(c, "FC") && return 0.12
    return 0.0
end

"Ruido rosa (1/f en potencia) de `n` muestras con desviación típica 1."
function ruido_rosa(rng, n)
    X = rfft(randn(rng, n))
    f = collect(0:length(X)-1)
    X[2:end] ./= sqrt.(f[2:end])
    X[1] = 0
    x = irfft(X, n)
    return x ./ std(x)
end

function generar()
    rng = MersenneTwister(SEMILLA)
    n = FS * DURACION
    c = length(CANALES)
    t = (0:n-1) ./ FS
    comun = ruido_rosa(rng, n)
    # Envolvente lenta del alfa (entre 0,6 y 1), igual en todos los canales.
    env = 0.8 .+ 0.2 .* sin.(2π * 0.07 .* t .+ 0.4)
    parpadeo = zeros(n)
    for t0 in PARPADEOS_S
        parpadeo .+= exp.(-((t .- t0) ./ 0.12) .^ 2)   # pulso gaussiano de unos 0,3 s
    end
    X = zeros(n, c)                                    # convención JuliaDo: muestras × canales
    for (j, nombre) in enumerate(CANALES)
        fase = 2π * rand(rng)
        X[:, j] .= FONDO_UV .* (0.4 .* comun .+ 0.9 .* ruido_rosa(rng, n)) .+
                   ALFA_OCCIPITAL_UV * peso_alfa(nombre) .* env .* sin.(2π * ALFA_HZ .* t .+ fase) .+
                   RED_UV .* sin.(2π * RED_HZ .* t .+ 0.3) .+
                   PARPADEO_UV * peso_parpadeo(nombre) .* parpadeo
    end
    return X
end

function escribir(X)
    mkpath(SALIDA)
    n, c = size(X)
    # BrainVision MULTIPLEXED guarda, muestra a muestra, el valor de todos los canales:
    # es la matriz canales × muestras recorrida por columnas, como hace permutedims.
    bruto = Float32.(permutedims(X) ./ RESOLUCION)
    open(io -> write(io, htol.(vec(bruto))), joinpath(SALIDA, BASE * ".eeg"), "w")
    open(joinpath(SALIDA, BASE * ".vhdr"), "w") do io
        println(io, "Brain Vision Data Exchange Header File Version 1.0")
        println(io, "; EEG sintético de JuliaDo (scripts/datos/generar_eeg.jl). No procede de ninguna persona.")
        println(io, "\n[Common Infos]")
        println(io, "Codepage=UTF-8")
        println(io, "DataFile=", BASE, ".eeg")
        println(io, "MarkerFile=", BASE, ".vmrk")
        println(io, "DataFormat=BINARY")
        println(io, "DataOrientation=MULTIPLEXED")
        println(io, "NumberOfChannels=", c)
        println(io, "; Intervalo de muestreo en microsegundos")
        println(io, "SamplingInterval=", round(Int, 1e6 / FS))
        println(io, "\n[Binary Infos]")
        println(io, "BinaryFormat=IEEE_FLOAT_32")
        println(io, "\n[Channel Infos]")
        println(io, "; Ch<n>=<nombre>,<referencia>,<resolución>,<unidad>")
        for (j, nombre) in enumerate(CANALES)
            println(io, "Ch$j=$nombre,,$RESOLUCION,µV")
        end
    end
    open(joinpath(SALIDA, BASE * ".vmrk"), "w") do io
        println(io, "Brain Vision Data Exchange Marker File, Version 1.0")
        println(io, "\n[Common Infos]")
        println(io, "Codepage=UTF-8")
        println(io, "DataFile=", BASE, ".eeg")
        println(io, "\n[Marker Infos]")
        println(io, "; Mk<n>=<tipo>,<descripción>,<posición (muestra, desde 1)>,<duración>,<canal (0 = todos)>")
        println(io, "Mk1=New Segment,,1,1,0")
        for (k, t0) in enumerate(PARPADEOS_S)
            println(io, "Mk$(k + 1)=Comment,parpadeo,$(round(Int, t0 * FS) + 1),1,0")
        end
    end
end

"Frecuencia del máximo del periodograma de `x` entre `f1` y `f2` (Hz)."
function pico(x, f1, f2)
    P = abs2.(rfft(x .- mean(x)))
    f = (0:length(P)-1) .* (FS / length(x))
    banda = findall(v -> f1 <= v <= f2, f)
    return f[banda[argmax(P[banda])]]
end

function ficha()
    r = leer_brainvision(joinpath(SALIDA, BASE * ".vhdr"))
    X = r.datos
    oz, fp1 = X[:, findfirst(==("Oz"), r.canales)], X[:, findfirst(==("Fp1"), r.canales)]
    c3 = X[:, findfirst(==("C3"), r.canales)]
    io = IOBuffer()
    println(io, "origen = \"Sintético: generado por scripts/datos/generar_eeg.jl (semilla $SEMILLA)\"")
    println(io, "descripcion = \"Registro de EEG en reposo inventado: ruido de fondo 1/f, ritmo alfa de 10 Hz más intenso en los occipitales, interferencia de red de 50 Hz y dos parpadeos marcados en el .vmrk\"")
    println(io, "sensor = \"31 electrodos del sistema 10-20 ampliado; formato BrainVision MULTIPLEXED en IEEE_FLOAT_32 con $(RESOLUCION) µV por unidad del fichero\"")
    println(io, "fs = \"$FS Hz\"")
    println(io, "duracion = \"$DURACION s ($(size(X, 1)) muestras)\"")
    println(io, "unidades = \"el .eeg guarda unidades del fichero; microvoltios = valor × resolución (la aplica leer_brainvision)\"")
    println(io, "estructura = \"$BASE.vhdr (cabecera), $BASE.vmrk (marcadores) y $BASE.eeg (señal, canales intercalados muestra a muestra)\"")
    println(io, "canales = [", join(("\"$x\"" for x in CANALES), ", "), "]")
    println(io, "defectos_deliberados = \"interferencia de red de $(RED_UV) µV a 50 Hz en todos los canales; parpadeos de $(PARPADEO_UV) µV en Fp1 y Fp2 a los $(PARPADEOS_S[1]) y $(PARPADEOS_S[2]) s\"")
    println(io, "licencia = \"CC BY-SA 4.0\"")
    println(io, "publicable = true")
    println(io, "\n[control]")
    println(io, "# Valores calculados al releer el fichero con JuliaDo.leer_brainvision (convención muestras × canales).")
    println(io, "tamano = [", size(X, 1), ", ", size(X, 2), "]")
    @printf(io, "alfa_pico_oz_hz = %.2f\n", pico(oz, 5, 15))
    @printf(io, "red_pico_fp1_hz = %.2f\n", pico(fp1, 40, 60))
    @printf(io, "rms_oz_uv = %.3f\n", sqrt(mean(abs2, oz .- mean(oz))))
    @printf(io, "rms_c3_uv = %.3f\n", sqrt(mean(abs2, c3 .- mean(c3))))
    @printf(io, "maximo_fp1_uv = %.3f\n", maximum(fp1))
    @printf(io, "muestra_maximo_fp1 = %d\n", argmax(fp1))
    write(joinpath(SALIDA, BASE * ".meta.toml"), String(take!(io)))
end

X = generar()
escribir(X)
ficha()
println("EEG sintético: ", size(X), " → ", normpath(SALIDA))
