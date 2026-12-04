# Genera el registro EEG sintético del nivel J4, en formato BrainVision y dentro de un
# árbol BIDS mínimo. No procede de ninguna persona: es una señal construida con verdad
# conocida, para que cada rutina se pueda comprobar contra lo que se ha puesto dentro.
#   julia --project=. scripts/datos/generar_eeg.jl
#
# Imita el formato de adquisición que documenta el motor (README de config/bids):
# 31 canales del sistema 10-20, 500 Hz, IEEE_FLOAT_32 multiplexado y una resolución de
# 0,0488281 µV por unidad del conversor. Semilla fija.
using Random, Printf, FFTW, SHA, Statistics

const FS = 500.0                 # Hz
const DURACION = 60.0            # s
const N = round(Int, FS * DURACION)
const RESOLUCION = 0.0488281     # µV por unidad del conversor (ADC)
const SEMILLA = 20261204
const SUJETO, SESION, TAREA = "SINT01", "T1", "eyesclosed"
const RAIZ = joinpath(@__DIR__, "..", "..", "datos", "sinteticos", "mindem-mini")
const EEG_DIR = joinpath(RAIZ, "bids", "sub-$SUJETO", "ses-$SESION", "eeg")
const BASE = "sub-$(SUJETO)_ses-$(SESION)_task-$(TAREA)_run-01_eeg"

# Montaje de 31 canales: nombre y posición (x derecha, y anterior, z superior; radio ≈ 1).
const MONTAJE = [
    ("Fz", 0.0, 0.5939, 0.8045), ("F3", -0.3465, 0.5798, 0.7374), ("F7", -0.5698, 0.5795, 0.5827),
    ("FT9", -0.8482, 0.4259, 0.3149), ("FC5", -0.5408, 0.352, 0.764), ("FC1", -0.2179, 0.3765, 0.9004),
    ("C3", -0.414, 0.144, 0.8988), ("T7", -0.6507, 0.1125, 0.751), ("TP9", -0.8183, -0.1648, 0.5507),
    ("CP5", -0.5348, -0.0876, 0.8404), ("CP1", -0.2202, -0.0637, 0.9734), ("Pz", 0.0, -0.2677, 0.9635),
    ("P3", -0.3406, -0.2736, 0.8995), ("P7", -0.5381, -0.3044, 0.786), ("O1", -0.2183, -0.5571, 0.8012),
    ("Oz", 0.0, -0.559, 0.8292), ("O2", 0.1909, -0.5551, 0.8096), ("P4", 0.3312, -0.2738, 0.903),
    ("P8", 0.5107, -0.3038, 0.8043), ("TP10", 0.7887, -0.1758, 0.5891), ("CP6", 0.5337, -0.0883, 0.8411),
    ("CP2", 0.2145, -0.0641, 0.9746), ("Cz", 0.0, 0.1613, 0.9869), ("C4", 0.4022, 0.1451, 0.904),
    ("T8", 0.6279, 0.1151, 0.7697), ("FT10", 0.8177, 0.4196, 0.3941), ("FC6", 0.5332, 0.3568, 0.7671),
    ("FC2", 0.202, 0.377, 0.9039), ("F4", 0.3372, 0.5864, 0.7365), ("F8", 0.5686, 0.593, 0.5701),
    ("Fp2", 0.2272, 0.9224, 0.3123),
]
const NOMBRES = first.(MONTAJE)
const POS = [collect(m[2:4]) for m in MONTAJE]
canal(nombre) = findfirst(==(nombre), NOMBRES)

# Lo que se pone dentro de la señal (la «verdad» contra la que se comprueba cada rutina).
const ALFA_HZ, ALFA_UV = 10.0, 14.0          # ritmo alfa posterior, amplitud en Oz
const BETA_HZ, BETA_UV = 20.0, 4.0           # oscilación compartida por C3 y C4
const BETA_DESFASE = π / 4                   # C4 va retrasado respecto a C3
const RED_HZ, RED_UV = 50.0, 3.0             # interferencia de la red eléctrica
const DERIVA_HZ, DERIVA_UV = 0.2, 6.0        # deriva lenta
const PARPADEO_UV, PARPADEO_S = 150.0, 0.30  # amplitud en Fp2 y duración
const CANAL_MALO, MALO_UV = "T8", 40.0       # ruido blanco añadido a un canal

"Peso espacial de una fuente situada en `p` sobre cada canal: gaussiana de la distancia."
pesos(p, sigma) = [exp(-sum(abs2, r .- p) / (2 * sigma^2)) for r in POS]

