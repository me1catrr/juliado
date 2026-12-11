# Pruebas de leer_brainvision: ficheros mínimos escritos aquí y el EEG sintético del curso.

"Escribe en `dir` un BrainVision MULTIPLEXED con la matriz `X` (muestras × canales) en unidades del fichero."
function escribir_bv_prueba(dir, X, T, res; unidad="µV", orientacion="MULTIPLEXED")
    n, c = size(X)
    write(joinpath(dir, "p.eeg"), htol.(vec(T.(permutedims(X)))))
    open(joinpath(dir, "p.vhdr"), "w") do io
        println(io, "Brain Vision Data Exchange Header File Version 1.0\n\n[Common Infos]")
        println(io, "DataFile=p.eeg\nMarkerFile=p.vmrk\nDataFormat=BINARY\nDataOrientation=$orientacion")
        println(io, "NumberOfChannels=$c\nSamplingInterval=4000\n\n[Binary Infos]")
        println(io, "BinaryFormat=", T == Float32 ? "IEEE_FLOAT_32" : "INT_16", "\n\n[Channel Infos]")
        for j in 1:c
            println(io, "Ch$j=C$j,,$(res[j]),$unidad")
        end
    end
    write(joinpath(dir, "p.vmrk"), "[Marker Infos]\nMk1=New Segment,,1,1,0\nMk2=Comment,prueba,3,1,0\n")
    return joinpath(dir, "p.vhdr")
end

@testset "leer_brainvision" begin
    mktempdir() do dir
        X = [1.0 10.0 100.0; 2.0 20.0 200.0; 3.0 30.0 300.0; 4.0 40.0 400.0]   # 4 muestras × 3 canales
        r = leer_brainvision(escribir_bv_prueba(dir, X, Float32, [1.0, 0.5, 0.1]))
        @test size(r.datos) == (4, 3)                       # convención JuliaDo: muestras × canales
        @test r.datos ≈ X .* [1.0 0.5 0.1]                  # resolución por canal → µV
        @test r.fs ≈ 250.0
        @test r.canales == ["C1", "C2", "C3"]
        @test r.unidades == "µV"
        @test r.marcadores == [("New Segment", "", 1), ("Comment", "prueba", 3)]
        r16 = leer_brainvision(escribir_bv_prueba(dir, X, Int16, [0.1, 0.1, 0.1]))
        @test r16.datos ≈ X .* 0.1
        @test_throws ArgumentError leer_brainvision(escribir_bv_prueba(dir, X, Float32, ones(3); unidad="mV"))
        @test_throws ArgumentError leer_brainvision(escribir_bv_prueba(dir, X, Float32, ones(3); orientacion="VECTORIZED"))
        @test_throws ArgumentError leer_brainvision(joinpath(dir, "no-existe.vhdr"))
    end
    ruta = joinpath(@__DIR__, "..", "..", "datos", "sinteticos", "eeg-10-20", "eeg-10-20.vhdr")
    if isfile(ruta)
        r = leer_brainvision(ruta)
        @test size(r.datos) == (15000, 31)
        @test r.fs ≈ 500.0
        @test r.canales[[1, 2, end]] == ["Fp1", "Fp2", "O2"]
        @test argmax(r.datos[:, 1]) in 9450:9550            # parpadeo a los 19 s en Fp1
        @test count(m -> m[2] == "parpadeo", r.marcadores) == 2
    end
end
