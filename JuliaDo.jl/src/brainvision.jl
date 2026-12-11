"""
    leer_brainvision(ruta_vhdr) -> (datos, fs, canales, unidades, marcadores)

Lee un registro BrainVision (cabecera `.vhdr`, señal `.eeg` y, si existe, marcadores `.vmrk`)
y devuelve la señal **en la convención de JuliaDo: muestras × canales**, en microvoltios.

- `datos::Matrix{Float64}`: `N × c`; la columna `j` es el canal `canales[j]`.
- `fs`: frecuencia de muestreo en Hz, calculada a partir de `SamplingInterval` (µs).
- `canales::Vector{String}`: nombres de `[Channel Infos]`, en el orden del fichero.
- `unidades`: siempre `"µV"`: a cada canal se le aplica su resolución (valor × resolución).
- `marcadores`: vector de `(tipo, descripcion, muestra)` del `.vmrk` (vacío si no lo hay).

Solo admite datos binarios `MULTIPLEXED` (las muestras de todos los canales, una tras otra) en
`IEEE_FLOAT_32` o `INT_16`, little-endian. En ese orden el fichero es una matriz
`canales × muestras` guardada por columnas, que es lo que devuelve `reshape(bruto, c, N)`; por
eso la función traspone con `permutedims` al final. Las unidades aceptadas son µV (`µV`, `μV`,
`uV` o vacía); cualquier otra es un `ArgumentError`: la función no convierte unidades.

```julia
r = leer_brainvision("datos/sinteticos/eeg-10-20/eeg-10-20.vhdr")
size(r.datos)          # (15000, 31): 30 s a 500 Hz, 31 canales
oz = r.datos[:, findfirst(==("Oz"), r.canales)]
```
"""
function leer_brainvision(ruta_vhdr::AbstractString)
    isfile(ruta_vhdr) || throw(ArgumentError("no existe $ruta_vhdr"))
    seccion = ""
    clave = Dict{String,String}()
    canales = String[]
    resoluciones = Float64[]
    for linea in eachline(ruta_vhdr)
        l = strip(linea)
        (isempty(l) || startswith(l, ';')) && continue
        if startswith(l, '[')
            seccion = l
            continue
        end
        k = findfirst('=', l)
        k === nothing && continue
        nombre, valor = strip(l[1:prevind(l, k)]), strip(l[nextind(l, k):end])
        if seccion == "[Channel Infos]" && startswith(nombre, "Ch")
            campos = split(valor, ',')
            push!(canales, replace(String(campos[1]), "\\1" => ","))
            res = length(campos) >= 3 && !isempty(strip(campos[3])) ? parse(Float64, campos[3]) : 1.0
            unidad = length(campos) >= 4 ? strip(campos[4]) : ""
            unidad in ("", "µV", "μV", "uV") ||
                throw(ArgumentError("canal $(campos[1]): unidad «$unidad» no admitida (solo µV)"))
            push!(resoluciones, res)
        else
            clave[String(nombre)] = String(valor)
        end
    end
    orientacion = uppercase(get(clave, "DataOrientation", "MULTIPLEXED"))
    orientacion == "MULTIPLEXED" ||
        throw(ArgumentError("DataOrientation=$orientacion no admitida (solo MULTIPLEXED)"))
    formato = uppercase(get(clave, "BinaryFormat", "INT_16"))
    T = formato == "IEEE_FLOAT_32" ? Float32 : formato == "INT_16" ? Int16 :
        throw(ArgumentError("BinaryFormat=$formato no admitido (IEEE_FLOAT_32 o INT_16)"))
    c = parse(Int, clave["NumberOfChannels"])
    length(canales) == c ||
        throw(ArgumentError("la cabecera declara $c canales y describe $(length(canales))"))
    fs = 1e6 / parse(Float64, clave["SamplingInterval"])
    dir = dirname(ruta_vhdr)
    ruta_eeg = joinpath(dir, clave["DataFile"])
    bytes = filesize(ruta_eeg)
    bytes % (c * sizeof(T)) == 0 ||
        throw(ArgumentError("el tamaño de $(basename(ruta_eeg)) no es múltiplo de $c canales × $(sizeof(T)) bytes"))
    n = bytes ÷ (c * sizeof(T))
    bruto = Vector{T}(undef, c * n)
    read!(ruta_eeg, bruto)
    bruto .= ltoh.(bruto)
    porcanal = reshape(bruto, c, n)               # canales × muestras, tal como está en el fichero
    datos = permutedims(Float64.(porcanal) .* resoluciones)  # → muestras × canales, en µV
    marcadores = Tuple{String,String,Int}[]
    ruta_vmrk = haskey(clave, "MarkerFile") ? joinpath(dir, clave["MarkerFile"]) : ""
    if !isempty(ruta_vmrk) && isfile(ruta_vmrk)
        for linea in eachline(ruta_vmrk)
            m = match(r"^Mk\d+=([^,]*),([^,]*),(\d+)", linea)
            m === nothing || push!(marcadores, (String(m[1]), String(m[2]), parse(Int, m[3])))
        end
    end
    return (datos=datos, fs=fs, canales=canales, unidades="µV", marcadores=marcadores)
end
