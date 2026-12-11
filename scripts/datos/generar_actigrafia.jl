# Genera una semana de actigrafía sintética en epochs de 60 s.
#   julia --project=. scripts/datos/generar_actigrafia.jl
#
# Imita la salida habitual de un análisis de acelerometría de muñeca (métricas por epoch de
# 60 s alineados a medianoche, hora local del dispositivo sin zona y el desfase UTC aparte),
# pero todo es inventado: una persona ficticia con horario de oficina entre semana, paseos,
# fines de semana más tardíos y sueño nocturno. Columnas:
#   timestamp  inicio del epoch, hora local (sin zona; desfase en la ficha)
#   enmo_mg    ENMO medio del epoch, mg (máx(‖a‖ − 1 g, 0))
#   mad_mg     desviación absoluta media de ‖a‖ en el epoch, mg
#   lux        iluminancia media, lx
#   pasos      pasos contados en el epoch
# Semilla fija. Escribe el CSV y la ficha .meta.toml con valores de control.
using Dates, Random, Statistics, Printf

const SALIDA = joinpath(@__DIR__, "..", "..", "datos", "sinteticos", "actigrafia-7d")
const BASE = "actigrafia-7d"
const SEMILLA = 20261212
const INICIO = DateTime(2026, 11, 2)       # lunes, medianoche
const DIAS = 7
const EPOCH = Minute(1)
const TZ_OFFSET = "+01:00"                  # hora de invierno peninsular (CET)
const AMANECER, ATARDECER = 8.0, 18.1       # horas locales aproximadas a primeros de noviembre

hora(t) = Dates.hour(t) + Dates.minute(t) / 60
finde(d) = Dates.dayofweek(d) >= 6

"Horario de sueño de la noche que empieza el día `d`: (acostarse, levantarse) en horas desde la medianoche de `d`."
function horario(rng, d)
    acostarse = (finde(d) || Dates.dayofweek(d) == 5 ? 24.6 : 23.4) + 0.3 * randn(rng)
    levantarse = (finde(d + Day(1)) ? 32.8 : 31.0) + 0.2 * randn(rng)   # 31 = 7:00 del día siguiente
    return acostarse, levantarse
end

"Actividad de un minuto despierto: (enmo, exterior::Bool)."
function despierto(rng, t)
    h = hora(t)
    fs = finde(Date(t))
    paseo = fs ? (11.0 <= h < 12.5 || 18.0 <= h < 18.6) :
                 (8.0 <= h < 8.4 || 14.0 <= h < 14.35 || 18.5 <= h < 19.1)
    paseo && return max(60 + 25 * randn(rng), 30.0), true
    base = fs ? 28.0 : (9.0 <= h < 14.0 || 15.5 <= h < 18.5 ? 14.0 : 24.0)
    return base * exp(0.6 * randn(rng)), false
end

function generar()
    rng = MersenneTwister(SEMILLA)
    n = DIAS * 24 * 60
    t = [INICIO + EPOCH * (k - 1) for k in 1:n]
    enmo, mad, lux, pasos = zeros(n), zeros(n), zeros(Int, n), zeros(Int, n)
    noches = Dict(d => horario(rng, d) for d in Date(INICIO) - Day(1):Day(1):Date(INICIO) + Day(DIAS))
    for k in 1:n
        tk = t[k]
        d = Date(tk)
        h = hora(tk)
        ayer = noches[d - Day(1)]
        hoy = noches[d]
        dormido = h + 24 < ayer[2] || h >= hoy[1]
        if dormido
            mov = rand(rng) < 0.03
            enmo[k] = mov ? 8 + 6 * rand(rng) : 0.4 + abs(0.8 * randn(rng))
            mad[k] = enmo[k] * 1.3 + 1.0 + 0.5 * rand(rng)
            lux[k] = rand(rng) < 0.02 ? rand(rng, 1:5) : 0
        else
            e, fuera = despierto(rng, tk)
            enmo[k] = e
            mad[k] = 1.15 * e + 6 + 3 * rand(rng)
            dia = AMANECER <= h < ATARDECER
            lux[k] = fuera ? (dia ? round(Int, 4000 + 9000 * sin(π * (h - AMANECER) / (ATARDECER - AMANECER)) * (0.7 + 0.3 * rand(rng))) : rand(rng, 10:40)) :
                     round(Int, (h < 21 ? 260 : 140) * (0.75 + 0.5 * rand(rng)))
            pasos[k] = fuera ? rand(rng, 95:118) : (e > 30 ? rand(rng, 4:24) : rand(rng, 0:3))
        end
    end
    return t, round.(enmo; digits=1), round.(mad; digits=1), lux, pasos
