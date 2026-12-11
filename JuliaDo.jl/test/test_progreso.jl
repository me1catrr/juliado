using Test, JuliaDo, Dates

callado(f) = redirect_stdout(f, devnull)
t(h) = DateTime(2026, 12, 11, h)

@testset "progreso compartido" begin
    withenv("JULIADO_EQUIPO" => "despacho") do
    mktempdir() do dir
        ruta = joinpath(dir, "progreso")
        @test JuliaDo.estado(; ruta) == Dict()
        @test callado(() -> hoy(; ruta)).id == JuliaDo.SESIONES[1].id

        # estudiada y comprendida son estados distintos
        callado(() -> hecho("J1.5.1"; ruta, momento = t(9)))
        p = JuliaDo.estado(; ruta)
        @test p["J1.5.1"].estudiada.fecha == Date(2026, 12, 11)
        @test p["J1.5.1"].comprendida === nothing
        @test JuliaDo.estado_de(p, "J1.5.1") == "estudiada"
        @test callado(() -> hoy(; ruta)).id == "J1.1.3"   # la primera pendiente, en orden

        callado(() -> comprendida("J1.5.1"; ruta, momento = t(10)))
        p = JuliaDo.estado(; ruta)
        @test JuliaDo.estado_de(p, "J1.5.1") == "comprendida"
        @test p["J1.5.1"].estudiada.fecha == Date(2026, 12, 11)   # conserva cuándo se estudió
        @test !any(endswith(".tmp"), readdir(ruta))                # escritura atómica

        # comprendida sin haber anotado antes estudiada: implica estudiada
        callado(() -> comprendida("J3.8.4"; ruta, momento = t(11)))
        @test JuliaDo.estado(; ruta)["J3.8.4"].estudiada !== nothing

        # deshacer anula la última anotación, sin borrar nada
        callado(() -> deshacer("J3.8.4"; ruta, momento = t(12)))
        @test JuliaDo.estado_de(JuliaDo.estado(; ruta), "J3.8.4") == "pendiente"
        callado(() -> deshacer("J1.5.1"; ruta, momento = t(13)))
        @test JuliaDo.estado_de(JuliaDo.estado(; ruta), "J1.5.1") == "estudiada"
        @test length(JuliaDo.eventos(; ruta)) == 5

        @test_throws ArgumentError hecho("J9.9.9"; ruta)
        salida = mktemp() do f, io
            redirect_stdout(() -> progreso(; ruta), io); close(io); read(f, String)
        end
        @test occursin("J1.5.1", salida) && occursin("Registro:", salida)
        @test readdir(ruta) == ["eventos-despacho.tsv"]
    end
    end

    # Dos equipos y una copia en conflicto de iCloud
    mktempdir() do ruta
        write(joinpath(ruta, "eventos-imac.tsv"),
              "# cabecera\n2026-12-11T09:00:00.000\timac\testudiada\tJ1.5.1\n")
        write(joinpath(ruta, "eventos-portatil.tsv"),
              "2026-12-12T20:00:00.000\tportatil\tcomprendida\tJ1.5.1\n" *
              "2026-12-12T20:30:00.000\tportatil\testudiada\tJ2.2.1\n")
        # iCloud duplicó el fichero del iMac y en la copia hay además un evento nuevo
        write(joinpath(ruta, "eventos-imac 2.tsv"),
              "2026-12-11T09:00:00.000\timac\testudiada\tJ1.5.1\n" *
              "2026-12-13T08:00:00.000\timac\testudiada\tJ3.8.4\n" *
              "esto no es un evento\n")
        ev = @test_logs (:warn,) JuliaDo.eventos(; ruta)
        @test length(ev) == 4                      # el repetido cuenta una vez
        @test issorted(ev; by = e -> e.momento)
        p = JuliaDo.estado(; ruta)
        @test JuliaDo.estado_de(p, "J1.5.1") == "comprendida"
        @test p["J1.5.1"].comprendida.equipo == "portatil"
        @test p["J1.5.1"].estudiada.equipo == "imac"
        @test JuliaDo.estado_de(p, "J3.8.4") == "estudiada"
        @test callado(() -> hoy(; ruta)).id == "J1.1.3"   # la primera pendiente, en orden
    end

    # Ficheros dañados o sin descargar: se avisa y se sigue con los demás
    mktempdir() do ruta
        write(joinpath(ruta, "eventos-casa.tsv"), "2026-12-14T10:00:00.000\tcasa\testudiada\tJ1.1.3\n")
        write(joinpath(ruta, "eventos-roto.tsv"), UInt8[0xff, 0xfe, 0x00, 0x0a])
        write(joinpath(ruta, ".eventos-portatil.tsv.icloud"), "marcador")
        ev = @test_logs (:warn, r"iCloud") (:warn, r"dañada") match_mode=:any JuliaDo.eventos(; ruta)
        @test length(ev) == 1 && ev[1].id == "J1.1.3"
    end

    # Todas estudiadas: hoy() propone la primera sin comprender
    mktempdir() do ruta
        lineas = ["2026-12-1$(i)T09:00:00.000\tcasa\testudiada\t$(s.id)" for (i, s) in enumerate(JuliaDo.SESIONES)]
        write(joinpath(ruta, "eventos-casa.tsv"), join(lineas, "\n") * "\n")
        write(joinpath(ruta, "eventos-portatil.tsv"), "2026-12-20T09:00:00.000\tportatil\tcomprendida\tJ1.1.3\n")
        @test callado(() -> hoy(; ruta)).id == "J1.2.2"
    end

    @test JuliaDo.nombre_equipo("MacBook-Pro.local") == "macbook-pro"
    withenv("JULIADO_PROGRESO" => "/tmp/x/progreso") do
        @test JuliaDo.ruta_progreso() == "/tmp/x/progreso"
    end
end