"Ruido rosa (1/f) de desviación típica 1, por modelado del espectro de un ruido blanco."
function ruido_rosa(rng, n)
    X = rfft(randn(rng, n))
    f = rfftfreq(n, FS)
    X[1] = 0
    X[2:end] ./= sqrt.(f[2:end])
    x = irfft(X, n)
    return x ./ std(x)
end

function generar()
    rng = MersenneTwister(SEMILLA)
    t = (0:N-1) ./ FS
    nc = length(NOMBRES)
    X = zeros(nc, N)                      # µV, canales × muestras

    # 1) Fondo: seis fuentes rosas repartidas por el cuero cabelludo (se ven en varios
    #    canales a la vez, como la conducción de volumen) y ruido propio de cada canal.
    for p in ([-0.4, 0.6, 0.7], [0.4, 0.6, 0.7], [-0.5, 0.1, 0.85], [0.5, 0.1, 0.85],
              [-0.4, -0.4, 0.8], [0.4, -0.4, 0.8])
        X .+= 6.0 .* pesos(p, 0.6) * ruido_rosa(rng, N)'
    end
    for i in 1:nc
        X[i, :] .+= 4.0 .* ruido_rosa(rng, N) .+ 1.0 .* randn(rng, N)
    end

    # 2) Alfa posterior a 10 Hz, con la amplitud creciendo y decreciendo cada 10 s.
    envolvente = 1 .+ 0.5 .* sin.(2π * 0.1 .* t)
    alfa = ALFA_UV .* envolvente .* sin.(2π * ALFA_HZ .* t)
    X .+= pesos(POS[canal("Oz")], 0.45) * alfa'

    # 3) Oscilación beta a 20 Hz en C3 y C4, con C4 retrasado π/4.
    X[canal("C3"), :] .+= BETA_UV .* sin.(2π * BETA_HZ .* t)
    X[canal("C4"), :] .+= BETA_UV .* sin.(2π * BETA_HZ .* t .- BETA_DESFASE)

    # 4) Red eléctrica a 50 Hz (misma fase en todos los canales, amplitud algo distinta).
    red = sin.(2π * RED_HZ .* t)
    X .+= (RED_UV .* (1 .+ 0.3 .* randn(rng, nc))) * red'

    # 5) Deriva lenta, con fase propia en cada canal.
    for i in 1:nc
        X[i, :] .+= DERIVA_UV .* sin.(2π * DERIVA_HZ .* t .+ 2π * rand(rng))
    end

    # 6) Parpadeos: un pulso de medio coseno, máximo en Fp2, cada 4 a 6 s.
    w = pesos(POS[canal("Fp2")], 0.5)
    w ./= w[canal("Fp2")]
    inicios = Float64[]
    s = 2.0
    while s < DURACION - 1
        push!(inicios, s)
        k0 = round(Int, s * FS)
        m = round(Int, PARPADEO_S * FS)
        pulso = PARPADEO_UV .* (1 .- cos.(2π .* (0:m-1) ./ m)) ./ 2
        X[:, k0+1:k0+m] .+= w * pulso'
        s += 4 + 2 * rand(rng)
    end

    # 7) Un canal defectuoso: ruido blanco de gran amplitud.
    X[canal(CANAL_MALO), :] .+= MALO_UV .* randn(rng, N)

    return X, inicios
end

"Convierte a unidades del conversor: es lo que guarda el fichero .eeg."
a_adc(X) = Float32.(round.(X ./ RESOLUCION))