end

function main()
    t, enmo, mad, lux, pasos = generar()
    mkpath(SALIDA)
    open(joinpath(SALIDA, BASE * ".csv"), "w") do io
        println(io, "timestamp;enmo_mg;mad_mg;lux;pasos")
        for k in eachindex(t)
            @printf(io, "%s;%.1f;%.1f;%d;%d\n", Dates.format(t[k], "yyyy-mm-ddTHH:MM:SS"), enmo[k], mad[k], lux[k], pasos[k])
        end
    end
    # Valores de control: los calcula Julia sobre los valores redondeados que se escriben en el CSV.
    dias = Date.(t)
    medio_dia = [mean(enmo[dias .== d]) for d in unique(dias)]
    perfil = [mean(enmo[Dates.hour.(t) .== h]) for h in 0:23]
    pasos_dia = [sum(pasos[dias .== d]) for d in unique(dias)]
    io = IOBuffer()
    println(io, "origen = \"Sintético: generado por scripts/datos/generar_actigrafia.jl (semilla $SEMILLA)\"")
    println(io, "descripcion = \"Una semana inventada de actigrafía de muñeca (del lunes 02-11-2026 al domingo 08-11-2026): horario de oficina entre semana, paseos, fines de semana más tardíos y sueño nocturno\"")
    println(io, "sensor = \"métricas por epoch de un acelerómetro de muñeca simulado (no hay señal bruta)\"")
    println(io, "epoch = \"60 s, alineados a medianoche\"")
    println(io, "duracion = \"$DIAS días ($(length(t)) epochs)\"")
    println(io, "zona_horaria = \"timestamp en hora local del dispositivo, sin zona; desfase respecto de UTC en tz_offset\"")
    println(io, "tz_offset = \"$TZ_OFFSET\"")
    println(io, "separador = \";\"")
    println(io, "unidades = \"timestamp ISO 8601 sin zona; enmo_mg y mad_mg en mg; lux en lx; pasos por epoch\"")
    println(io, "defectos_deliberados = \"ninguno; no hay huecos ni periodos sin llevar el dispositivo\"")
    println(io, "licencia = \"CC BY-SA 4.0\"")
    println(io, "publicable = true")
    println(io, "\n[control]")
    println(io, "# Calculados en Julia sobre los valores tal como están en el CSV.")
    println(io, "filas = ", length(t))
    @printf(io, "enmo_medio_mg = %.4f\n", mean(enmo))
    println(io, "enmo_medio_por_dia_mg = [", join((@sprintf("%.4f", x) for x in medio_dia), ", "), "]")
    println(io, "dia_mas_activo = \"", unique(dias)[argmax(medio_dia)], "\"")
    println(io, "hora_mas_activa = ", argmax(perfil) - 1)
    @printf(io, "enmo_hora_mas_activa_mg = %.4f\n", maximum(perfil))
    println(io, "pasos_por_dia = [", join(pasos_dia, ", "), "]")
    write(joinpath(SALIDA, BASE * ".meta.toml"), String(take!(io)))
    println("Actigrafía sintética: ", length(t), " epochs → ", normpath(SALIDA))
end

main()