function escribir(X, inicios)
    mkpath(EEG_DIR)
    adc = a_adc(X)
    open(joinpath(EEG_DIR, BASE * ".eeg"), "w") do io
        write(io, htol.(vec(adc)))        # multiplexado: muestra a muestra, canal a canal
    end

    open(joinpath(EEG_DIR, BASE * ".vhdr"), "w") do io
        println(io, "Brain Vision Data Exchange Header File Version 1.0")
        println(io, "; Registro sintético de JuliaDo (scripts/datos/generar_eeg.jl). No procede de ninguna persona.")
        println(io, "\n[Common Infos]\nCodepage=UTF-8\nDataFile=$BASE.eeg\nMarkerFile=$BASE.vmrk")
        println(io, "DataFormat=BINARY\n; Orientación: muestra 1 de todos los canales, muestra 2 de todos los canales…")
        println(io, "DataOrientation=MULTIPLEXED\nNumberOfChannels=$(length(NOMBRES))")
        println(io, "; Intervalo de muestreo en microsegundos: 2000 µS = 500 Hz")
        println(io, "SamplingInterval=$(round(Int, 1e6 / FS))\nDataPoints=$N")
        println(io, "\n[Binary Infos]\nBinaryFormat=IEEE_FLOAT_32")
        println(io, "\n[Channel Infos]\n; Canal=Nombre,Referencia,Resolución en la unidad,Unidad")
        for (i, n) in enumerate(NOMBRES)
            println(io, "Ch$i=$n,,$RESOLUCION,µV")
        end
    end

    open(joinpath(EEG_DIR, BASE * ".vmrk"), "w") do io
        println(io, "Brain Vision Data Exchange Marker File, Version 1.0")
        println(io, "\n[Common Infos]\nCodepage=UTF-8\nDataFile=$BASE.eeg")
        println(io, "\n[Marker Infos]\n; Mk<n>=<tipo>,<descripción>,<posición en muestras>,<tamaño>,<canal>")
        println(io, "Mk1=New Segment,,1,1,0")
    end

    open(joinpath(EEG_DIR, "sub-$(SUJETO)_ses-$(SESION)_electrodes.tsv"), "w") do io
        println(io, "name\tx\ty\tz")
        for (n, x, y, z) in MONTAJE
            println(io, n, '\t', x, '\t', y, '\t', z)
        end
    end

    open(joinpath(EEG_DIR, "sub-$(SUJETO)_ses-$(SESION)_coordsystem.json"), "w") do io
        println(io, """{
  "EEGCoordinateSystem": "Other",
  "EEGCoordinateUnits": "n/a",
  "EEGCoordinateSystemDescription": "Coordenadas normalizadas de plantilla de gorro (x derecha, y anterior, z superior, radio de la cabeza en torno a 1)."
}""")
    end

    open(joinpath(RAIZ, "bids", "dataset_description.json"), "w") do io
        println(io, """{
  "Name": "MINDEM-mini: registro EEG sintético de JuliaDo",
  "BIDSVersion": "1.9.0",
  "DatasetType": "raw",
  "License": "CC-BY-SA-4.0"
}""")
    end

    sha = bytes2hex(open(sha256, joinpath(EEG_DIR, BASE * ".eeg")))
    f(x) = replace(@sprintf("%.4g", x), "." => ",")
    open(joinpath(RAIZ, "mindem-mini.meta.toml"), "w") do io
        println(io, """origen = "Sintético: generado por scripts/datos/generar_eeg.jl (semilla $SEMILLA). No procede de ninguna persona ni de ningún registro real"
descripcion = "Registro de EEG en reposo con ojos cerrados, construido con verdad conocida: fondo de ruido rosa compartido entre canales, ritmo alfa posterior, una pareja de canales acoplada con desfase, interferencia de red, deriva lenta, parpadeos y un canal defectuoso"
sensor = "31 canales del sistema 10-20 (montaje de gorro), en formato BrainVision IEEE_FLOAT_32 multiplexado; resolución de $(f(RESOLUCION)) µV por unidad del conversor"
fs = "$(round(Int, FS)) Hz"
duracion = "$(round(Int, DURACION)) s ($N muestras)"
unidades = "el fichero .eeg guarda unidades del conversor; microvoltios = valor × resolución"
estructura = "árbol BIDS en bids/sub-$SUJETO/ses-$SESION/eeg/: .vhdr (cabecera), .vmrk (marcadores), .eeg (señal), electrodes.tsv y coordsystem.json"
defectos_deliberados = "canal $CANAL_MALO con ruido blanco de σ = $(f(MALO_UV)) µV; $(length(inicios)) parpadeos de $(f(PARPADEO_UV)) µV en Fp2; red a $(f(RED_HZ)) Hz; deriva a $(f(DERIVA_HZ)) Hz"
licencia = "CC BY-SA 4.0"
publicable = true

# Lo que hay dentro de la señal. Cada rutina de J4 se comprueba contra estos valores.
[verdad]
canales = $(length(NOMBRES))
muestras = $N
fs_hz = $FS
resolucion_uv = $RESOLUCION
alfa_hz = $ALFA_HZ
alfa_uv_en_oz = $ALFA_UV
beta_hz = $BETA_HZ
beta_uv = $BETA_UV
beta_pareja = ["C3", "C4"]
beta_desfase_rad = $(BETA_DESFASE)
red_hz = $RED_HZ
red_uv = $RED_UV
deriva_hz = $DERIVA_HZ
deriva_uv = $DERIVA_UV
parpadeos = $(length(inicios))
parpadeo_inicios_s = [$(join((@sprintf("%.3f", s) for s in inicios), ", "))]
parpadeo_uv_en_fp2 = $PARPADEO_UV
canal_malo = "$CANAL_MALO"

[huella]
eeg_sha256 = "$sha\"""")
    end
    return sha
end

X, inicios = generar()
sha = escribir(X, inicios)
@printf("Escrito datos/sinteticos/mindem-mini: %d canales × %d muestras, %d parpadeos, sha256 %s…\n",
        size(X, 1), size(X, 2), length(inicios), first(sha, 12))
